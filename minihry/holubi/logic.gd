extends Minigame
## Holubi na střeše: hejno se na chvilku ukáže a oba nastaví, kolik jich bylo. Důležitá je shoda.
##
## Vstup: {value = číslo} průběžně, {value, done = true} potvrdí.
## Pohled: phase "priprava" | "ukaz" | "volba" | "odhaleni" | "konec", left, round, matches, ready,
## na telefonu start (kde kolečko začíná, na každém jinde) a mine, od odhalení count, values
## (-1 = nic), hit a why ("" | "nic" | "daleko" od sebe | "mimo" skutečnost). PC má count i ve fázi "ukaz".

const ROUNDS := 3
const NEED := 2
const FIRST_READY := 3.0
const READY := 1.5
## Půl vteřiny z toho hejno dosedá.
const LOOK_SECONDS := 2.4
const CHOICE_SECONDS := 9.0
const SHOW_SECONDS := 4.4
## Kdy se při odhalení ukáže, jestli to vyšlo. Do té doby se holubi vracejí a počítadlo rachotí.
const TELL_AFTER := 2.2
const END := 3.0
const MIN_COUNT := 12
const MAX_COUNT := 90
const MAX_VALUE := 150
## Rozdíl vůči průměru obou čísel a největší chyba proti skutečnosti. Bez přísnější chyby by stačilo
## říkat pořád 46, s polovinou skutečnosti to vyhrálo 86 % her.
const TOGETHER := 0.2
const FROM_TRUTH := 0.35

var _phase := "priprava"
var _left := READY
var _round := 0
var _matches := 0
var _count := 0
var _values: Array[int] = [-1, -1]
var _done: Array[bool] = [false, false]
var _start: Array[int] = [0, 0]
var _why := ""


func info() -> Dictionary:
	return {id = "holubi", title = "Holubi na střeše", kind = "coop", controls = ["kolecko"],
			rules = "Kolik jich sedělo? Nastavte oba podobné číslo, přesnost je vedlejší. Stačí 2 ze 3."}


func setup(ctx: Dictionary) -> void:
	super(ctx)
	_deal()
	_left = FIRST_READY


func handle_input(player: int, data: Dictionary) -> void:
	if _phase != "volba" or _done[player]:
		return
	var value := number(data, "value", -1.0)
	if value >= 0.0:
		_values[player] = clampi(roundi(value), 0, MAX_VALUE)
	if data.get("done") is bool and data.done and _values[player] >= 0:
		_done[player] = true
		if not _done.has(false):
			_reveal()


func tick(delta: float) -> void:
	_left -= delta
	if _left > 0.0:
		return
	match _phase:
		"priprava":
			_phase = "ukaz"
			_left = LOOK_SECONDS
		"ukaz":
			_phase = "volba"
			_left = CHOICE_SECONDS
		"volba":
			_reveal()
		"odhaleni":
			if _matches >= NEED or _round + 1 - _matches > ROUNDS - NEED:
				_phase = "konec"
				_left = END
			else:
				_round += 1
				_deal()


func view_for(who: int) -> Dictionary:
	var v := {phase = _phase, left = maxf(0.0, _left), round = _round, matches = _matches,
			ready = _done.duplicate()}
	var shown := _phase == "odhaleni" or _phase == "konec"
	if shown or (who == PC and _phase == "ukaz"):
		v.count = _count
	if shown:
		v.values = _values.duplicate()
		v.why = _why
		v.hit = _why == ""
	if who != PC:
		v.start = _start[who]
		if _values[who] >= 0:
			v.mine = _values[who]
	return v


func result() -> Dictionary:
	return {success = _matches >= NEED} if _phase == "konec" and _left <= 0.0 else {}


func _deal() -> void:
	_phase = "priprava"
	_left = READY
	# Rovnoměrně podle násobků, ne podle kusů, takže malé hejno je stejně časté jako velké.
	_count = roundi(MIN_COUNT * pow(MAX_COUNT / float(MIN_COUNT), rng.randf()))
	_values = [-1, -1]
	_done = [false, false]
	# Jedno kolečko začíná nízko a druhé vysoko, takže nechat je být nestačí.
	_start = [rng.randi_range(10, 40), rng.randi_range(55, 100)]
	if rng.randf() < 0.5:
		_start.reverse()
	_why = ""


func _reveal() -> void:
	_why = _judge(_values[0], _values[1])
	_matches += 1 if _why == "" else 0
	_phase = "odhaleni"
	_left = SHOW_SECONDS


## Prázdné znamená shodu, jinak důvod, proč to nevyšlo.
func _judge(a: int, b: int) -> String:
	if a < 0 or b < 0:
		return "nic"
	if absf(a - b) > maxf(1.0, (a + b) * 0.5 * TOGETHER):
		return "daleko"
	if maxf(absf(a - _count), absf(b - _count)) > _count * FROM_TRUTH:
		return "mimo"
	return ""
