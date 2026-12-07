# Wayclip

**Clipboard history for Cinnamon on Wayland** – made for Linux Mint 27.

Wayclip is a Cinnamon panel applet that keeps a history of everything you copy
with Ctrl+C *and* everything you select with the mouse, and lets you put any of
it back with one click. It runs inside Cinnamon and reacts to clipboard changes
the moment they happen. It never polls.

![The Wayclip window](docs/screenshots/window.png)

## Why another clipboard manager?

After switching Linux Mint 27 to the Wayland session, none of the usual
clipboard managers worked properly:

- **Parcellite and other X11 managers** only see clipboard changes from X11
  (XWayland) applications. Copies from native Wayland apps never reach them.
- **wl-clipboard + cliphist, CopyQ, clipman, …** need a Wayland protocol that
  lets a background program watch the clipboard (`ext-data-control` or
  `wlr-data-control`). Cinnamon's compositor (Muffin) does not offer it, so
  they cannot follow the clipboard on Cinnamon at all.
- **Existing Cinnamon applets** either poll the clipboard several times per
  second forever (and read images through X11 tools), or depend on the GPaste
  daemon, which has the same Wayland problem as above.

Cinnamon *is* the Wayland compositor, though, and code running inside it can
listen to clipboard events directly. Wayclip does exactly that, through
Muffin's `MetaSelection` API: no polling, no extra protocol, no daemon. It sees
native Wayland and XWayland applications alike.

## Features

- **Two clipboards, two columns.** Linux has two clipboards: the one you fill
  with Ctrl+C and paste with Ctrl+V, and the mouse selection you paste with the
  middle button. Wayclip keeps a history of both and shows them side by side.
  Each can be tracked or ignored separately.
- **Pick an entry, paste it.** Click an entry to put it back into its
  clipboard; the window closes and the original application has focus again,
  so Ctrl+V or a middle click pastes it right away. The entry the clipboard
  holds right now is highlighted.
- **See it in full.** When a text does not fit on its line, an eye button
  opens the whole text in a scrollable view. For images it shows them as
  large as the screen allows.
- **Drag between clipboards.** Drag an entry from one column to the other to
  make it available there (copy or move, your choice). The rows move apart
  where it will land. The window stays open, so you can drag several.
- **Merge clipboards** (optional). One history, and whatever you copy *or*
  select can be pasted with both Ctrl+V and the middle button.
- **Smart about selections.** You usually select text with the mouse before
  pressing Ctrl+C; Wayclip then keeps the entry only in the Ctrl+C column
  instead of listing it twice.
- **Images.** Copied images (PNG) are kept with a thumbnail and can be pasted
  again.
- **QR and bar codes.** If a copied image contains a QR or bar code, a code
  button appears next to it. One click adds the text of every code in the
  image to the same clipboard (requires `zbar-tools`).
- **History that survives.** The history is saved to disk (by default
  `~/.local/state/wayclip`, private to you) and comes back after a restart.
  The folder can be changed; persistence can be switched off.
- **Keeps the clipboard alive.** When the application you copied from closes,
  Wayclip takes over, so the content can still be pasted.
- **Respects password managers.** Content marked as secret by password managers
  (`x-kde-passwordManagerHint`, used by KeePassXC and others) is never stored.
- **Light on Cinnamon.** Size limits keep large copies out of memory, and
  nothing runs while nothing happens.
- **Keyboard friendly.** Open it with **Ctrl+Alt+H** (configurable) and use it
  without a mouse.
- **Copied files.** Files copied in a file manager stay in the history as a
  list. Choose the entry later and paste the files again in Nemo.
- **Deletes tokens and keys by itself.** Text that looks like an API token or
  a private key is never saved and disappears after a minute, from the history
  and from the clipboard. The patterns can be edited in the settings.
- **Privacy mode.** For screen sharing and streaming, the window can open with
  all contents blurred. X shows them.
- **Favorites.** Keep entries you use often in a panel at the right edge of the
  window. Drag an entry onto it, or press F. A click puts a favorite on top of
  both clipboards. Favorites are saved to disk even when the history is not, and
  *Clear history* keeps them.
- **English and Czech.**

| Favorites | Search |
|---|---|
| ![Favorites](docs/screenshots/window-favorites.png) | ![Search](docs/screenshots/window-search.png) |

| Privacy mode | Merged clipboards |
|---|---|
| ![Privacy mode](docs/screenshots/window-privacy.png) | ![Merged mode](docs/screenshots/window-merged.png) |

| Panel menu |
|---|
| ![Panel menu](docs/screenshots/menu.png) |

## Using it

Open the window with **Ctrl+Alt+H** or from the panel icon → *Show clipboards*.

