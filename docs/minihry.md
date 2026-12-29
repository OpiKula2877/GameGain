# Jak se dělá minihra

Vzory, ze kterých se dá opisovat:

| Hra | Co ukazuje |
| --- | --- |
| `minihry/garaze` | tajná volba (`SecretChoice`, `PictureGrid`), obrázky na telefonu, na výšku |
| `minihry/sumo` | joystick a tlačítko (`PadGame`), kola (`Rounds`), srážky (`Arena`), na šířku |
| `minihry/deka` | kooperace s průběžným posuvníkem, vlastní časový plán, dynamická síť (deka) |

## Soubory

| Soubor | Obsah |
| --- | --- |
| `minihry/<id>/logic.gd` | pravidla, `extends Minigame`, žádné uzly |
| `minihry/<id>/phone.gd` | telefon, `extends PhoneGame` nebo `PadGame` |
| `minihry/<id>/pc.gd` | scéna, `extends SceneScreen` |
| `minihry/<id>/*.gd` | pomocné třídy, když soubor přeroste asi 300 řádků |
| `minihry/<id>/bot.gd` | robot pro hru jednoho, `extends MinigameBot` |
| `testy/hry/<id>.gd` | vzorek pro snímky, náhodné zkoušky a roboty |
| `testy/test_<id>.gd` | testy |
| `grafika/modely/<id>_neco.sculta`, `assets/modely/<id>_neco.glb` | modely hry |
| `ui/obrazky/vec_neco.webp` | obrázky na telefon |

Hru nikam nezapisuješ, `MinigameRegistry` najde složku s `logic.gd` sám. Po přidání souborů spusť import (viz Příkazy) a do commitu dej i `.uid` a `.import`.

## Logika

```gdscript
extends Minigame

func info() -> Dictionary:
	return {id = "sumo", title = "Sumo na gauči", kind = "duel", controls = ["joystick", "tlacitko"], landscape = true,
			rules = "Vystrkej soupeře z gauče. Dvakrát dole znamená dole."}
```

| Klíč | Hodnota |
| --- | --- |
| `id` | stejné jako složka |
| `kind` | `"duel"`, `"coop"` nebo `"solo"` |
| `controls` | `joystick`, `tlacitko`, `podrzeni`, `svih`, `tah`, `naklon`, `vyber`, `kolecko`, `posuvnik`, `klepani` |
| `rules` | nejvýš dvě tři krátké věty, čtou se jednou |
| `landscape` | nepovinné, `true` otočí telefon na celou hru na šířku |
| `talk` | nepovinné, `true` znamená, že si hráči musejí něco říct. Taková hra s botem není |
| `maps` | nepovinné pole z `"sidliste"`, `"kopec"`, `"valhala"`. Hra se losuje jen tam, bez klíče všude |

**Na šířku** je každá hra s joystickem, hlídá to test. Hry na jeden palec a mřížky obrázků zůstávají na výšku. Ostatní smí na šířku, když je to zjevně lepší.

**Aktivity pro jednoho** (`kind = "solo"`) se spouštějí z políčka na mapě. Hraje `active_player`, který přijde v `ctx.player`, vstupy druhého se zahazují a jeho telefon ukazuje „Koukej na PC“. Výsledek je `{points = 0 až 3}`. Hra trvá 8 až 15 s, má strop 20 s a bez dotyku dá 0 bodů.

**Robot** (`bot.gd`) hraje, když je člověk sám. Každá hra bez `talk` ho musí mít, hlídá to test.

- `act(phone, pc)` dostane pohled svého telefonu a pohled PC a vrátí seznam vstupů. Do logiky nesahá, vidí jen to, co člověk.
- Volá se jednou za `pace()` sekund (výchozí 0,1). Obtížnost je `_skill` 0 až 1, hodí se `_between(začátečník, mistr)`, `_chance(p)` a `_thought(kolo, od, do)` na rozmýšlení. Náhoda jen z `_rng`.
- V kooperaci má být čitelný: `tip()` je věta pro telefon, podle čeho se s ním sehrát. Na tajný výběr obrázků je `BotTaste`.
- Dva slušní boti musí kooperaci většinou zvládnout a těžký bot (0,9) porážet lehkého (0,3). Měří to `testy/test_boti.gd`, jeden zápas odehraje `BotMatch.play(id, [0.9, 0.3], seed)`.

Pravidla, která platí vždycky:

