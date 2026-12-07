# Wayclip 1.2.0 – TODO

Pracovní seznam pro větev `v1.2.0`. Před sloučením do `main` ho smažeme.

Hotovo už v této větvi: mazání položky pod myší s animací, hledání (K),
režim soukromí (rozmazání, X), prohlížeč řeže dlouhé texty podle bajtů.

## Stav

Hotovo a commitnuto: A, B, C, D, E. Další na řadě je F.

E zbývá ověřit rukama (Jan): skutečné najetí myší na ouško, tažení
myší s mezerou (do oblíbených, v nich, z nich na sloupec, mezi
schránkami, rolování u okraje). Přes Eval prošlo vysunutí,
hledání, Tab/šipky, mazání s Ctrl+Z, klik (obě schránky), sloučený
režim, vypnutí přepínače a ukládání. Tažení jen simulované.

Poznámky pro testování naživo (přes `org.Cinnamon.Eval`): pracovat jen
s vloženými `wayclip-test*` položkami a hledat je podle textu, hlídat
limit délky historie (vložení vytlačí nejstarší skutečnou položku),
po testu vrátit nastavení i obsah schránek. Virtuální klávesnice
neposílá aplikacím Ctrl, Wayclip ale klávesy z ní dostává.

## A. Vrácení smazání (Ctrl+Z)

- [x] Ctrl+Z vrátí naposledy smazanou položku na její původní místo
      a do původního sloupce (opakovaně, víc kroků zpět).
- [x] Paměť smazaných platí jen do zavření okna, na disk nic.
- [x] Vrácená položka se objeví animací (opak mazání).
- [x] Ctrl+Z i při hledání (v poli hledání jinak nic nedělá).
- [x] Nápověda v hlavičce, README, DEVELOPMENT.md.

## B. Posun seznamu a sloučený režim

- [x] Překreslení seznamu (nová kopie při otevřeném okně, přetažení,
      Q) zachová posun každého sloupce, nesmí odskočit nahoru.
- [x] Otestovat sloučený režim: mazání, Ctrl+Z, hledání, soukromí,
      prohlížeč, QR. Bez přepnutí uživatelova nastavení natrvalo
      (vrátit po testu).

## C. Citlivé údaje s automatickým zmizením

Nastavení (nová sekce):
- [x] Přepínač „Automaticky mazat citlivé údaje“.
- [x] Doba do zmizení (výchozí 60 s).
- [x] Editor vzorů: seznam (zapnuto, název, regulární výraz), typ
      nastavení `list` v Cinnamonu. Neplatný výraz se přeskočí a zapíše
      do logu.
- [x] Výchozí vzory: GitHub (`ghp_`, `gho_`, `ghu_`, `ghs_`, `ghr_`,
      `github_pat_`), GitLab (`glpat-`), AWS přístupový klíč (`AKIA…`),
      Slack (`xox…-`), Stripe (`sk_live_`, `rk_live_`), Google API
      (`AIza…`), OpenAI (`sk-…`), Anthropic (`sk-ant-…`), npm (`npm_`),
      PyPI (`pypi-`), JWT (`eyJ….eyJ….…`), privátní klíč
      (`-----BEGIN … PRIVATE KEY-----`).
      Čísla karet zatím ne, bez kontroly Luhnem je moc falešných shod.

Chování:
- [x] Položka, která odpovídá vzoru, se nikdy neukládá na disk.
- [x] V okně má u sebe hodiny: kruhová výseč, která ubývá (kreslená,
      v barvách ostatních ikon), aktualizace jen při otevřeném okně.
- [x] Po uplynutí doby se položka nahradí zástupcem „Odstraněno:
      <název vzoru>“. Ten nejde vybrat, přetáhnout, prohlédnout ani
      najít hledáním. Zmizí, až vypadne přes limit délky historie.
      Na disk se neukládá.
- [x] Pokud schránka v tu chvíli pořád drží ten údaj, vyprázdní se
      taky (jako to dělají správci hesel). Odsouhlaseno.
