# Sídliště, nové UI a 30 miniher: plán stavby

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Nová mapa Sídliště po půlnoci, nové UI na PC i telefonu a 30 nových miniher bez psaní.

**Architecture:** Úkol 0 připraví v kódu společná rozhraní, aby tři subagenti mohli v 1. kole pracovat naráz. Každá minihra je pak samostatná složka se stejným rozhraním, která skládá společné ovládací prvky telefonu, společnou logiku a vlastní 3D scénu. Seznam miniher se čte ze složky, takže se úkoly o společné soubory nepřetahují.

**Tech Stack:** Godot 4.8 (GDScript), Sculta MCP přes `grafika/postav.py`, bash testy `testy/vse.sh`.

**Spec:** [2026-12-28-sidliste-ui-a-30-miniher-design.md](../specs/2026-12-28-sidliste-ui-a-30-miniher-design.md)

## Global Constraints

- Nejvýš 3 subagenti najednou, všichni na modelu Opus 5.6. Každý má vlastní pracovní kopii v `.worktrees/` a vlastní větev z `sidliste`. Slučuje jen řídicí session.
- Telefon nenačítá nic z `assets/` ani z `herna/`. Obrázky pro telefon patří do `ui/obrazky/`.
- `core/` a `minihry/*/logic.gd` jsou bez uzlů, náhoda jen z `ctx.rng`, žádný čas ze systému.
- Pohled pro jednoho hráče nikdy neobsahuje tajemství druhého, dokud hra neodhaluje.
- Texty pro hráče česky, bez rodu hráče, s diakritikou. Názvy v kódu anglicky, komentáře česky. `id` miniher, složek a modelů česky bez diakritiky podle návrhu.
- Hry s joystickem mají v `info()` klíč `landscape = true` a celé se hrají s telefonem na šířku, včetně pravidel a pauzy.
- V minihrách se na telefonu nepíše: žádný `LineEdit` ani `TextEdit`. Žádné kvízové ani jiné textové otázky.
- Žádné postavy, názvy ani grafika z Mario Party.
- Modely vznikají skripty `grafika/modely/<nazev>.sculta` a příkazem `python grafika/postav.py <nazev> --nahled <slozka>`. Hotový `.glb` má nejvýš 1,5 MB.
- Assety se načítají za běhu přes `load()`, ne `preload()`.
- Nejdřív test, který selže, potom kód. Commity po hotových kusech, anglické příkazy, česká zpráva, na konci `Co-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>`.
- Nikdo nepushuje, neslučuje a nesahá na cizí pracovní kopii. Ukončuje se jen program, který dotyčný sám spustil.
- Minihra trvá 20 až 60 s, má pevný strop a skončí i bez jediného dotyku.
- Handicap jen v hrách na rychlost a sílu, nejvýš 10 %.
- Výkon na tomto PC při 1600×900: aspoň 90 FPS na mapě i ve scénách.

## Review Focus

1. Telefon se během minihry odpojí a vrátí: scéna i obrazovka se postaví znovu uprostřed hry a ukážou správný stav, bez falešných animací za staré body. Test v každé minihře.
2. Dva prsty najednou (joystick a tlačítko): ani jeden vstup se neztratí a puštění jednoho prstu nepustí druhý. Test u joysticku v úkolu 3.
3. Hráč pustí prst mimo prvek nebo přijde pauza při držení: drženo se musí ukončit. Test u podržení v úkolu 3.
4. Oba dohrají ve stejném okamžiku nebo se stejným skóre: výsledek je remíza, ne výhra hráče 0. Test v každém souboji.
5. Úzký i vysoký displej (360×640 až 412×915): nic se neořízne a palec dosáhne. Test rozměrů v úkolu 2 a snímky telefonu u každé minihry.

## Společná rozhraní (vznikají v úkolu 0)

