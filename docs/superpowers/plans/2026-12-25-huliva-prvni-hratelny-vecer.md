# Huliva, část 1: První hratelný večer – Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Dva hráči s Android telefony odehrají na PC celou partii: kopec, Palice, 5 miniher, Hulivu a finále.

**Architecture:** Jeden Godot projekt se dvěma rolemi. Herna (PC) drží veškerý stav a pravidla v čistých třídách bez grafiky, Ovladač (telefon) posílá vstupy a kreslí pohled, který dostane. Pravidla vracejí události, PC je přehraje jako animace a teprve potom rozešle nové pohledy.

**Tech Stack:** Godot 4.8 stable, GDScript, ENet, Android APK bez Gradle, Java 17. Žádné doplňky třetích stran.

**Spec:** `docs/superpowers/specs/2026-12-25-huliva-party-hra-design.md`

**Rozsah:** Etapy 1 až 3 ze specifikace. Etapy 4 až 6 (power-upy, Večerka, Průsery, Brigády, zkratky, 10 dalších miniher, hlas moderátora, zvuky, galerie hanby, přezdívky, mlha, výzdoba kopce, reakce čekajícího hráče, úrovně humoru, Klasika) dostanou samostatné plány po prvním odehraném večeru.

## Global Constraints

- Přesně 2 hráči, indexy `0` a `1`. PC má v pohledech hodnotu `-1` (`Minigame.PC`).
- Funguje bez internetu, jen v lokální síti. Hra: UDP `47810`. Hledání: UDP `47811`.
- Texty pro hráče jsou česky s diakritikou. Názvy tříd a funkcí jsou anglicky, názvy složek podle specifikace.
- `core/` a `minihry/*/logic.gd` nesmí používat uzly, scény ani globální náhodu. Náhoda jde vždy přes předaný `RandomNumberGenerator`.
- Tajná data smí být jen v pohledu hráče, kterému patří, a nikdy v pohledu PC před odhalením.
- Huliva: 1 = 40 %, 2 = 30 %, 3 = 20 %, 4 = 10 %.
- Výchozí nastavení: mapa 45, rvačka po 2 kolech, strop 10 potahů, pomoc prohrávajícímu zapnutá.
- Stopka nemá herní trest a nevyvolá žádný komentář.
- Žádné postavy, názvy, zvuky ani grafika z Mario Party.

**Příkazy** (Git Bash, z kořene projektu):

```bash
G=/c/Users/OpiKula/Godot/Godot_v4.8-stable_win64_console.exe
"$G" --headless --path . --import                       # po přidání class_name nebo assetů
"$G" --headless --path . -s testy/run.gd -- board       # testy ze souborů test_board*.gd
bash testy/vse.sh                                       # všechny testy, soubory souběžně
```

## Review Focus

1. **Telefon se uprostřed minihry zamkne.** Hra se pozastaví, po návratu má hráč stejnou obrazovku a minihra pokračuje. (Úkoly 2 a 5)
2. **Dvojité klepnutí na „Hoď“.** Hodí se jednou, druhý vstup se zahodí. (Úkol 5)
3. **PC má víc síťových adaptérů** (VPN, Hyper-V, VirtualBox). Obrazovka ukáže všechny použitelné adresy, ne jednu špatnou. (Úkol 2)
4. **Připojí se třetí zařízení.** Dostane „Plno“ a rozehraná hra se nezmění. (Úkol 2)
5. **Uložená hra je poškozená nebo ze starší verze.** Hra nabídne novou partii a nespadne. (Úkol 4)

## Struktura souborů

```
project.godot, export_presets.cfg, main.tscn, main.gd     výběr role
core/  huliva_dice.gd board.gd player_state.gd game_state.gd economy.gd
       save_file.gd game_flow.gd stake.gd minigame.gd minigame_deck.gd
       handicap.gd finale.gd word_match.gd
net/   net.gd discovery.gd seats.gd addresses.gd
herna/ herna.tscn herna.gd event_player.gd hill_geometry.gd hill.gd
       tetra_die.gd cube_die.gd pawn.gd hud.gd screens/
ovladac/ ovladac.tscn ovladac.gd screens/ fling_area.gd
minihry/<id>/ logic.gd phone.gd pc.gd
data/  postavy.json moderator.json suche_tresty.json slova.json telepatie.json
testy/ run.gd test_case.gd vse.sh test_*.gd
```

---

### Task 1: Projekt, testy a kostka Huliva

**Files:**
- Create: `project.godot`, `.gitignore`, `main.tscn`, `main.gd`, `testy/run.gd`, `testy/test_case.gd`, `testy/vse.sh`, `core/huliva_dice.gd`
- Test: `testy/test_huliva_dice.gd`

**Interfaces:**
- Produces: `HulivaDice.from_percent(p: int) -> int` (p je 0 až 99), `HulivaDice.roll(rng: RandomNumberGenerator) -> int`
- Produces: `TestCase` s `eq(actual, expected, note := "")` a `ok(cond: bool, note := "")`

