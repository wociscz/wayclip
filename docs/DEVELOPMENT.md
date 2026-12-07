# Wayclip – development notes

How Wayclip works inside, why it is built this way, and how to work on it.
For what it does, see the [README](../README.md).

## Why an applet inside Cinnamon

On Wayland a normal client cannot watch the clipboard. Standalone clipboard
managers (wl-clipboard + cliphist, CopyQ, clipman, …) depend on a privileged
protocol for that:

- `ext_data_control_manager_v1` (staging)
- `zwlr_data_control_manager_v1` (wlroots)

Muffin, Cinnamon's compositor, implements neither (checked with
`strings /usr/lib/x86_64-linux-gnu/libmuffin.so.0`; the only clipboard-related
global is `zwp_primary_selection_device_manager_v1`). So:

- `wl-paste` works only through its fallback (briefly mapping a surface to get
  focus): fine for one read, useless for watching.
- `wl-paste --watch cliphist store` and CopyQ cannot watch the clipboard.
- X11 managers such as Parcellite only see XWayland selections.

GNOME has the same restriction, which is why GNOME clipboard managers are
gnome-shell extensions. Existing Cinnamon spices did not fit either:
`spicy-clipboard-applet@Twilight0` polls `St.Clipboard.get_text()` every
300 ms forever (and reads images through `xclip`, X11 only), and
`gpaste-reloaded@feuerfuchs.eu` is a frontend for the GPaste daemon, which is
just another Wayland client without data-control outside GNOME Shell.

Cinnamon *is* the compositor, so code running in the Cinnamon process has the
selection state directly. Muffin exposes mutter's `MetaSelection` through GObject
introspection (`/usr/lib/x86_64-linux-gnu/muffin/Meta-0.typelib`):

- `global.display.get_selection()` → `Meta.Selection`
- signal `owner-changed (selection, selection_type, source)`: an event, no timer
- `get_mimetypes(type)`, `transfer_async(type, mime, size, stream, cancellable, cb)`
- `set_owner(type, source)` with `Meta.SelectionSourceMemory.new(mime, GLib.Bytes)`

Muffin bridges X11 selections into `MetaSelection`, so XWayland applications
are covered as well.

## Layout

| Path | What |
|---|---|
| `applet/applet.js` | Selections, history, settings, panel menu |
| `applet/clipwindow.js` | The clipboard window (modal overlay drawn by Cinnamon) |
| `applet/store.js` | History and favorites on disk |
| `applet/settings_widgets.py` | Custom widget for the settings dialog (history folder) |
| `applet/settings-schema.json` | Settings |
| `applet/stylesheet.css` | Window styles |
| `applet/icons/` | Symbolic panel/QR icons (filled paths: GTK recolours fills) |
| `applet/po/` | Translation template and translations |
| `install.sh` | Deploy into `~/.local` and reload (`--check`, `--remove`) |
| `tools/makepot.py` | Regenerate the `.pot` and merge the `.po` files |
| `tools/build-deb.sh` | Build `dist/wayclip_<version>_all.deb` |
| `tools/build-spices.sh` | Build the Cinnamon Spices tree in `dist/spices/` |
| `packaging/spices/` | `info.json` (Spices author = GitHub user) and the short README for Spices |
| `docs/screenshots/` | Screenshots (taken with demo data) |

## How it works

- **Events only.** `owner-changed` drives everything. CLIPBOARD is read at
  once. PRIMARY is read after 350 ms of quiet: a one-shot timer re-armed by each
  event, because some toolkits re-claim PRIMARY during a drag. Saving to disk
  is debounced the same way (1.5 s). Nothing runs while nothing happens. The
  only other watcher is a file monitor (inotify) on the `zbarimg` path.
- **Bounded reads.** `transfer_async` gets a `limit + 1` byte cap, so an
  oversized item is detected without pulling it into the Cinnamon heap.
- **Own echo.** Our writes (`SelectionSourceMemory` + `set_owner`) are
  recognised by comparing the source object in `owner-changed`.
- **Two clipboards or one.** Without merge, CLIPBOARD and PRIMARY have their
  own histories. With merge, whatever lands in one is copied into the other
  (skipped when the target already holds it, so GTK keeps its visible
  selection on Ctrl+C) and the window shows one list. An untracked selection
  is ignored completely, also for merging.
- **Ctrl+C takes over the mouse selection.** A copy equal to the newest
  mouse-selection entry removes that entry; a mouse selection equal to what
  CLIPBOARD holds (Ctrl+C pressed within the settle time) is not recorded.
  Exact match only.