```gdscript
# herna/board_map.gd: základ mapy, Hill i Estate z něj dědí
class_name BoardMap extends Node3D
static func create(id: String, board: Board) -> BoardMap      # "kopec" | "sidliste"
func follow(player: int) -> void                              # -1 = celek
func set_pawns(ids: Array[String], positions: Array[int]) -> void
func pawn(player: int) -> Pawn
func walk(player: int, from: int, to: int) -> void            # await

# herna/scene_hud.gd: popisky scén miniher
class_name SceneHud extends Control
func title(text: String, color := Ui.GOLD) -> void
func note(text: String, color := Ui.CREAM) -> void
func corner(player: int, player_name: String, text: String) -> void
func clock(left: float, total: float) -> void                 # left < 0 schová
func score(player: int, points: int, need: int) -> void       # need = 0 jen číslo, points < 0 schová
func verdict(text: String, color: Color) -> void              # velký nápis, "" schová

# herna/scene_screen.gd: zkratky title/note/corner/clock/score/verdict volají SceneHud

# ui/ui.gd: dnešní funkce zůstávají, nově
static func heading(text: String, size := 40, color := Ui.GOLD) -> Label   # písmo Bungee
static func picture(name: String, size := 64.0) -> TextureRect             # ui/obrazky/<name>.webp

# minihry/registry.gd: ids() vrací složky v minihry/, které mají logic.gd

# info() minihry má navíc klíč
controls: Array[String]   # "joystick" | "tlacitko" | "podrzeni" | "svih" | "tah" | "naklon" | "vyber" | "kolecko" | "posuvnik" | "klepani"

# testy/hry/<id>.gd: vzorek hry pro snímky a pro zkoušku náhodnými vstupy
extends GameSample
func moments() -> Array                # [{view = pohled PC, phones = [pohled 0, pohled 1], wait = sekundy}]
func input(rng, view: Dictionary) -> Dictionary   # uvěřitelný vstup hráče podle jeho pohledu
```

---

### Task 0: Příprava společných rozhraní (řídicí session)

**Files:** Create `herna/board_map.gd`, `herna/scene_hud.gd`, `testy/game_sample.gd`, `testy/hry/*.gd` pro 4 staré hry, `ui/pisma/Bungee-Regular.ttf`, `ui/pisma/OFL.txt`. Modify `herna/hill.gd`, `herna/scene_screen.gd`, `herna/herna.gd`, `herna/look.gd`, `minihry/registry.gd`, `minihry/*/logic.gd`, `ui/ui.gd`, `net/net.gd`, `testy/ukazka_miniher.gd`, `testy/test_fuzz.gd`, `.gitignore`. Delete `minihry/malir/`, `core/word_match.gd`, `data/slova.json` a jejich testy.

- [ ] Test: `MinigameRegistry.ids()` neobsahuje `malir` a obsahuje právě složky s `logic.gd`; `BoardMap.create("kopec", b)` je `Hill`; Bungee má všechny znaky `ěščřžýáíéúůťďňóĚŠČŘŽÝÁÍÉÚŮŤĎŇÓ`; obrazovky telefonu miniher nemají `LineEdit`. Vidět je selhat.
- [ ] Implementovat rozhraní výše, `Net.PROTO` na 2, `Look.add_night(parent, fog := 0.006)` jako výchozí noční prostředí.
- [ ] `bash testy/vse.sh` bez chyb, commit.

### Task 1: Mapa Sídliště po půlnoci (kolo 1, subagent 1)

**Files:** Create `herna/estate.gd`, `herna/estate_geometry.gd`, modely, `ui/obrazky/mapa_kopec.webp`, `ui/obrazky/mapa_sidliste.webp` (640×360), `testy/test_estate.gd`. Modify `herna/board_map.gd`, `herna/look.gd`, `core/game_state.gd`, `herna/herna.gd` (jen místa, kde vzniká mapa), `testy/ukazka.gd`.

**Interfaces:** Produces `EstateGeometry.points(length: int) -> PackedVector3Array`, `GameState.DEFAULTS.map = "sidliste"`; `GameState.from_dict` bez `settings.map` doplní `"kopec"`.