| Action | Mouse | Keyboard |
|---|---|---|
| Put an entry back into its clipboard (and close) | click | Enter / Space |
| Move between entries | – | ↑ ↓, Page Up/Down, Home/End |
| Switch columns | – | Tab, ← → |
| Copy/move an entry to the other clipboard | drag it to the other column | – |
| Add an entry to the favorites | drag it onto the star at the right edge | F |
| Open the favorites | point at the star | Tab, ← → |
| Put a favorite on top of both clipboards (and close) | click | Enter / Space |
| Copy a favorite into one clipboard | drag it onto that column | – |
| Change the order of entries | drag them within the column | – |
| Show the whole text or a larger image | eye button | V |
| Scroll the text, back to the list | wheel, click outside | ↑ ↓, Page Up/Down, Home/End, Esc |
| Add the text of QR/bar codes in an image | code button | Q |
| Search, show everything again | – | K and type, Esc |
| Show or hide the contents (privacy mode) | eye in the top right corner | X (F2 while searching) |
| Delete an entry | ✕ | Delete / Backspace (Delete only, while searching) |
| Bring back what you deleted | – | Ctrl+Z (until the window closes) |
| Close | click outside | Esc |
| Settings | gear in the top right corner | – |

Delete and F act on the entry under the mouse. When the mouse is not over an
entry, or the keyboard moved since the mouse did, they act on the selected one.

The favorites panel slides out while the mouse is on it, while you drag an
entry over it, and while the keyboard selection is in it. Search and privacy
mode apply to it as well. There can be as many favorites as the clipboard
history length. Sensitive data cannot be added.

Search ignores case and accents. Matches are marked in the list. When a match
is only in the part of the text the row does not show, the eye button is marked
instead, and the full view scrolls to it. The next K starts with the last
search.

The order of entries is the order in which they arrived. Clicking an entry only
makes it the active one. Copying it again moves it to the top. A dragged entry
lands where you drop it, also within its own column.

The panel menu has switches for tracking each clipboard and for merging them,
plus *Clear history* and *Settings*.

## Installation

Requirements: **Cinnamon 6.8** (Linux Mint 27) in a **Wayland** session.
Optional: `zbar-tools` for QR/bar code detection.

### From Cinnamon Spices

Once published: *System Settings → Applets → Download*, search for
**Wayclip**, install, and add it to a panel.

### Debian package

Download `wayclip_<version>_all.deb` from the
[Releases](https://github.com/wociscz/wayclip/releases) page, then:

```sh
sudo apt install ./wayclip_*_all.deb
```

The package recommends `zbar-tools`, so apt installs it as well. Then add
*Wayclip* to a panel in *System Settings → Applets*.

### From source

```sh
git clone https://github.com/wociscz/wayclip.git
cd wayclip
./install.sh                         # installs into ~/.local/share/cinnamon/applets
sudo apt install zbar-tools          # optional, for QR/bar codes
```

Then add *Wayclip* to a panel in *System Settings → Applets*. Run
`./install.sh` again after `git pull` to update; `./install.sh --remove`
uninstalls.

If both the .deb and a copy in `~/.local` are installed, Cinnamon uses the one
in `~/.local`.

## Settings

![Settings](docs/screenshots/settings.png)

| Setting | Default |
|---|---|
| Track the clipboard (Ctrl+C) | on |
| Track the mouse selection | on |
| Merge clipboards | off |
| Store images | on |
| Store copied files (the list, not their content) | on |
| Detect QR/bar codes (shown when `zbarimg` is installed) | on |
| Do not store content from password managers | on |
| Delete sensitive data automatically, after | on, 60 seconds |
| Keep the clipboard when an application closes | on |
| History length: clipboard / mouse selection | 50 / 15 items |
| Maximum text / image size | 1024 KiB / 5 MiB |
| Save the history to disk | on |
| History folder | `~/.local/state/wayclip` |
| Dragging an item to the other clipboard | copy |
| Privacy mode: blur the contents when the window opens | off |
| Favorites in the clipboard window | on |
| Show the clipboard window | Ctrl+Alt+H |
| Debug output to the log | off |

## Privacy

- The history stays on your computer. Saved files are readable by you only
  (folder `0700`, files `0600`). Switching *Save the history to disk* off
  deletes them.
- Text that matches one of the sensitive patterns (API tokens of GitHub,
  GitLab, AWS, Slack, Stripe, Google, OpenAI, Anthropic, npm and PyPI, JSON
  Web Tokens, private keys) is never written to disk. After the set time it is
  deleted from the history and from the clipboard, and a note with the
  pattern's name stays in its place until it drops out of the history. The
  patterns are JavaScript regular expressions and can be edited.
- Content that password managers mark as secret is never stored. Applications
  that do not mark their secrets cannot be told apart from normal copies, so
  switch persistence off if that matters to you.
- The debug log records clipboard *events* (type, size, timing), never their
  content.
- Favorites are always saved to disk (`favorites.json` and `fav-*.png` in the
  history folder), even with *Save the history to disk* off. Do not keep
  passwords in them. Turning favorites off hides them and keeps the files.
- Privacy mode blurs the contents in the window until you show them, for
  screen sharing and streaming. It only covers the Wayclip window.
- QR/bar code detection runs locally (`zbarimg`) on a temporary private file
  that is deleted right away.

## Development

See [docs/DEVELOPMENT.md](docs/DEVELOPMENT.md) for how Wayclip works inside,
how to test changes, and how releases are built.

Translations live in `applet/po/`. Run `tools/makepot.py` after changing
strings, then translate `applet/po/<language>.po`.

## License

GPL-3.0-or-later. See [LICENSE](LICENSE).

© woc.is · <https://woc.is>