- **Order** is arrival order. Clicking an entry only makes it active; a new
  copy of existing content moves it to the top. A drag puts it where it is
  dropped (`_place`). It gets a time between its new neighbours, so the
  lists stay ordered by time, and in merge mode the place is one in the
  merged view (the entry goes into the clipboard list at that time and out
  of the other one). Over the limit the oldest other entry goes, never the
  one placed.
- **Drop gap.** While an entry is dragged over a column that takes it, the
  rows there move apart where it would land: a gap widget grows in, the old
  one shrinks away. The place is computed from the rows' own heights, not
  from where they are drawn, so the gap does not move the place it marks.
  Near the top or bottom edge a timer scrolls the list, because a drag sends
  no motion while the pointer rests. A drop changes the data at once
  (`_localChange`, no redraw), takes the drag actor from the drag (moved into
  the window, where DND does not destroy it) and glides it into the gap with
  a `Clutter.Timeline` that reads the gap's position on every frame, because
  the rows the entry leaves (its old place, the source column when it
  moves, the same content in the target) shrink meanwhile. The lists are
  not redrawn after it: building them takes about 50 ms of JavaScript plus
  the layout of every row, and Cinnamon, with the pointer, stands still
  meanwhile. `_settleDrop()` puts one new row in place of the gap, the rows
  that shrank remove themselves, and the other rows only update which
  selection holds them (`Row.setState`). When the rows do not match the
  data then (something else changed meanwhile), it falls back to a redraw.
  The space under a row is its own `margin_bottom`, not the list's spacing:
  a row shrinking to height 0 would keep the spacing until it is removed,
  and the rows below would jump by it. The margin shrinks with the row (also
  when deleting, and grows back with Ctrl+Z). Other redraws wait until the
  drop has settled. Within one column only the order changes,
  no selection is set. Thumbnails are cached by the image bytes, which
  copies share, so a copied image does not blink while it decodes.
- **Owner gone.** When the clipboard owner disappears (application closed),
  the last recorded entry is offered again (`restore-on-owner-loss`).
  Content skipped as sensitive is never restored.
- **Images** are `image/png` only. QR/bar codes are decoded by
  `zbarimg --xml` in a subprocess, from a 0600 temp file in
  `$XDG_RUNTIME_DIR/wayclip/` that is deleted right away. The result is
  stored with the entry. The `decode-qr` switch is shown in the settings
  only when `zbarimg` exists (hidden `zbar-available` flag).
- **History on disk**: `history.json` (texts inline) and `img-<sha1>.png`
  per image, directory 0700, files 0600, atomic writes. Nothing is saved
  before the stored history has been loaded. Turning persistence off deletes
  the files; changing the folder writes there and deletes the old copy.
- **The window** is a `Main.pushModal` overlay in `Main.uiGroup`, not a
  client window, so there are no Wayland focus issues and focus returns to
  the application when it closes. Rows are `St.Button`s made draggable with
  Cinnamon's DND module; each column is a drop target. Redraws are deferred
  (idle, or a 150 ms timer during a drag) because they destroy the row whose
  handler triggered them.
- **Whole text viewer.** A text row gets the eye button when its preview is
  shortened (over 120 characters or several lines) or Pango ellipsizes it to
  the column width. The ellipsis check runs in an idle after allocation:
  changing actors inside the layout pass makes Clutter warn. The eye keeps
  its space when hidden (opacity), so the label width does not depend on it.
  The viewer is a child of the backdrop, so list redraws keep it. It shows
  at most 65 000 bytes of UTF-8: Clutter.Text cuts off anything past 65 534
  bytes (about 32 000 Czech characters), and the layout runs synchronously in
  the Cinnamon process. Images larger than the thumbnail get the eye too.
- **Deleting a row** removes the entry from the history at once, but not
  through a redraw: the row fades out, its height eases to 0 and only then is
  it destroyed, so the rows below slide up. The `refresh()` that the delete
  triggers is skipped, and other refreshes wait until no row is going away.
  Del and F pick the row under the pointer (a stage pick at key press, not the
  `hover` flag, which goes stale when rows slide under a resting pointer),
  unless the keyboard moved since the last pointer motion. Then it takes the
  keyboard position. Clutter updates `hover` only on pointer motion, so the
  row that slides under a resting pointer is set hovered by hand (until the
  next motion, then `sync_hover()`).
  With animations off the eases end at once, so the row is destroyed in an
  idle, never inside the click handler of its own ✕ button.