- Náhoda jen z `rng`, tedy i `shuffled(list, rng)` místo `Array.shuffle()`. Čas jen z `tick(delta)`.
- Vstupy jsou z cizího zařízení. Čísla čti přes `number(data, "x", 0.0)`, směr přes `direction(data)`, u ostatních ověř typ (`v is bool and v`). Klíč, který nepřišel, nic nemění.
- Hra má strop a skončí i bez dotyku, obvykle za 20 až 60 s.
- `result()` je prázdné, dokud se hraje. Potom `{winner = 0 | 1 | -1}`, `{success = bool}` nebo `{points = n}`. Vrať ho až po pár sekundách ukázky výsledku, scéna hned potom zmizí.
- `delta` může být při zadrhnutí velká. Fyziku krokuj (`Arena` to dělá sama), časování děl na kousky jako `sumo/logic.gd`.
- Handicap jen ve hrách na rychlost a sílu. `handicap[p]` je 0 až 0,1 a **kladný má ten, komu se pomáhá**, tedy násobíš jeho sílu `1.0 + handicap[p]`.

### Pohledy a tajemství

`view_for(PC)` vidí oba hráči na televizi, `view_for(0)` a `view_for(1)` jen jejich telefon. Co nesmí druhý vědět, nesmí být v žádném z cizích pohledů: ani volba, ani počítadlo, které ji prozradí. PC ví nejvýš to, že hráč už vybral.

Do telefonů chodí pohled asi 15× za sekundu a po každém jednorázovém vstupu. Scéna ho dostává každý snímek. Drž ho malý, do telefonu patří jen to, co telefon ukáže.

Pohled popisuje **stav, ne událost**. Telefon i scéna se po výpadku postaví uprostřed hry, takže musí z jediného pohledu poznat všechno. Události předávej počítadlem (`hits`, `rams`) a poznej je přes `news()`.

### Vstupy

- `send({ram = true})` je jednorázový vstup, PC hned odpoví pohledem.
- `send_live({x = 0.4})` je průběžný vstup, přidá `live = true`. Pohled na něj nečeká a chodí v pravidelném tempu.
- Prvky samy posílají nejvýš 20× za sekundu, puštění odejde vždy a hned.

Joystick a tlačítko po postavení obrazovky ohlásí klid (`Vector2.ZERO`, `released(0.0)`). Díky tomu po pauze nic nezůstane zmáčknuté, stačí v logice brát nulu vážně. Posuvník a kolečko klid nemají, takže jejich polohu pošli v pohledu a nastav ji **jen z prvního** (vzor `deka/phone.gd`). Později má pravdu prst.

## Pomůcky pro logiku

### SecretChoice: oba tajně vybírají totéž

```gdscript
_choice = SecretChoice.new(rng, 4, 2, 9.0, 4.6)   # kola, potřebné body, vteřiny na volbu, vteřiny odhalení
_choice.offer(ids)                                  # Array[String], nabídka na kolo

func handle_input(player: int, data: Dictionary) -> void:
	_choice.handle(player, data)                    # {pick = [id]}, přesně co posílá PictureGrid

func tick(delta: float) -> void:
	if _choice.tick(delta) == "kolo":               # "odhaleni", "kolo", "konec" nebo ""
		_choice.offer(next_ids)

func view_for(who: int) -> Dictionary:
	return _choice.view(who)
```

- Pohled má `phase` (`volba`, `odhaleni`, `konec`), `index`, `rounds`, `points`, `need`, `left`, `total`, `answered`. Telefon navíc `order` a `mine`, po odhalení mají všichni `choices` a `gain`.
- Pojistka proti dohodě: každý telefon má jiné pořadí a na žádném místě nemají oba totéž.
- Víc věcí najednou: `count = 3` a `best = 3`, body za kolo počítá `score = func(a, b): return …`.
- Skončí dřív, když je rozhodnuto.
- **Spočítej, kolik dají náhodné volby.** U Garáží by 2 shody z 5 při ubývající nabídce vyšly náhodným hráčům skoro v 75 %, 2 ze 4 jen asi v 21 %.

### Rounds: kola a čas

```gdscript
var _rounds := Rounds.new(2, 3, 15.0, 2.6)          # na kolik se hraje, nejvíc kol, vteřiny kola, ukázka, příprava 3 s

func tick(delta: float) -> void:
	if _rounds.tick(delta) == "kolo":               # "start", "cas", "kolo", "konec" nebo ""
		_place()
	if not _rounds.playing():
		return
	…
	_rounds.win(0)                                  # kolo vyhrál hráč 0, -1 nikdo
```