- [ ] Testy geometrie pro 30, 45 a 60: počet bodů `length + 1`; rozestup po cestě stejný (±3 %) a aspoň 1,4; žádné dva nesousední body blíž než 1,3; poslední bod je nejvýš; části cesty jdou v pořadí zastávka, dvůr, pasáž, lešení, střecha.
- [ ] Testy mapy: stará uložená partie se otevře na kopci, nová na sídlišti; chůze skončí na správném poli; dvě figurky na jednom poli stojí vedle sebe.
- [ ] Postavit mapu podle části 4 návrhu, aspoň 20 nových modelů, život v okolí (okna, neon, silueta, holub, pára).
- [ ] Snímky: celek, každá ze 4 částí, stánek, střecha, figurka zblízka. Prohlédnout a opravit, dokud není všechno čitelné a hezké.
- [ ] Aspoň 90 FPS v celku i zblízka, všechny testy, commit.

### Task 2: UI pro PC i telefon (kolo 1, subagent 2)

**Files:** Modify `ui/*`, `herna/hud.gd`, `herna/scene_hud.gd` (vzhled, ne rozhraní), `herna/screens/*`, `herna/finale*`, `ovladac/ovladac.gd` (vzhled), `ovladac/screens/*`, `minihry/{serif,pretahovana,minove_pole,telepatie}/phone.gd`, `herna/herna.gd` (jen přechody a volání obrazovek). Create `ui/obrazky/*`, `grafika/obrazky.gd` (nástroj, který vyfotí modely do `ui/obrazky/`), `testy/test_ui.gd`, `testy/ukazka_ui.gd`.

**Interfaces:** Produces `Ui.heading`, `Ui.picture`, `Ui.portrait(id: String, size: float) -> Control`, `Ui.badge(text: String, color: Color) -> Control`, `Ui.money(n: int)`, `Ui.clubs(n: int)`, `Ui.puffs(n: int)` (ikona s číslem), ikony `ovladani_<nazev>` pro každý druh z `controls`. Nástroj: `"$G" --path . -s grafika/obrazky.gd -- --modely=pizza,holub` uloží `ui/obrazky/<model>.webp` 256×256 s průhledným pozadím.

- [ ] Testy: každý prvek `Ui` vrací platný uzel; obrazovky telefonu se při 360×640 a 412×915 vejdou (žádný viditelný `Control` mimo displej); všechny ikony ovládání existují; portréty všech 6 figurek existují.
- [ ] Nastavení na PC má výběr mapy obrázkem (`settings.map`), když obrázek chybí, ukáže název.
- [ ] Vzhled podle části 5 návrhu na všech obrazovkách PC i telefonu. Přechody nejvýš 0,3 s a nikdy neblokují vstup.
- [ ] `testy/ukazka_ui.gd` vyfotí každou obrazovku PC (1600×900) a telefonu (405×720). Prohlédnout a opravit.
- [ ] Všechny testy, commit.

### Task 3: Společný základ miniher a tři vzorové hry (kolo 1, subagent 3)

**Files:** Create `ovladac/ovladani/{joystick,hold_button,swipe_area,draw_area,tilt,picture_grid,dial,slider}.gd`, `core/hry/{secret_choice,rounds,arena}.gd`, `minihry/{garaze,sumo,deka}/{logic,phone,pc}.gd`, `testy/hry/{garaze,sumo,deka}.gd`, testy, `docs/minihry.md`. Modify `herna/herna.gd` (jen odesílání pohledů), `herna/scene_screen.gd`, `testy/play.gd`, `testy/ukazka_miniher.gd`.