- [ ] **Step 1: Připrav nástroje.** Stáhni z oficiálního vydání `4.8-stable` na GitHubu `godotengine/godot` soubor `Godot_v4.8-stable_win64.exe.zip` (67 MB) a rozbal ho do `C:\Users\OpiKula\Godot\`. Vedle programu vytvoř prázdný soubor `._sc_`, aby nastavení a šablony zůstaly v této složce. Ověř: `"$G" --version` začíná `4.8.stable`.
- [ ] **Step 2: Založ git a projekt.** `git init -b main`. `.gitignore`: `.godot/`, `build/`, `*.keystore`. V `project.godot` nastav:

```ini
[application]
config/name="Huliva"
run/main_scene="res://main.tscn"
[display]
window/size/viewport_width=1280
window/size/viewport_height=720
window/stretch/mode="canvas_items"
window/stretch/aspect="expand"
window/energy_saving/keep_screen_on=true
window/handheld/orientation=1
[input_devices]
sensors/enable_accelerometer=true
[rendering]
renderer/rendering_method.mobile="gl_compatibility"
textures/vram_compression/import_etc2_astc=true
```

- [ ] **Step 3: Napiš spouštěč testů.** `testy/run.gd` (`extends SceneTree`) načte `testy/test_*.gd`, volitelně jen soubory obsahující argument za `--`. Zavolá s `await` každou metodu začínající `test_` na nové instanci, vypíše `PASS`/`FAIL soubor::metoda` a skončí kódem 1 při chybě nebo nule nalezených testů. `testy/vse.sh` provede `--import` a pak spustí každý soubor jako samostatný proces, nejvýš 4 najednou. Vrátí chybu, pokud selže kterýkoli.
- [ ] **Step 4: Napiš padající test.**

```gdscript
extends TestCase
func test_boundaries():
	for pair in [[0,1],[39,1],[40,2],[69,2],[70,3],[89,3],[90,4],[99,4]]:
		eq(HulivaDice.from_percent(pair[0]), pair[1])
func test_distribution():
	var rng := RandomNumberGenerator.new()
	rng.seed = 420
	var n := [0, 0, 0, 0]
	for i in 100000: n[HulivaDice.roll(rng) - 1] += 1
	for i in 4: ok(absf(n[i] / 100000.0 - [0.4, 0.3, 0.2, 0.1][i]) < 0.01)
```

- [ ] **Step 5: Ověř selhání.** Run: `"$G" --headless --path . -s testy/run.gd -- huliva_dice`. Expected: chyba, `HulivaDice` neexistuje.
- [ ] **Step 6: Implementuj `HulivaDice`** podle rozhraní.
- [ ] **Step 7: Ověř úspěch.** Stejný příkaz po `--import`. Expected: 2× PASS, kód 0.
- [ ] **Step 8: Commit** `feat: projekt, spouštěč testů a kostka Huliva`

### Task 2: Síť, sedadla a návrat po výpadku

**Files:**
- Create: `net/net.gd`, `net/discovery.gd`, `net/seats.gd`, `net/addresses.gd`
- Test: `testy/test_net.gd`, `testy/test_seats.gd`, `testy/test_addresses.gd`

**Interfaces:**
- Produces: `Net` (Node, na obou stranách na cestě `Main/Net`):
  - `host() -> Error`, `join(address: String, token: String) -> Error`, `close() -> void`
  - PC: `send_view(player: int, view: Dictionary) -> void`; signály `player_joined(player: int)`, `player_left(player: int)`, `action_received(player: int, action: Dictionary)`
  - Telefon: `send_action(action: Dictionary) -> void`; signály `view_received(view: Dictionary)`, `refused(reason: String)`, `disconnected()`
- Produces: `Seats.claim(token: String, peer: int) -> int` (0, 1, nebo -1 když je plno), `Seats.release(peer: int) -> int`, `Seats.peer_of(player: int) -> int`, `Seats.all_connected() -> bool`
- Produces: `Discovery.start_host(game_port: int)`, `Discovery.start_search()`, `stop()`, signál `found(address: String, name: String)`
- Produces: `Addresses.usable(all: PackedStringArray) -> Array[String]`

**Rozhodnutí:**
- Jediná dvě RPC jsou v `net.gd`: `@rpc("any_peer", "call_remote", "reliable") func c2s(msg: Dictionary)` a `@rpc("authority", "call_remote", "reliable") func s2c(msg: Dictionary)`. Obě role používají stejný skript.
- První zpráva telefonu je `{t="ahoj", token, proto=1}`. Jiné `proto` se odmítne důvodem `"verze"`, obsazená sedadla důvodem `"plno"`. Akce od nepřihlášeného spojení se zahodí.
- Token je 16 náhodných bajtů v hexu. Sedadlo patří tokenu i po odpojení. Nové spojení se stejným tokenem nahradí staré.
- Telefon posílá každou sekundu broadcast `HULIVA?1` na port 47811. PC odpoví přímo odesílateli JSON `{"app":"huliva","proto":1,"name":<název PC>,"port":47810}`.
- Po odpojení zkouší telefon stejnou adresu každou sekundu.
- ENet timeout nastav tak, aby PC poznalo ztracený telefon do 5 sekund.

- [ ] **Step 1: Napiš padající testy.**

```gdscript
# test_seats.gd
func test_seats():
	var s := Seats.new()
	eq(s.claim("a", 10), 0); eq(s.claim("b", 11), 1)
	eq(s.claim("c", 12), -1, "třetí zařízení")
	eq(s.release(10), 0); eq(s.all_connected(), false)
	eq(s.claim("c", 12), -1, "sedadlo zůstává vlastníkovi")
	eq(s.claim("a", 13), 0); eq(s.peer_of(0), 13)
	eq(s.claim("a", 14), 0); eq(s.release(13), -1, "staré spojení nic neuvolní")

# test_addresses.gd
func test_private_ipv4_only():
	eq(Addresses.usable(PackedStringArray(["127.0.0.1", "169.254.3.3", "fe80::1",
		"192.168.1.20", "10.8.0.2", "172.20.0.1", "8.8.8.8"])),
		["192.168.1.20", "10.8.0.2", "172.20.0.1"])