- **Copied files.** A file manager offers `x-special/gnome-copied-files`
  ("copy" or "cut", then one URI per line) besides the paths as text. It is
  read before text and stored as `{ kind: 'files', uris }` (key `f:` + URIs,
  `text` = the paths for search and the viewer). Wayclip offers it back as
  that type only, with "copy" (a cut must not move the files twice): a
  `Meta.SelectionSourceMemory` holds one type, and a `Meta.SelectionSource`
  subclass in JS is not possible because GJS cannot implement the
  `read_async` vfunc (it takes a callback). So the entry pastes in file
  managers, not as text. Files are not copied into PRIMARY in merge mode.
- **Sensitive data.** A text entry that matches an enabled pattern
  (`sensitive-patterns`, a Cinnamon `list` setting, compiled with the `m`
  flag, an invalid one is logged and skipped) gets
  `entry.sensitive = { name, duration, expires }` (monotonic time). New
  entries are checked in `_record()`, stored ones after loading, all of them
  again when the settings change (off or no longer matching makes an entry
  normal again). A new copy of the same content starts the time anew, a drag
  to the other column shares the deadline (`copyEntry`). One timer runs for
  the nearest deadline. When it fires, the entry is replaced in its list by
  `{ kind: 'expired', name }`. Each selection keeps the deadline of the
  sensitive content it holds (`_held`), apart from the history, so deleting
  the entry or clearing the history does not cancel it. When that deadline
  passes the selection gets an empty `SelectionSourceMemory`. The window
  closes a viewer whose entry is gone, and the applet refuses to set or move
  an entry object whose time is up. The store skips both kinds, and the owner-loss
  restore never offers a sensitive entry. In the window a sensitive row has a
  clock (`St.DrawingArea`, redrawn every 500 ms while open). A note row
  cannot be set, dragged, viewed or found, only deleted.
- **Undo.** `windowDelete()` returns what it removed and from which list
  position, `windowRestore()` puts it back (skipped if the same content
  arrived again meanwhile). The window keeps these on a stack until it
  closes. Ctrl+Z inserts the row at its place and lets it grow in, again
  without a redraw.
- **Favorites** are a list of their own (`_favs`), not part of `_hist`, so
  that clearing the history and its store never touch them. A second
  `HistoryStore` keeps them in the history folder as `favorites.json` and
  `fav-<sha1>.png` (the history's store deletes every `img-*.png` it does not
  know). They are loaded at startup and saved on every change, whatever
  `persist-history` says, and they move with the folder. The switch only
  hides them, the files stay. Adding copies the entry (`copyEntry`). A drop
  puts it at the gap and F on top, an existing one moves there, so a drag
  inside the panel changes the order. Sensitive and expired entries are
  refused, and so is a new one once there are `history-size` favorites
  (lowering the limit removes nothing). No favorite is marked as current. A
  click works like copying it again: a copy goes on top of the history of
  each tracked selection (one history in merge mode), both selections hold
  it (files the clipboard only), and the window closes. A drop on a column adds a copy
  there and sets it in that selection, and the window stays open.
  In the window the favorites are the last column, so search, blur, delete,
  undo and the keyboard work as in the others. It is drawn as a panel in a
  `BinLayout` over the lists, and a narrow tab keeps a strip of its own at
  the right edge. Hidden, the panel is moved past the edge of the clipping
  area by `translation_x`: picking respects the clip, so nothing there takes
  the pointer, and the rows stay mapped (one may hold the key focus). It is
  out while the pointer is on the tab or on the panel (computed from the
  motion events, not `hover`, which a resting pointer does not update),
  while an entry that can be added is dragged over it (a DND drag monitor,
  because a drag holds the events), and while the keyboard position is in
  it. It goes back after 300 ms. During a drag only the drag counts, and it
  goes back at once when the pointer leaves it, so that the column under it
  can take the drop. Left and Shift+Tab go
  backwards through the columns. While searching the tab shows the number of
  matches and is marked when there are some.
- **Scroll position.** A redraw (a new capture while the window is open)
  builds new lists. Each one is scrolled to where the old one was in the
  stage's `before-paint` of the first frame after the layout: the
  adjustment's own `changed` is too early, because the layout pass sets the
  old value again right after it. A drag to the other column and Q still
  start at the top, where the new entry is.