**Interfaces:** Produces
- `Joystick`: signál `moved(direction: Vector2)`, délka 0 až 1, nejvýš 20× za sekundu, po puštění vždy `Vector2.ZERO`.
- `HoldButton`: signály `pressed_down`, `released(seconds: float)`; pustí se i při ztrátě okna, pauze a zmizení prvku.
- `SwipeArea`: `swiped(direction: String, speed: float)`, směry `"nahoru" "dolu" "vlevo" "vpravo"`, a `flung(vector: Vector2)`.
- `DrawArea`: `stroke(points: PackedVector2Array, start: bool)` v rozsahu 0 až 1.
- `Tilt`: `tilted(value: float)` od −1 do 1, výchozí poloha při startu, bez senzoru posuvník.
- `PictureGrid`: `chosen(ids: Array[String])`, `set_items(items: Array, count: int)`, zamčení po volbě.
- `Dial`: `changed(value: int)`; `SliderBar`: `slid(value: float)` 0 až 1.
- `SecretChoice` (logika): kola, tajné volby obou, odhalení, počítání shod, různé pořadí pro každý telefon.
- `Rounds`: počítání kol, výhra na N, časový strop, remíza.
- `Arena`: pohyb a srážky kruhů s pevným krokem, okraj obdélník nebo kruh.
- Všechny ovládací prvky berou víc prstů najednou přes `InputEventScreenTouch`/`Drag` a na PC myš.
- `docs/minihry.md`: návod, podle kterého další autor udělá minihru, včetně příkazů pro test, snímky a hru robotů.

- [ ] Testy prvků (dva prsty, puštění mimo, pauza při držení, nejvýš 20 zpráv za sekundu) a logiky základu. Vidět je selhat, potom napsat kód.
- [ ] Síť: vstup s `live = true` nevyvolá okamžité odeslání pohledů, počká na pravidelné. Test: 40 takových vstupů za sekundu nevyvolá víc než 16 odeslání za sekundu.
- [ ] Garáže, Sumo a Deka podle tabulek v části 6 návrhu, každá podle „Definice hotové minihry“ níže.
- [ ] `testy/play.gd --jen=<id>` spustí hru rovnou v dané minihře a roboti v oknech Ovladačů používají vstupy ze vzorku `testy/hry/<id>.gd`.
- [ ] Všechny testy, commit.

### Task 4: Peníze, četnost rvaček a paměť dvojice (řídicí session, vedle kola 1)

**Files:** Modify `core/stake.gd`, `core/game_state.gd` (`interval = 1`), `core/game_flow.gd`, `core/minigame_deck.gd`, `herna/herna.gd` (založení a uložení partie), `testy/test_simulation.gd`. Create `core/pair_memory.gd`, `testy/test_pair_memory.gd`.

**Interfaces:** Produces `PairMemory.read(tokens: Array[String], path := PATH) -> Dictionary` a `write(tokens, used_minigames, minigame_memory, path := PATH)`; klíč je dvojice tokenů bez ohledu na pořadí; údaje podle hráče (`last_*`) se při prohození sedadel přepočtou.

- [ ] Testy: odměny při `interval == 1` podle návrhu (souboj +6 a +2, u Hulivy +3 a +1, remíza +3, kooperace +4, u Hulivy +2), při 2 a 3 beze změny; paměť přežije novou partii i nové spuštění; jiná dvojice má vlastní; poškozený soubor se zahodí bez pádu.
- [ ] Simulace vypíše podíl zastávek, kde má hráč na Palici, a ověří 0,40 až 0,55 a nejvýš 16 potahů na střední mapě při `interval = 1`. Když nevyjde, upravit odměny, potom podíl sázek.
- [ ] Všechny testy, commit.

### Task 5: Sloučení a kontrola 1. kola (řídicí session)

- [ ] Sloučit větve, všechny testy, celá partie robotů na obou mapách, prohlédnout všechny snímky PC i telefonu.
- [ ] Jeden čerstvý recenzent projde rozdíl kola. Závažné nálezy opravit před 2. kolem, a to i v `docs/minihry.md`.

### Definice hotové minihry (platí pro úkoly 3 a 6 až 20)

**Files:** `minihry/<id>/{logic,phone,pc}.gd`, `testy/hry/<id>.gd`, `testy/test_<id>.gd`, vlastní modely a `ui/obrazky/` pro telefon. Společné soubory se nemění. Když v základu něco chybí, autor to napíše do hlášení, nebo přidá zpětně slučitelnou funkci ve vlastním commitu.