```

`test_net.gd` vytvoří v jednom procesu PC a tři telefony jako větve stromu, každou s vlastním `MultiplayerAPI` přes `set_multiplayer`. Ověří:
  - `test_roundtrip`: akce `{a="x"}` dorazí s číslem 0, pohled dorazí jen správnému telefonu.
  - `test_third_refused`: třetí telefon dostane `refused("plno")` a první dva stále komunikují.
  - `test_wrong_proto_refused`: `proto=0` vyvolá `refused("verze")`.
  - `test_rejoin_same_seat`: po `close()` přijde `player_left(0)`, po novém `join` se stejným tokenem `player_joined(0)`.
  - `test_discovery_loopback`: po `start_host(47810)` a `start_search()` přijde `found` do 3 sekund.
- [ ] **Step 2: Ověř selhání** pro filtry `seats`, `addresses`, `net`.
- [ ] **Step 3: Implementuj `Seats` a `Addresses`,** pak spusť jejich testy. Expected: PASS.
- [ ] **Step 4: Implementuj `Net` a `Discovery`,** pak spusť `net`. Expected: 5× PASS.
- [ ] **Step 5: Commit** `feat: připojení telefonů a návrat na sedadlo`

### Task 3: Herna, Ovladač a APK v telefonu

**Files:**
- Create: `herna/herna.tscn`, `herna/herna.gd`, `herna/screens/connect_screen.gd`, `ovladac/ovladac.tscn`, `ovladac/ovladac.gd`, `ovladac/screens/{connect,lobby,wait,pause}.gd`, `ovladac/fling_area.gd`, `export_presets.cfg`
- Modify: `main.gd`
- Test: `testy/test_role.gd`, `testy/test_fling.gd`

**Interfaces:**
- Consumes: `Net`, `Discovery`, `Addresses`
- Produces: `Main.role_for(mobile: bool, args: PackedStringArray) -> String` (`"herna"` nebo `"ovladac"`)
- Produces: každá obrazovka telefonu má `signal action(data: Dictionary)` a `func show_view(view: Dictionary) -> void`. `Ovladac.SCREENS: Dictionary` mapuje `view.screen` na skript. Stejná obrazovka se při dalším pohledu neobnovuje od nuly, jen dostane `show_view`.
- Produces: `FlingArea` se signálem `flung(strength: float)` a `static func is_fling(delta: Vector2, seconds: float) -> bool`

**Rozhodnutí:**
- Argument `--ovladac` spustí na PC telefonní roli v okně 405×720. `--profil=A` oddělí uložený token do `user://ovladac_A.cfg`. `--adresa=127.0.0.1` přeskočí hledání.
- Švih je pohyb nahoru aspoň 120 px do 0,5 s. Třesení je zrychlení nad 25 m/s², nejvýš jednou za sekundu. Vždy existuje i obyčejné tlačítko „Hoď“.
- Tlačítka na telefonu mají výšku aspoň 88 px při šířce 405.
- PC před hrou ukazuje všechny adresy z `Addresses.usable`, dvě sedadla a radu: „Windows se ptá na firewall? Povol soukromé sítě.“
- Android: balíček `cz.huliva.hra`, architektura arm64-v8a, plus x86_64 pro emulátor. Oprávnění `INTERNET`, `ACCESS_NETWORK_STATE`, `VIBRATE`.

- [ ] **Step 1: Napiš padající testy.**

```gdscript
func test_role():
	eq(Main.role_for(true, []), "ovladac")
	eq(Main.role_for(false, []), "herna")
	eq(Main.role_for(false, ["--ovladac"]), "ovladac")
func test_fling():
	ok(FlingArea.is_fling(Vector2(10, -200), 0.2))
	ok(not FlingArea.is_fling(Vector2(0, 200), 0.2), "dolů ne")
	ok(not FlingArea.is_fling(Vector2(0, -200), 0.9), "pomalu ne")
	ok(not FlingArea.is_fling(Vector2(-300, -130), 0.2), "do strany ne")
```

- [ ] **Step 2: Ověř selhání, implementuj, ověř úspěch** (`role`, `fling`). Švih musí mít svislou složku větší než vodorovnou.
- [ ] **Step 3: Vyzkoušej na PC.** Spusť Hernu a dvě okna `-- --ovladac --profil=A` a `B`. Expected: obě sedadla obsazená, po zavření a otevření okna A se A vrátí na stejné sedadlo.
- [ ] **Step 4: Připrav export.** Stáhni z téhož vydání `Godot_v4.8-stable_export_templates.tpz` (1288 MB, je to zip). Na disku C je málo místa, proto do `C:\Users\OpiKula\Godot\editor_data\export_templates\4.8.stable\` rozbal jen `version.txt`, `android_*.apk` a `windows_*_x86_64*.exe`. Stažený archiv potom smaž. V nastavení editoru zadej cestu k Java SDK (`JAVA_HOME`) a Android SDK (`%LOCALAPPDATA%\Android\Sdk`). Klíč se předá proměnnými `GODOT_ANDROID_KEYSTORE_DEBUG_PATH` (`~/.android/debug.keystore`), `..._USER=androiddebugkey`, `..._PASSWORD=android`.
- [ ] **Step 5: Sestav APK.** Run: `mkdir -p build && "$G" --headless --path . --export-debug Android build/huliva.apk`. Expected: soubor existuje a `apksigner verify build/huliva.apk` skončí kódem 0. Kdyby export chtěl jinou verzi build-tools, doinstaluj přesně verzi z chybové zprávy.
- [ ] **Step 6: Zkouška na skutečných telefonech** (dělá uživatel). `adb install -r build/huliva.apk`. Expected: oba telefony najdou PC, připojí se, po 30 s zamčení se vrátí na stejné místo. Když hledání selže, vyzkoušej ruční adresu a výsledek zapiš do `README.md`.
- [ ] **Step 7: Commit** `feat: Herna, Ovladač a Android APK`

### Task 4: Deska, peníze a uložení

**Files:**
- Create: `core/board.gd`, `core/player_state.gd`, `core/game_state.gd`, `core/economy.gd`, `core/save_file.gd`
- Test: `testy/test_board.gd`, `testy/test_economy.gd`, `testy/test_save.gd`

**Interfaces:**
- Produces: `Board.generate(length: int, rng) -> Board`, `fields: Array[String]` (index 0 je `"start"`, poslední `"vrchol"`), `stands: Array[int]`, `stands_between(from: int, to: int) -> Array[int]` (indexy stánků, kde `from < pozice <= to`)
- Produces: `PlayerState`: `name, pawn: String`; `pos, money := 10, clubs, puffs, earned, spent, wins, events: int`; `at_top: bool`
- Produces: `GameState`: `settings: Dictionary` (`length, interval, cap, handicap`), `players: Array[PlayerState]`, `board`, `round: int`, `current: int`, `starter: int`, `stand_sales: Array[int]`, `stand_bought: Array` (kdo kde koupil), `used_minigames: Array[String]`, `rng`; `static func create(settings: Dictionary, seed: int) -> GameState`; `to_dict() -> Dictionary`, `static func from_dict(d: Dictionary) -> GameState`
- Produces: `Economy.gain(p: PlayerState, amount: int)`, `Economy.lose(p, amount) -> int` (skutečně odebráno), `Economy.stand_price(s: GameState, stand: int) -> int`, `Economy.can_buy(s, player: int, stand: int) -> bool`, `Economy.buy(s, player, stand) -> bool`
- Produces: `SaveFile.write(s: GameState, path := "user://hra.sav") -> Error`, `SaveFile.read(path := "user://hra.sav") -> GameState` (null při jakékoli chybě), `SaveFile.clear(path)`

**Rozhodnutí:**
- Stánky leží na `roundi(i * délka / (počet + 1))`. Počet: 30 má 3, 45 má 4, 60 má 6.
- Políčka v této části: `vyplata` 58 %, `pokuta` 20 %, `klid` 15 %, `huliva` 7 %. Je to dočasné, protože ostatní druhy přijdou v etapě 4. Klid nedělá nic.
- `earned` roste jen přes `gain`, `spent` jen nákupem. Pokuta není útrata.
- Ukládá se přes `FileAccess.store_var` bez objektů, s klíčem `version = 1`, včetně `rng.seed` a `rng.state`.

- [ ] **Step 1: Napiš padající testy.**

```gdscript
# test_board.gd
func test_stands():
	eq(_board(30).stands, [8, 15, 23]); eq(_board(45).stands, [9, 18, 27, 36])
	eq(_board(60).stands, [9, 17, 26, 34, 43, 51])