- **Privacy mode** blurs the content actors: each row label and thumbnail,
  the drag actor, the viewer's scroll view (not its text, which can be taller
  than a texture) and the image in the viewer. The blur is a `ShaderEffect`
  subclass with a static shader source, so all instances share one program
  (a plain `ShaderEffect` with `set_shader_source` compiles one per instance,
  and Cogl warns past 50). The sample step is a uniform per actor, set from
  its allocation. Until it is set the shader draws nothing, so the content
  never shows sharp on the first frame. Images get a step in proportion to
  their size and a fine pass first, which fills the gaps between the samples
  of the coarse one. Showing and hiding flips `enabled` on the effects, no
  redraw of the lists. Every opening starts from the setting. While hidden,
  K does not prefill the last query (it is kept unless another one is typed).
- **Search** (K) is an `St.Entry` above the lists, outside what `_build()`
  replaces, so a capture during typing does not interrupt it. It has the key
  focus while searching, so the keyboard position is drawn by the
  `wayclip-row-selected` class instead of `:focus`. Only Esc, Enter, F3,
  Up/Down, Page Up/Down and Tab are taken from it. Del deletes a row only when
  it would delete no text. Rows are hidden, not rebuilt, on each keystroke.
  Matching folds case, accents (NFD without marks) and white space runs. The
  folded whole text is cached per entry. Matches are marked with Pango markup
  in the preview. A match outside it, or cut off by the ellipsis (measured on
  an unellipsized copy of the layout), marks the eye instead. The viewer marks
  up to 1000 matches and scrolls to the first. When that lies past the part
  it can show from the start, it shows the part around it. The last query is kept in
  memory only, never on disk.
- **Images in the window** (thumbnails and the viewer) are decoded with
  `GdkPixbuf.Pixbuf.new_from_stream_at_scale_async` at the size they are
  shown at (never scaled up) and drawn as `St.ImageContent`. Not through a
  `Gio.BytesIcon`: St.TextureCache loads a GIcon into a square and stretches
  anything that is not square. Thumbnails are kept per image bytes (`WeakMap`), a
  decode still running when its actor goes away is cancelled.
- **Settings quirks.** Cinnamon's settings dialog can only hide or show rows
  (`dependency`, also `!key`), not grey them out. `"type": "custom"` loads
  `settings_widgets.py` into the dialog, but the JS side cannot `bind` such a
  key, so the applet uses `getValue`/`setValue` and `changed::history-dir`.
  `generic` keys are stored but not shown.
- **Translations.** appletManager binds the text domain to
  `~/.local/share/locale` after `main()` returns; for a system install
  (`/usr/share/cinnamon/applets`, the .deb) the applet binds it to
  `/usr/share/locale` again in an idle callback.

## Working on it

```sh
./install.sh            # copy applet/ into ~/.local, compile translations, reload
./install.sh --check    # deployed copy current?
./install.sh --remove   # remove the deployed copy and its translations
for f in applet/*.js; do node --check "$f"; done
tools/makepot.py        # after changing any user-visible string
```

- Reload only the applet (`install.sh` does it through `org.Cinnamon.Eval`).
  Restarting Cinnamon with Alt+F2 `r` has frozen the session before.
- Logs: Looking Glass (Alt+F2 → `lg`) or `~/.xsession-errors`. Turn on
  *Debug output to the log* in the settings to see clipboard events (type,
  MIME, size, timing; never the content).
- Inspect the running applet with `org.Cinnamon.Eval`:

  ```sh
  dbus-send --session --print-reply --dest=org.Cinnamon /org/Cinnamon org.Cinnamon.Eval string:'
  (function(){
    let a = imports.ui.appletManager.definitions.find(d => d.uuid == "wayclip@woc.is").applet;
    return JSON.stringify({clipboard: a._hist.clipboard.length, primary: a._hist.primary.length});
  })()'
  ```

- Czech strings are reviewed by a native-quality pass before release; keep
  the meaning of the English `msgid` and the placeholders (`%s`, `%d`).

## Releasing

1. Bump `version` in `applet/metadata.json`.
2. `tools/makepot.py`, check `msgfmt --check applet/po/*.po`.
3. `tools/build-deb.sh` → `dist/wayclip_<version>_all.deb` (attach to the release).
4. `tools/build-spices.sh` → `dist/spices/wayclip@woc.is/`; copy it into a fork
   of [cinnamon-spices-applets](https://github.com/linuxmint/cinnamon-spices-applets)
   and open a pull request.

## Not verified yet

- PRIMARY behaviour while drag-selecting in GTK4, Qt and Firefox (does the
  content grow without a new owner?). So far each PRIMARY change arrived as a
  single event and the sizes matched.
- 1Password's MIME hints; password managers that clear the clipboard
  themselves versus `restore-on-owner-loss`.
- X11 sessions (Wayclip targets Wayland; MetaSelection exists on X11 too).
- Cinnamon versions other than 6.8.