1. Testy logiky: výhra každého hráče, remíza nebo neúspěch, strop, neplatné vstupy, konec bez dotyku, handicap (jen kde platí), pojistka proti dohodě (jen „Oba stejně“).
2. Test tajemství: `view_for(0)` neobsahuje nic, co prozradí volbu hráče 1.
3. Test scény a telefonu: postaví se uprostřed hry a ukážou správný stav, `phone.gd` se vejde na 360×640.
4. Hra přes síť s roboty (`testy/play.gd --jen=<id>`) skončí bez chyb ve výpisu.
5. Snímky PC i telefonu ze začátku, průběhu a konce, autor je prohlédl a opravil. Scéna má vlastní prostředí, aspoň 2 vlastní nové modely, figurky reagují na dění a výsledek je poznat bez čtení.
6. Aspoň 90 FPS, `bash testy/vse.sh` bez chyb, commit.

### Task V1: Mapa Schody do Valhaly (kolo 2, přednostně)

**Files:** Create `herna/valhalla.gd`, `herna/valhalla_geometry.gd` a pomocné soubory podle potřeby, `testy/test_valhalla.gd`, `ui/obrazky/mapa_valhala.webp`, modely `valhala_*`. Modify `herna/board_map.gd` (`create`), `herna/herna.gd` (událost `vrchol`), výběr mapy v nastavení, `testy/ukazka.gd`, `data/moderator.json`.

**Interfaces:** Consumes: `BoardMap` z úkolu 1, `GameFlow.RACE_MAPS`, událost `vrchol {player, first}` a hned po ní `vitez {player}` (fáze `finale` se přeskočí). Produces: modely `valhala_brana_leva`, `valhala_brana_prava`, `valhala_brana_ram`, `valhala_brko`, `valhala_schod`, `valhala_pochoden` pro úkol V2 a `Valhalla.open_gates()` (await).

- [ ] Testy: geometrie pro 30, 45 a 60 polí (stoupá, pole se nepřekrývají, kamera má volný výhled); brány jsou zavřené, po `open_gates()` otevřené, a otevřené jsou i po načtení partie s hráčem na vrcholu.
- [ ] Společné modely bran a brka jako první, v samostatném commitu, čeká na ně úkol V2.
- [ ] Scéna, otevření bran s obřím brkem, kouřem a zlatým světlem (nejvýš 5 s), texty moderátora pro tuhle mapu. V nastavení je u mapy napsáno, že vyhrává první na vrcholu.
- [ ] Snímky `--mapa=valhala` včetně otevřených bran, ≥ 90 FPS, commit.

### Task V2: Minihra Schody do Valhaly (kolo 2, místo Schodů z úkolu 7)

**Files:** Create `minihry/valhala/{phone,pc}.gd`, `testy/hry/valhala.gd`. Pravidla a testy jsou hotové ve větvi `logika` (`minihry/valhala/logic.gd`, `testy/test_valhala.gd`).

**Interfaces:** Consumes: modely z úkolu V1, `result().clubs`. Produces: nic.

- [ ] Telefon předbíhá: klepnutí se ukáže hned, PC ho potvrdí. Dvě velké plochy, vidět je dalších 6 schodů.
- [ ] PC: obě figurky pořád v záběru, i když je jedna o několik podest výš. Brány se otevřou jen tomu, kdo opravdu došel (`gate`), vítěz stojí u obřího brka.
- [ ] Definice hotové minihry, commit.

### Task J1: Tanky (řídicí session, vedle kola 2) **[zadání 28. 12.]**

`tanky` podle části 6 F návrhu a definice hotové minihry. Bludiště je samostatná třída `minihry/tanky/maze.gd`.

### Task J2: Holubí nálet a Hokejbal (kolo 2)

`nalet` (pravidla a testy hotové ve větvi `logika`) a `hokejbal` (část 6 F). Definice hotové minihry platí pro každou zvlášť, každá hra má vlastní commit.

### Task J3: Petardy a UFO a krávy (kolo 2)