func test_ends_and_passing():
	var b := _board(45)
	eq(b.fields.size(), 46); eq(b.fields[0], "start"); eq(b.fields[45], "vrchol")
	eq(b.stands_between(8, 9), [0]); eq(b.stands_between(9, 14), []); eq(b.stands_between(17, 18), [1])

# test_economy.gd
func test_stand_prices():
	var s := _state(); s.players[0].money = 50; s.players[1].money = 15
	eq(Economy.stand_price(s, 0), 20); ok(Economy.buy(s, 0, 0))
	eq(s.players[0].money, 30); eq(s.players[0].clubs, 1); eq(s.players[0].spent, 20)
	ok(not Economy.can_buy(s, 0, 0), "jen jedna na hráče a stánek")
	eq(Economy.stand_price(s, 0), 15); ok(Economy.buy(s, 1, 0)); eq(s.players[1].money, 0)
func test_no_negative_money():
	var p := PlayerState.new(); p.money = 2
	eq(Economy.lose(p, 3), 2); eq(p.money, 0)
```

`test_save.gd`: `test_roundtrip` porovná `to_dict()` před a po a ověří, že další 3 hodnoty z `rng` jsou stejné. `test_broken_save` ověří, že `read` vrátí `null` pro chybějící soubor, 20 náhodných bajtů, prázdný slovník a `version = 0`.
- [ ] **Step 2: Ověř selhání** (`board`, `economy`, `save`).
- [ ] **Step 3: Implementuj třídy** podle rozhraní.
- [ ] **Step 4: Ověř úspěch.** Expected: všechny PASS.
- [ ] **Step 5: Commit** `feat: deska, prachy, Palice a uložení`

### Task 5: Průběh tahu, Huliva a pauza

**Files:**
- Create: `core/game_flow.gd`, `data/suche_tresty.json`, `data/postavy.json`
- Test: `testy/test_flow.gd`

**Interfaces:**
- Consumes: třídy z Tasku 4, `HulivaDice`
- Produces: `GameFlow.new(state: GameState, minigame_factory := Callable())`
  - `act(player: int, action: Dictionary) -> Array[Dictionary]` vrací události, prázdné pole znamená zahozený vstup
  - `tick(delta: float) -> Array[Dictionary]`, `view_for(who: int) -> Dictionary`
  - `phase: String`, `step: int`, `paused: bool`
  - `set_connected(player: int, connected: bool) -> void`

**Rozhodnutí:**
- Fáze: `figurky, poradi, hod, stanek, huliva, pravidla, minihra, finale, statistiky`.
- `step` se zvýší při každé změně fáze nebo aktivního hráče. Každý pohled obsahuje `screen` a `step`. Akce s jiným `step` se zahodí. Tím je vyřešené dvojité klepnutí i vstup ze staré obrazovky. Akce `{a="pauza"}` se na `step` neváže.
- Akce: `figurka {id}`, `hod {}`, `koupit {ano: bool}`, `huliva_hod {}`, `huliva_konec {stopka: bool}`, `pripraven {}`, `vstup {data}`, `dalsi {}`, `pauza {}`.
- Události: `{e="poradi"|"hod"|"posun"|"stanek"|"nakup"|"pole"|"mytne"|"vrchol"|"huliva"|"suchy_trest"|"kolo"|..., player, ...}`. `hod` nese `value`, `posun` nese `from` a `to`, `huliva` nese `value` a `take`.
- O pořadí hodí oba, vyšší začíná, při shodě se opakuje. Stejnou figurku nelze vybrat dvakrát.
- Pohyb se u stánku přeruší, jen když si ho hráč může koupit. Zbytek pohybu pokračuje po odpovědi.
- Mýtné jsou nejvýš 3 prachy a převádí se skutečně odebraná částka. Na startu a na vrcholu se neplatí.
- První na vrcholu: `clubs += 1`. Hráč na vrcholu už nehází. Po dohraném kole začne finále bez rvačky.
- Huliva: fronta `pending: Array[int]` hráčů. Hodnota se losuje při `huliva_hod`. `take = mini(value, cap - puffs)`, potom `puffs += value`. Když `puffs >= cap` už před hodem, místo hodu přijde `suchy_trest` s náhodným textem.
- `huliva_konec` se `stopka = true` i `false` změní stav stejně a vydá stejné události. Stopka nejde do statistik.
- Pauza nebo odpojený hráč zastaví `tick` i všechny akce kromě `pauza`. Pohled má tehdy `screen="pauza"` a pole `waiting_for`. Po návratu platí předchozí obrazovka se stejným `step`.
- `suche_tresty.json` má aspoň 12 textů proveditelných vsedě v místnosti. Nesmí obsahovat alkohol, další kouření ani nic nebezpečného. `postavy.json` má 6 postav ze specifikace: `id, name, line, color`. `PlayerState.name` je jméno zvolené postavy.

- [ ] **Step 1: Napiš padající testy.** Pomocná `_flow(settings)` vytvoří stav s pevnou deskou samých `klid` a nastaveným `rng`. Test smí předepsat další hody kostkou i Hulivou přes `flow.debug_rolls: Array[int]`.

```gdscript
func test_double_tap_rolls_once():
	var f := _ready_to_roll([3]); var step := f.step
	ok(f.act(0, {a="hod", step=step}).size() > 0)
	eq(f.act(0, {a="hod", step=step}), []); eq(f.state.players[0].pos, 3)