- Fáze: `pripravit`, `hra`, `ukaz`, `konec`.
- Hra na čas a body: `Rounds.new(0, 1, 30.0)`, body `add(p)`, předčasný konec `finish()`. Výsledek je podle bodů.
- Při `"cas"` ještě jde zavolat `win()`, když má strop kola vítěze.
- `view()` obsahuje `phase, round, rounds, need, scores, last, left, total, ready_in`. Přidej svoje: `return _rounds.view().merged({…})`.
- V sólové aktivitě poslouží k odpočtu a času, body přidávej aktivnímu hráči, ale `result()` si napiš vlastní: `{points = …}`.

### Arena: kruhy, které do sebe strkají

```gdscript
_arena = Arena.rect(Vector2(7.0, 3.4))              # nebo Arena.circle(4.0), druhý parametr true = zdi dokola
_arena.solid = ["nahore"]                           # jen některé zdi obdélníku
var b := _arena.add(Vector2(-1.7, 0), 0.55)         # místo, poloměr, hmotnost
b.drag = 4.8
b.push = way * 21.0                                 # nejvyšší rychlost je push / drag
for hit: Dictionary in _arena.tick(delta):          # {a, b nebo null pro zeď, power}
	…
_arena.is_out(b)                                    # střed je za okrajem
_arena.shown(b)                                     # poloha do pohledu
```

Osa `y` arény je ve scéně osa `z`. Počítá se pevným krokem, na rychlosti PC nezáleží.

## Telefon

```gdscript
extends PhoneGame

func _build() -> void:                              # jednou
	var slider := SliderBar.new()
	slider.slid.connect(func(value: float) -> void: send_live({x = value}))
	add_child(slider)

func _update(view: Dictionary) -> void:             # každý pohled
	say("Chytej!", "Zachráněno 3 z 8", color())
	if news("lost", view.lost):
		TouchControl.buzz(260)
```

`me` je číslo hráče, `color()` jeho barva. `say_rounds(view, "STRKEJ!", "Pryč z gauče!")` obslouží nadpis ve všech fázích `Rounds`, `add_score()` v `_build()` přidá kuličky se skóre. Obojí počítá se dvěma hráči, sólová aktivita si nadpis řekne sama přes `say()`.

Telefon nenačítá nic z `assets/` ani `herna/`. Hráč kouká na PC, takže na telefonu je co nejmíň textu a výsledek pozná i podle barvy a vibrace.

**Joystick a tlačítko** se skládají z `PadGame`:

```gdscript
extends PadGame                                     # do info() patří landscape = true

func _build() -> void:
	add_score()
	stick.moved.connect(func(way: Vector2) -> void: send_live({x = way.x, y = way.y}))
	add_button("RÁZ").pressed_down.connect(func() -> void: send({ram = true}))

func _update(view: Dictionary) -> void:
	say_rounds(view, "STRKEJ!")
	button.charge = view.charge[me]                 # kruh kolem tlačítka, 0 až 1
```

Joystick vznikne, kam palec dopadne v levé části, a oba palce fungují naráz. Bez tlačítka zabere celou plochu. Vlastní ukazatel přidej do `middle`. Nahoře uprostřed je tlačítko pauzy, nic tam nedávej.

### Prvky

Všechny jsou v `ovladac/ovladani/`, mají `color` a `enabled` a každý si drží vlastní prst. `Button` z Godotu umí jen první prst, v akčních hrách ho nepoužívej.

| Prvek | Signál | Nastavení |
| --- | --- | --- |
| `Joystick.new()` | `moved(direction: Vector2)`, délka 0 až 1 | |
| `HoldButton.new("SKOK")` | `pressed_down`, `released(seconds)`, 0 je jen klid po postavení | `text`, `picture`, `charge`, `buzz_ms` |
| `SwipeArea.new()` | `swiped("nahoru" \| "dolu" \| "vlevo" \| "vpravo", speed)`, `flung(vector)` | `ways`, `hint` |
| `DrawArea.new()` | `stroke(points, start)`, body 0 až 1, a `lifted` | `paper`, `width`, `show_ink`, `clear()` |
| `Dial.new(0, 100, 50)` | `changed(value: int)` | `per_turn`, `set_value()` |
| `SliderBar.new()` | `slid(value)`, 0 až 1 | `vertical`, `home`, `picture`, `value` |
| `Tilt.new()` | `tilted(value)`, −1 až 1, bez senzoru je z něj posuvník | `uses_slider()` |
| `PictureGrid.new()` | `chosen(ids)` | viz níž |

```gdscript
_grid.set_items([{id = "kaktus", picture = "vec_kaktus"}], 1)   # položky a kolik se vybírá, smí se volat pokaždé
_grid.show_choice(view.mine)                        # volba podle PC, [] mřížku odemkne
_grid.mark({"kaktus": Ui.LEAF})                     # zvýraznění při odhalení
```

