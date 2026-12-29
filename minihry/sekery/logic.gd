extends Activity
## Sekery: štít se točí a jsou v něm zaseknuté cizí sekery. Tři hody do volných míst.
##
## Vstup: {tap = true}.
## Pohled: angle štítu ve stupních, axes (úhly seker na štítu), aim (kam by teď sekera dopadla,
## na štítu), gap (nejmenší odstup), ready, throws, last {at, hit}.

const THROWS := 3
const SLOTS := 8
const STUCK := 5
const GAP := 28.0
const PAUSE := 0.6

var _angle := 0.0
var _speed := 110.0
var _turn_left := 0.0
var _axes: Array[float] = []
var _throws := 0
var _pause := 0.0
var _last := {}


func info() -> Dictionary:
	return {id = "sekery", title = "Sekery", kind = "solo", maps = ["valhala"], controls = ["klepani"],
			rules = "Klepnutím hoď sekeru do točícího se štítu. Nesmíš trefit jinou sekeru."}


func setup(ctx: Dictionary) -> void:
	super(ctx)
	var slots := range(SLOTS)
	for i in STUCK:
		var slot: int = slots.pop_at(rng.randi() % slots.size())
		_axes.append(slot * 360.0 / SLOTS + rng.randf_range(-3.0, 3.0))
	_change_speed()


func _seconds() -> float:
	return 13.0


func _play(data: Dictionary) -> void:
	var tap: Variant = data.get("tap")
	if not (tap is bool and tap) or _pause > 0.0 or _throws >= THROWS:
		return
	var at := _aim()
	var hit := _axes.all(func(a): return _distance(a, at) >= GAP)
	_last = {at = at, hit = hit}
	if hit:
		points += 1
		_axes.append(at)
	_throws += 1
	_pause = PAUSE


func _step(delta: float) -> void:
	_angle = fposmod(_angle + _speed * delta, 360.0)
	_turn_left -= delta
	if _turn_left <= 0.0:
		_change_speed()
	if _pause > 0.0:
		_pause -= delta
		if _pause <= 0.0 and _throws >= THROWS:
			finish(points)


func _change_speed() -> void:
	_turn_left = rng.randf_range(1.8, 3.0)
	_speed = rng.randf_range(80.0, 135.0) * (1.0 if rng.randf() < 0.5 else -1.0)


## Sekera letí vždycky zespodu, na štítu tedy dopadne proti jeho otočení.
func _aim() -> float:
	return fposmod(-_angle, 360.0)


static func _distance(a: float, b: float) -> float:
	return absf(fposmod(a - b + 180.0, 360.0) - 180.0)


func _scene(_who: int) -> Dictionary:
	return {angle = _angle, axes = _axes.duplicate(), aim = _aim(), gap = GAP,
			ready = _pause <= 0.0 and _throws < THROWS, throws = _throws, last = _last.duplicate()}