func test_wrong_player_ignored():
	var f := _ready_to_roll([3]); eq(f.act(1, {a="hod", step=f.step}), [])
func test_stand_interrupts_and_resumes():
	var f := _ready_to_roll([6]); f.state.players[0].pos = 5; f.state.players[0].money = 20
	f.act(0, {a="hod", step=f.step}); eq(f.phase, "stanek")
	f.act(0, {a="koupit", ano=true, step=f.step})
	eq(f.state.players[0].pos, 11); eq(f.state.players[0].clubs, 1)
func test_cap():
	var f := _in_huliva(0, 9, 3)      # 9 potahů, padne 3, strop 10
	var ev := f.act(0, {a="huliva_hod", step=f.step})
	eq(ev[0].value, 3); eq(ev[0].take, 1); eq(f.state.players[0].puffs, 12)
	var g := _in_huliva(0, 10, 3); eq(g.act(0, {a="huliva_hod", step=g.step})[0].e, "suchy_trest")
func test_stopka_equals_done():
	var a := _rolled_huliva(); var b := _rolled_huliva()
	eq(a.act(0, {a="huliva_konec", stopka=true, step=a.step}),
		b.act(0, {a="huliva_konec", stopka=false, step=b.step}))
	eq(a.state.to_dict(), b.state.to_dict())
func test_disconnect_pauses_and_restores():
	var f := _ready_to_roll([3]); var before := f.view_for(0)
	f.set_connected(1, false); eq(f.view_for(0).screen, "pauza")
	eq(f.act(0, {a="hod", step=before.step}), [])
	f.set_connected(1, true); eq(f.view_for(0), before)
```

Dále pojmenované testy: `test_order_tie_rerolls`, `test_same_pawn_refused`, `test_toll_moves_actual_amount` (soupeř má 2, převedou se 2), `test_cannot_afford_stand_passes`, `test_round_finishes_after_top` (začínající dojde na vrchol, druhý má ještě tah, pak `finale`), `test_top_gives_one_club_only_to_first`.
- [ ] **Step 2: Ověř selhání** (`flow`).
- [ ] **Step 3: Implementuj `GameFlow`** a datové soubory.
- [ ] **Step 4: Ověř úspěch.** Expected: 12× PASS.
- [ ] **Step 5: Commit** `feat: tahy, Huliva, Stopka a pauza`

### Task 6: Rvačka a rozhraní miniher

**Files:**
- Create: `core/minigame.gd`, `core/stake.gd`, `core/minigame_deck.gd`, `core/handicap.gd`, `testy/fake_minigame.gd` (`FakeMinigame`, vyhraje první hráč, který pošle `{win=true}`)
- Modify: `core/game_flow.gd`
- Test: `testy/test_stake.gd`, `testy/test_rvacka.gd`

**Interfaces:**
- Produces: základní třída `Minigame`:

```gdscript
class_name Minigame extends RefCounted
const PC := -1
func setup(ctx: Dictionary) -> void            # {rng, data: Dictionary, handicap: Array[float]}
func handle_input(player: int, data: Dictionary) -> void
func tick(delta: float) -> void
func view_for(who: int) -> Dictionary
func result() -> Dictionary                    # {} dokud běží; {winner: 0|1|-1} nebo {success: bool}
static func info() -> Dictionary               # {id, title, kind: "duel"|"coop", rules: String}
```

- Produces: `Stake.draw(rng, interval: int) -> String` (`"huliva" | "prachy" | "vsechno"`), `Stake.settle(s: GameState, stake: String, kind: String, result: Dictionary) -> Array[int]` (kdo hází Hulivou)
- Produces: `MinigameDeck.next(s: GameState, ids: Array[String]) -> String`
- Produces: `Handicap.factors(s: GameState) -> Array[float]`

**Rozhodnutí:**
- Podíly huliva/prachy/vsechno: interval 1 má 25/60/15, interval 2 a 3 má 50/30/20.
- Balíček neopakuje hru, dokud neproběhly všechny. Po vyčerpání nesmí být první hra stejná jako poslední odehraná.
- Handicap má hráč s víc potahy: `minf(rozdíl * 0.02, 0.10)`, soupeř `0.0`. Při vypnutém nastavení jsou oba `0.0`.
- Pohled minihry se vkládá do `view.game` a má `screen="minihra"`, `id`. Hra začne, až oba potvrdí pravidla.
- Úspěšná kooperace přidá `wins` oběma.

- [ ] **Step 1: Napiš padající testy.**

```gdscript
func test_settle_table():
	# sázka, druh, výsledek, zisk 0, zisk 1, kdo hází
	for c in [["prachy","duel",{winner=0},10,2,[]], ["vsechno","duel",{winner=0},10,2,[1]],
			["huliva","duel",{winner=1},2,4,[0]], ["vsechno","duel",{winner=-1},5,5,[]],
			["huliva","coop",{success=true},4,4,[]], ["prachy","coop",{success=true},8,8,[]],
			["prachy","coop",{success=false},0,0,[]], ["huliva","coop",{success=false},0,0,[0,1]]]:
		var s := _state()
		eq(Stake.settle(s, c[0], c[1], c[2]), c[5], str(c))
		eq(s.players[0].money - 10, c[3], str(c)); eq(s.players[1].money - 10, c[4], str(c))