Vlastní prvek udělej jako potomka `TouchControl`: `_began`, `_moved`, `_ended`, kreslení v `_draw()` s pomocí `_knob()`, `_plate()`, `_text()`, `_arrow()`. Obrázek na kreslení vrací `TouchControl.picture_of("vec_kaktus")`.

## Scéna na PC

`_build()` postaví svět, `_update(view)` do něj každý snímek promítne stav. Plynulé věci dělej v `_process(delta)`, začni ho `super(delta)`.

| Funkce | K čemu je |
| --- | --- |
| `look(from, to)`, `travel(from, to, seconds)`, `shake(0.9)` | kamera |
| `actor(player, pos, turn, size, parent)` | figurka hráče, přidá se do `pawns` v pořadí volání. V sólové hře je tedy `pawns[0]` |
| `spectators()`, `crowd(places, turn, size)`, `cheer()` | figurky, které nehrají, jako diváci nebo kulisa |
| `lamp()`, `spot()`, `Look.add_night()`, `add_evening()`, `add_indoor()` | světlo |
| `Look.add(world, "model", pos, turn, size)`, `Look.plate()`, `Look.paint()` | modely, podlahy, přebarvení |
| `Shapes.add(world, Shapes.box(…), color, pos, rotation, glow)` | drobnosti, na které model nestojí za to |
| `Look.burst()`, `Look.smoke()`, `confetti(pos)`, `pop(pos, "ŽUCH!", color, size)` | efekty |
| `title()`, `note()`, `corner()`, `clock()`, `score()`, `verdict()` | popisky |
| `countdown(ready_in, "TEĎ!")`, `show_rounds(view)` | odpočet; body, čas a odpočet z `Rounds` (pro dva hráče) |
| `present({winner = 0}, "text")` | vyhlášení se slavením, stačí volat pořád, proběhne jednou. Bere i `{success}` a `{points}`, `{}` ho uklidí |
| `news("hits", view.hits)` | změnil se údaj od minula? První pohled je vždycky beze změny |
| `Smooth.num/vec/angle(from, to, speed, delta)` | dotahování nezávislé na FPS |

Figurka umí `hop()`, `fall()`, `rise()`, `celebrate()`, `slump(on)`, `squash(power)`, `stride(speed, delta)` pro chůzi, `face(way, delta)` a ruce `reach("vpred" | "nahoru" | "stranou" | "dolu" | "klid", seconds, side)`. Věci jí dáš přes `hold(node)` a `wear(model)`.

Na co se zapomíná:

- Soukromé proměnné potomka se nesmějí jmenovat jako v `SceneScreen` (`_age`, `_seen`, `_random`…), jinak se skript nenačte.
- Náhoda ve scéně jen z `_random` a nesmí nic prozradit. Baterky v Garážích bloudí nezávisle na volbách a hlídá to test.
- Velký nápis (odpočet, výsledek) zabere pruh od 17 do 38 % výšky obrazovky. Vítěze proto ukazuj uprostřed nebo níž.
- Modely načítej za běhu (`Look.add`, `load()`), nikdy `preload()`.

## Modely

Zdroj je `grafika/modely/<id>_neco.sculta`, osa Z nahoru, předek proti ose Y (v Godotu kouká do kamery). Pomůcky jako `oblo()`, `koncetina()`, `oci()` jsou v `_spolecne.sculta`.

- Začátek názvu materiálu vybírá texturu (`drevo_`, `kov_`, `latka_`, `beton_`…, seznam je `Look.SURFACES`). Díl s materiálem `pole` přebarví `Look.paint()`.
- Model má mít nejvýš 1,5 MB, obvykle stačí 50 až 500 kB.
- Díl, který se hýbe zvlášť, je vlastní model s počátkem v ose otáčení (`garaze_vrata`, `sumo_kocour_hlava`).
- Než uděláš nový, podívej se, co už je. Pračka, kráva, raketa, záchod, trpaslík i kachna jsou společné.

Obrázek na telefon přidáš řádkem do `THINGS` v `grafika/obrazky_veci.gd` a vyrenderuješ skriptem. Vznikne samolepka `ui/obrazky/vec_<id>.webp`, 192 × 192, do 15 kB.

## Vzorek

`testy/hry/<id>.gd` je potomek `GameSample`:

```gdscript
extends GameSample

func moments() -> Array:                            # chvíle na snímky: pohled PC, čekání, co navíc vidí telefony
	return [moment(view, 1.5, {aim = 0.4}, {aim = 0.6}), …]

func input(rng: RandomNumberGenerator, view: Dictionary) -> Dictionary:   # uvěřitelný vstup podle telefonu
	return {pick = [view.order[rng.randi() % view.order.size()]]} if view.phase == "volba" else {}
```

Dej do něj začátek, napětí, zásah, chybu, výhru i prohru. Jedou z něj snímky, test scén a telefonů (`test_scena.gd`), náhodné zkoušky (`test_fuzz.gd`) i roboti. `input()` se volá asi 20× za sekundu, takže většinou vracej `{}`.

## Příkazy

Zkoušky s oknem (snímky, obrázky, hra robotů) spouštěj přes `python testy/skryte.py`. Okno běží na skryté ploše Windows, takže nevyskakuje přes práci. Argumenty jsou stejné jako pro Godot.

`G` je cesta ke Godotu. Každý příkaz spouštěj s `</dev/null`, jinak Godot po chybě skriptu čeká na vstup.

```bash
"$G" --headless --path . --import </dev/null                                  # po každém novém souboru
python grafika/postav.py sumo_gauc --nahled build/nahledy                     # model i s náhledem
python testy/skryte.py --path . -s grafika/obrazky_veci.gd -- --jen=kaktus </dev/null           # obrázky na telefon
"$G" --headless --path . -s testy/run.gd -- sumo </dev/null                   # testy jedné hry
"$G" --headless --path . -s testy/run.gd -- scena </dev/null                  # scény a telefony všech her
JOBS=5 bash testy/vse.sh </dev/null                                           # všechno
python testy/skryte.py --path . -s testy/ukazka_miniher.gd -- --snimky=build/ukazka --jen=sumo </dev/null
```

Snímky: `<id>_<chvíle>.jpg` je PC v 1600 × 900, `<id>_telefon_<chvíle>.jpg` oba telefony na nejmenším displeji a `<id>_telefon_vysoky.jpg` na dlouhém. Vypíše i nejnižší FPS bez svislé synchronizace. `--co=pc` nebo `--co=telefon` udělá jen část, `--od=5` postaví scénu až v páté chvíli jako po výpadku, `--obsazeni=zdenda,kapr` změní figurky.

Hra přes síť s roboty, Herna a dva Ovladače:

```bash
P=47900   # vlastní port, každý si volí jiný
python testy/skryte.py --path . --resolution 405x720 -s testy/play.gd -- --ovladac --bot --port=$P --profil=${P}A --adresa=127.0.0.1 --jen=sumo </dev/null &
python testy/skryte.py --path . --resolution 405x720 -s testy/play.gd -- --ovladac --bot --port=$P --profil=${P}B --adresa=127.0.0.1 --jen=sumo </dev/null &
python testy/skryte.py --path . --resolution 1280x720 -s testy/play.gd -- --port=$P --jen=sumo </dev/null
```

Herna počká na oba telefony, odehraje hry z `--jen` (jde jich vypsat víc s čárkou), vypíše výsledky a skončí, telefony po ní. Když hra neskončí do 90 s, vrátí kód 1. `--rychlost=3` zkoušku zrychlí.

**Port si vždycky zvol vlastní** a nech volný i ten o jedna vyšší, používá ho hledání PC. Bez `--port` se zkouška pere se skutečnou hrou i s ostatními a přepisuje uloženou partii.

## Hotovo je, když

1. Testy logiky projdou: výhra každého hráče, remíza nebo neúspěch, strop, nesmyslné vstupy, konec bez dotyku, handicap (kde platí), pojistka proti dohodě (hry „Oba stejně“).
2. Test tajemství: `view_for(0)` ani pohled PC neprozradí volbu hráče 1.
3. Scéna i telefon postavené uprostřed hry ukážou správný stav a telefon se vejde na nejmenší displej (hlídá `test_scena.gd`).
4. Obtížnost ověřila simulace: slušná dvojice uspěje v kooperaci v 50 až 65 %, kolo souboje nekončí hned ani se nevleče.
5. Hra přes síť s roboty skončí bez chyb ve výpisu všech tří oken.
6. Snímky PC i telefonu ze začátku, průběhu a konce jsou prohlédnuté a opravené. Scéna má vlastní prostředí, aspoň 2 nové modely, figurky reagují a vítěz je poznat bez čtení.
7. Aspoň 90 FPS v 1600 × 900, `testy/vse.sh` bez chyb, commit i s `.uid` a `.import`.

Texty jsou česky s diakritikou, suché, a hráče neoslovují rodem („Výhra!“, ne „Vyhrál jsi“).