`petardy` a `ufo` (část 6 F). Definice hotové minihry platí pro každou zvlášť, každá hra má vlastní commit.

### Task J4: Kocour a myš a Koulovaná (kolo 3)

`kocour` a `koulovacka` (část 6 F). Definice hotové minihry platí pro každou zvlášť, každá hra má vlastní commit.

### Tasks 6–20: Zbylých 27 miniher

Pravidla, ovládání, scéna a podmínka výhry každé hry jsou v části 6 návrhu. Číslo úkolu, kolo a `id`:

| Úkol | Kolo | Hry | Úkol | Kolo | Hry | Úkol | Kolo | Hry |
|---|---|---|---|---|---|---|---|---|
| 6 | 2 | `pizza`, `skvrny` | 7 | 2 | `plamenak`, `valhala` (viz V2) | 8 | 3 | `kolobezky` (`nalet` je v J2) |
| 9 | 3 | `sraz`, `cesta_domu` | 10 | 3 | `okna`, `popelnice` | 11 | 3 | `rozvoz`, `voziky` |
| 12 | 4 | `tanecek`, `ohnostroj` | 13 | 4 | `pinec`, `rizky` | 14 | 4 | `stehovani`, `babka_okno` |
| 15 | 5 | `holubi`, `kelimky` | 16 | 5 | `paserak`, `kosik` | 17 | 5 | `zachod`, `zabradli` |
| 18 | 6 | `kapr` | 19 | 6 | `motani` | 20 | 6 | `pojistky` |

Po každém kole řídicí session sloučí větve, spustí všechny testy, prohlédne snímky a slabé hry vrátí autorovi. Po 2. kole sestaví zkušební `build/Huliva.exe` a `build/huliva.apk`.

### Tasks M1–M3: Minihry a aktivity podle mapy (kolo 7) **[zadání 28. 12.]**

Jeden subagent na mapu: M1 sídliště (`klepadlo`, `autobus`, `sprejeri`, aktivity `automat`, `kos`, `vytah`), M2 kopec (`sekacky`, `strelnice`, `ovce`, aktivity `houby`, `polena`, `med`), M3 Valhala (`kladivo`, `blesky`, `drakkar`, aktivity `sekery`, `medovina`, `runy`). Pravidla jsou v částech 6 D a 6 E návrhu.

**Interfaces:** Consumes: `info().maps`, `info().kind == "solo"`, `Minigame.active_player`, výsledek aktivity `{points = 0 až 3}`, `MinigameRegistry.pool(map)` a `activities(map)`, `GameFlow._land_on_activity()`, události `aktivita {player, info}` a `aktivita_konec {player, info, points, amount}`.

- [ ] Minihry podle definice hotové minihry. Aktivity také, jen místo výhry obou hráčů se testuje zisk 0, 1, 2 a 3 bodů, konec do 20 s bez dotyku s 0 body a to, že náhodné vstupy nevynesou v průměru víc než 1 bod.
- [ ] Aktivita se odehrává na kulise své mapy a hraje ji figurka `active_player`, soupeř v ní může být divákem.
- [ ] Test: na každé mapě vrací `activities(map)` aspoň 3 hry a `pool(map)` aspoň 43.

### Task 21: Ladění celku (kolo 8)

- [ ] Tři subagenti: (a) vzhled a texty všech 49 miniher a 9 aktivit vedle sebe, (b) ovládání, vyvážení a časy podle robotů, (c) výkon, paměť a dlouhý běh deseti partií.
- [ ] Partie robotů na všech třech mapách se všemi hrami bez chyb ve výpisu.

### Task 22: Závěr (řídicí session)

- [ ] Čerstvý recenzent projde celou větev proti návrhu. Závažné nálezy opravit testem a kódem.
- [ ] README, verze 0.2.0 v `project.godot`, `export_presets.cfg` a `instalator/huliva.iss`, sestavit EXE, instalátor a APK, zkusit spuštění a podpis.
- [ ] Sloučení do `main` a vydání na GitHubu nabídnout uživateli, samo se neprovede.