```

V `test_rvacka.gd` s falešnou minihrou: `test_starts_after_interval` (interval 2 spustí `pravidla` po 2. kole, ne po 1.), `test_both_must_confirm`, `test_input_forwarded_and_result_settled`, `test_pause_stops_game_tick`, `test_reconnect_mid_minigame` (odpojení a návrat, pohled hráče i stav minihry jsou stejné jako předtím), `test_deck_no_repeat` (5 her, 10 losů, žádná dvojice sousedů stejná), `test_handicap` (rozdíl 3 dá 0.06, rozdíl 9 dá 0.10).
- [ ] **Step 2: Ověř selhání, implementuj, ověř úspěch** (`stake`, `rvacka`, znovu `flow`).
- [ ] **Step 3: Commit** `feat: rvačka, sázky a rozhraní miniher`

### Task 7: Finále a simulace celých her

**Files:**
- Create: `core/finale.gd`
- Modify: `core/game_flow.gd`
- Test: `testy/test_finale.gd`, `testy/test_simulation.gd`

**Interfaces:**
- Produces: `Finale.compute(s: GameState) -> Dictionary`: `{before: Array, bonuses: [{id, title, winners: Array[int]}], after: Array, winner: int}`. Zapíše bonusové Palice do stavu. `winner = -1` znamená rozstřel.

**Rozhodnutí:**
- Bonusy: `zhulenec` (`puffs`) vždy první, pak dva různé z `prachova` (`earned`), `rvackova` (`wins`), `rozhazovacna` (`spent`). `pruserova` přijde s Průsery v etapě 4.
- Shoda dá Palici oběma. Když mají oba nulu, nedostane ji nikdo.
- Rozhodují Palice, pak `money`, pak **Poslední šluk**: minihra `serif` s `ctx.data.rounds = 1`, opakovaná do rozhodnutí. Do Tasku 9 ji v testech zastupuje falešná minihra.
- Potom poražený hází finální Hulivou, následují `statistiky` a tlačítka Odveta (stejná nastavení a figurky, nový stav) a Konec. Uložená hra se smaže.

- [ ] **Step 1: Napiš padající testy.** `test_clubs_beat_money`, `test_money_breaks_tie`, `test_full_tie_needs_showdown` (`winner == -1`), `test_bonus_tie_gives_both`, `test_zero_gives_nobody`, `test_three_distinct_bonuses_with_zhulenec_first`, `test_loser_rolls_final_huliva`. Každý nastaví hodnoty obou `PlayerState` přímo a ověří `winner`, `winners` a `clubs`.
- [ ] **Step 2: Ověř selhání, implementuj, ověř úspěch** (`finale`).
- [ ] **Step 3: Napiš simulaci.** 300 her pro každou kombinaci délky 30/45/60 a intervalu 1/2/3, náhodné platné akce, falešná minihra s náhodným výsledkem. Každá hra musí skončit do 100 kol, `money >= 0`, `take` nikdy nepřekročí strop. Vypíše průměr kol, rvaček a potahů. Celé do 60 sekund.
- [ ] **Step 4: Spusť `simulation`.** Expected: PASS. Pro 45/2 zkontroluj 11 až 14 kol a zapiš naměřené potahy do zprávy k úkolu.
- [ ] **Step 5: Commit** `feat: finále s bonusovými Palicemi a simulace`

### Task 8: 3D kopec, kostky a obrazovky

**Files:**
- Create: `herna/hill_geometry.gd`, `herna/hill.gd`, `herna/tetra_die.gd`, `herna/cube_die.gd`, `herna/pawn.gd`, `herna/hud.gd`, `herna/event_player.gd`, `herna/screens/{settings,pawns,rules,finale,stats}.gd`, `ovladac/screens/{pawn,roll,stand,huliva,rules,finale,stats}.gd`, `data/moderator.json`
- Modify: `herna/herna.gd`, `ovladac/ovladac.gd`
- Test: `testy/test_hill_geometry.gd`, `testy/test_tetra_die.gd`, `testy/test_event_player.gd`

**Interfaces:**
- Consumes: `GameFlow`, `Net`, `SaveFile`
- Produces: `HillGeometry.points(length: int) -> PackedVector3Array` (velikost `length + 1`)
- Produces: `TetraDie.VERTICES: Array[Vector3]`, `TetraDie.basis_for(value: int) -> Basis`, `roll_to(value: int) -> void` se signálem `landed`
- Produces: `EventPlayer.play(events: Array[Dictionary]) -> void` se signálem `finished`, `busy: bool`

**Rozhodnutí:**
- Spirála má 3 otáčky, poloměr klesá z 10 na 1,5 a výška roste z 0 na 8. Body mají stejný rozestup podél křivky (hustě navzorkuj a rozděl podle délky).
- Během animací `Herna` nepřijímá akce kromě pauzy a telefony ukazují „Koukej na PC“. Po `finished` rozešle pohledy. Jedna událost trvá nejvýš 4 sekundy.
- `Herna` ukládá hru vždy na začátku fáze `hod`. Při startu nabídne „Pokračovat“, jen když `SaveFile.read` něco vrátí.
- Čísla jsou u vrcholů čtyřstěnu na všech stěnách. Animace skončí přesně v `basis_for(value)`, fyzika se nepoužívá.
- Figurky a kopec se skládají z jednoduchých těles, bez stahovaných modelů.
- Obrazovka Hulivy na telefonu: po hodu velké číslo `take`, tlačítka „Hotovo“ a „Stopka“ stejně velká.
- `moderator.json`: klíče podle událostí, každý aspoň 5 hlášek, jedna se neopakuje dvakrát po sobě. Hlášky ze specifikace použij doslova. Hlášky jen v bublině, hlas přijde v etapě 6. Pro Stopku klíč neexistuje.

- [ ] **Step 1: Napiš padající testy.**

```gdscript
func test_points():
	for n in [30, 45, 60]:
		var p := HillGeometry.points(n); eq(p.size(), n + 1)
		var d := []
		for i in n: d.append(p[i].distance_to(p[i + 1])); ok(p[i + 1].y > p[i].y)
		ok(d.max() / d.min() < 1.25, "rovnoměrný rozestup")