- [x] „Zachovat schránku po zavření aplikace“ takový údaj nikdy
      neobnoví.
- [x] Platí pro obě schránky i pro sloučený režim.

## D. Kopírování souborů

- [x] Nemo nabízí `x-special/gnome-copied-files` a `text/uri-list`.
      Jan ověřil naživo: Ctrl+C v Nemu a Ctrl+V z historie funguje.
- [x] Uložit seznam s položkou, při výběru z historie nabídnout znovu
      (`x-special/gnome-copied-files`, Muffin umí jen jeden typ, takže
      se taková položka nevloží jako text).
- [x] Řádek: ikona souboru s počtem a názvy, cesty v prohlížeči.
- [x] Vyjmutí (Ctrl+X) z historie nabízet jako kopírování.
- [x] Uložení na disk (jen URI), hledání v cestách.
- [x] Přepínač v nastavení (výchozí zapnuto).

## E. Oblíbené

- [x] Třetí sloupec vpravo, sbalený do úzkého ouška. Rozbalí se po
      najetí myší a při tažení položky nad ouško. Překrývá sloupce,
      nemění jejich šířku.
- [x] Přetažení položky ze schránky do oblíbených ji přidá (zkopíruje).
- [x] Klik na oblíbenou ji nastaví do obou schránek. Přetažení na
      sloupec ji nastaví jen do té schránky. Ve sloučeném režimu obojí
      stejně.
- [x] Odebrání z oblíbených křížkem (a Ctrl+Z).
- [x] Limit podle nastavení délky historie schránky.
- [x] Vlastní přepínač v nastavení. Když je zapnutý, oblíbené se
      ukládají na disk vždy (i bez ukládání historie) a „Vymazat
      historii“ je nemaže. U přepínače poznámka: nedávat do oblíbených
      důvěrné údaje, ukládají se na disk.
- [x] Citlivé údaje (C) do oblíbených nejdou.
- [x] Klávesnice: Tab/šipky projdou i do oblíbených.
- [x] Hledání a režim soukromí platí i pro oblíbené.
- [x] Navíc klávesa F přidá položku do oblíbených.
- [x] V oblíbených není žádná položka označená jako aktuální.
- [x] Přetažení (i mezi schránkami) vloží položku tam, kam ji pustím.
      Řádky jí animovaně udělají místo, u okraje seznam roluje.
- [x] Přetažením jde řadit oblíbené i sloupce schránek (i sloučený).
- [x] Puštěná položka plynule dojede na místo, pak se seznam překreslí.
- [x] Po dosednutí se seznamy nepřekreslují celé (to na chvíli zastavilo
      Cinnamon i kurzor), jen se na místo mezery vloží jeden řádek.
- [x] Po dosednutí se už nic nedorovnává (mezera pod řádkem se smrští
      s ním, i při mazání).
- [x] Bez fajfky u aktuální položky, stačí podbarvení. Text taženého
      prvku dojede přesně na text řádku.
- [x] Přetažení z oblíbených i do nich okno nezavře. Oblíbená
      přetažená na sloupec se tam vloží jako kopie a nastaví do té
      schránky.

Rozhodnuto bez ptaní (dá se změnit): plné oblíbené další nepřijmou
(nejstarší se nemaže), snížení limitu nic nesmaže, vypnutí přepínače
oblíbené jen skryje a soubory nechá, klik na oblíbenou ji nepřidá do
historie.

## F. Před vydáním 1.2.0

- [ ] Nové snímky do README jen s ukázkovými daty, nikdy se skutečnou
      schránkou (nastavení, okno, hledání, soukromí, oblíbené).
- [ ] Verze 1.2.0 v `metadata.json`, `tools/makepot.py`, Codex na
      české texty, `msgfmt --check`.
- [ ] README, Spices README, DEVELOPMENT.md.
- [ ] `tools/build-deb.sh`, `tools/build-spices.sh`.
- [ ] Smazat tento soubor, sloučit do `main`, tag `v1.2.0`, push
      jen `main` a tag.