func test_top_vertex():
	for v in [1, 2, 3, 4]:
		ok((TetraDie.basis_for(v) * TetraDie.VERTICES[v - 1]).normalized().dot(Vector3.UP) > 0.999)
```

`test_event_player.gd`: události se přehrají v pořadí, `busy` je během přehrávání `true`, neznámá událost se přeskočí a `finished` přesto přijde.
- [ ] **Step 2: Ověř selhání, implementuj geometrii, kostku a `EventPlayer`, ověř úspěch.**
- [ ] **Step 3: Implementuj scénu, HUD a obrazovky** podle nákresu v kapitole 9 specifikace. HUD ukazuje jména, Palice, prachy, kolo a počet kol do rvačky.
- [ ] **Step 4: Vyzkoušej celou partii** s Hernou a dvěma okny, mapa 30, zatím s `FakeMinigame`. Pořiď snímky kopce, Hulivy a finále. Expected: text je čitelný ze 3 metrů, figurky se nepřekrývají na stejném políčku, obě okna dojdou do statistik.
- [ ] **Step 5: Commit** `feat: 3D kopec, kostky a obrazovky hry`

### Task 9: Minihry Šerif a Přetahovaná

**Files:**
- Create: `minihry/serif/{logic,phone,pc}.gd`, `minihry/pretahovana/{logic,phone,pc}.gd`, `minihry/registry.gd`
- Test: `testy/test_serif.gd`, `testy/test_pretahovana.gd`

**Interfaces:**
- Consumes: `Minigame`, `info()`, handicap
- Produces: `MinigameRegistry.ids() -> Array[String]`, `create(id: String) -> Minigame`, `phone_screen(id) -> Control`, `pc_screen(id) -> Control`. Obě obrazovky mají `show_view(view)`, telefonní navíc `signal input(data)`.

**Rozhodnutí, Šerif:**
- Hraje se na `ctx.data.rounds` vyhraných přestřelek, výchozí 3. V kole přijde 0 až 3 falešných povelů a pak `TEĎ`, rozestupy 1 až 3 s.
- Falešné: `TEĎKA NE`, `TEĎ?`, `TED BUNDY`, `LEĎ`. Pravý povel je zeleně, falešný náhodně zeleně nebo červeně.
- Telefon posílá `{cue: int, ms: int}`, čas měří sám od vykreslení povelu. Klepnutí na falešný povel, mimo povel nebo pod 100 ms je přešlap a kolo vyhrává soupeř. Přešlap obou opakuje kolo.
- Čas se násobí `1 - handicap`. PC čeká na druhého nejvýš 1,5 s po prvním výstřelu. Bez výstřelu do 3 s se kolo opakuje. Po 12 kolech rozhodne stav, při shodě remíza.

**Rozhodnutí, Přetahovaná:**
- Lano má pozici -100 až 100. Platí jen střídání `L` a `P`, každé posune o `2 * (1 + handicap)`. Konec na kraji nebo po 20 s, potom rozhoduje znaménko, nula je remíza.

- [ ] **Step 1: Napiš padající testy.** Šerif: `test_faster_wins`, `test_false_cue_loses`, `test_too_fast_is_foul`, `test_both_foul_repeats`, `test_handicap_flips_close_call` (210 ms s 0.10 porazí 200 ms), `test_single_round_mode`, `test_stale_cue_ignored`. Přetahovaná: `test_alternation_required` (`L, L, L` posune jednou), `test_edge_wins`, `test_timeout_sign`, `test_zero_is_draw`.
- [ ] **Step 2: Ověř selhání, implementuj logiku, ověř úspěch.**
- [ ] **Step 3: Implementuj obrazovky telefonu a PC,** zapoj registr do `Herna` a finálového rozstřelu. Při výhře kola telefon krátce zavibruje.
- [ ] **Step 4: Odehraj obě hry** ve dvou oknech. Expected: výsledek na PC odpovídá testovaným pravidlům.
- [ ] **Step 5: Commit** `feat: minihry Šerif a Přetahovaná`

### Task 10: Minihry Minové pole a Telepatie

**Files:**
- Create: `minihry/minove_pole/{logic,phone,pc}.gd`, `minihry/telepatie/{logic,phone,pc}.gd`, `data/telepatie.json`
- Modify: `minihry/registry.gd`
- Test: `testy/test_minove_pole.gd`, `testy/test_telepatie.gd`

**Rozhodnutí, Minové pole:**
- Pole 4×4. Každý položí 3 miny do 30 s, chybějící doplní náhoda. Pak oba současně odkrývají soupeřovo pole nejvýš 45 s.
- Bezpečné políčko +1 bod. Mina dá 0 bodů a konec. `{stop=true}` body zamkne, vypršení času také. Všech 13 bezpečných políček skončí automaticky.
- PC vidí odkrytá políčka a body. Neodkryté miny ukáže až po konci obou.

**Rozhodnutí, Telepatie:**
- 5 otázek po 4 odpovědích, 12 s na otázku. Chybějící odpověď není shoda. Úspěch při 3 shodách, hra skončí hned, jak je rozhodnuto. Odhalení trvá 3 s.
- Volbu parťáka do odhalení neukáže nikdo. PC ukazuje jen, kdo už odpověděl.
- `telepatie.json` má aspoň 40 otázek `{q, a: [4]}`, například „Co zachráníš z hořícího bytu jako první?“

- [ ] **Step 1: Napiš padající testy.** Minové pole: `test_mine_zeroes_score`, `test_stop_locks_score`, `test_missing_mines_filled`, `test_all_safe_finishes`, `test_repeat_cell_ignored`. Telepatie: `test_three_matches_succeed`, `test_three_misses_fail_early`, `test_no_answer_is_miss`, `test_answer_locked`.

```gdscript
func test_no_secret_leak():            # Minové pole, po položení min
	ok(not JSON.stringify(g.view_for(0)).contains("mines_1"))
	ok(g.view_for(1).has("mines_1")); ok(not g.view_for(Minigame.PC).has("mines_0"))
func test_choice_hidden():             # Telepatie
	g.handle_input(0, {choice=2})
	ok(not g.view_for(1).has("choices")); ok(not g.view_for(Minigame.PC).has("choices"))
	eq(g.view_for(Minigame.PC).answered, [true, false])
```

- [ ] **Step 2: Ověř selhání, implementuj logiku a data, ověř úspěch.**
- [ ] **Step 3: Implementuj obrazovky, odehraj obě hry** ve dvou oknech.
- [ ] **Step 4: Commit** `feat: minihry Minové pole a Telepatie`

### Task 11: Minihra Malíř a věštec

**Files:**
- Create: `core/word_match.gd`, `minihry/malir/{logic,phone,pc}.gd`, `data/slova.json`
- Modify: `minihry/registry.gd`
- Test: `testy/test_word_match.gd`, `testy/test_malir.gd`

**Interfaces:**
- Produces: `WordMatch.matches(guess: String, word: String) -> bool`, `WordMatch.normalize(s: String) -> String`

**Rozhodnutí:**
- Malíře vybere náhoda, příště se role prohodí (`ctx.data.last_painter`). Malíř si vybere jedno ze 3 slov do 10 s, jinak platí první. Potom běží 75 s.
- Komplikace: žádná 50 %, `jeden_tah` 20 %, `otocene` 15 % (PC kreslí vzhůru nohama), `mizejici` 15 % (čára zmizí po 4 s).
- Body kresby se posílají po dávkách každých 50 ms v souřadnicích 0 až 1. Kresba je jen v pohledu PC. Vrátí-li se malíř po výpadku, má prázdné plátno s textem „Kresba je na PC“ a může pokračovat.
- Tipů je neomezeně, PC ukazuje posledních 5. Malíř má tlačítko Smazat, kromě `jeden_tah`.
- `slova.json` má aspoň 120 slov nebo krátkých spojení, asi třetinu absurdních, například „babička na elektrokoloběžce“.

- [ ] **Step 1: Napiš padající testy.**

```gdscript
func test_matches():
	for c in [["Žirafa","žirafa",true], ["zirafa","žirafa",true], ["zirava","žirafa",true],
			["zizava","žirafa",false], ["pas","pes",false], ["  kočičí  hrad ","kočičí hrad",true], ["","pes",false]]:
		eq(WordMatch.matches(c[0], c[1]), c[2], str(c))
```

Malíř: `test_only_painter_sees_word`, `test_guess_wins`, `test_timeout_fails`, `test_painter_cannot_guess`, `test_one_stroke_ignores_second`, `test_points_clamped` (souřadnice mimo 0 až 1 se oříznou).
- [ ] **Step 2: Ověř selhání, implementuj, ověř úspěch.** Překlep je Levenshteinova vzdálenost nejvýš 1 u slov od 5 znaků po normalizaci.
- [ ] **Step 3: Implementuj obrazovky.** Klávesnice na telefonu nesmí překrýt pole pro tip.
- [ ] **Step 4: Odehraj hru se všemi komplikacemi** ve dvou oknech.
- [ ] **Step 5: Commit** `feat: minihra Malíř a věštec`

### Task 12: Zátěžový test, sestavení a první večer

**Files:**
- Create: `testy/test_fuzz.gd`, `README.md`
- Modify: `export_presets.cfg` (cíl Windows Desktop)

- [ ] **Step 1: Napiš `test_fuzz.gd`.** Pro každou minihru 200 běhů: náhodné platné i nesmyslné vstupy (chybějící klíče, špatné typy, záporná a obří čísla), náhodný `tick` a náhodná pauza. Každý běh musí skončit do 300 herních sekund bez chyby skriptu. Celé do 60 sekund.
- [ ] **Step 2: Oprav, co fuzz najde.** Ke každé chybě přidej test do souboru dané minihry.
- [ ] **Step 3: Spusť `bash testy/vse.sh`.** Expected: vše PASS, kód 0.
- [ ] **Step 4: Sestav obojí.** `--export-release "Windows Desktop" build/Huliva.exe` a `--export-debug Android build/huliva.apk`. Expected: exe se spustí bez Godotu a APK se nainstaluje.
- [ ] **Step 5: Napiš `README.md`:** instalace APK, spuštění, firewall, ruční adresa, hotspot, spuštění testů.
- [ ] **Step 6: Zkouška na dvou telefonech** (dělá uživatel). Celá střední partie, během ní jednou zamknout telefon a jednou zavřít a znovu otevřít Hernu. Poznámky k délce, vtipnosti a nejasnostem jsou vstup pro plán etapy 4.
- [ ] **Step 7: Commit** `feat: první hratelný večer`
