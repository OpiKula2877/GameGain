class_name RollPad
extends TouchControl
## Papír na oba tahy: obkreslení křivky a jedno rovné zalepení. Odchylku i čas měří telefon.

## Stav obkreslování: kam až, průměrná odchylka, ms. finished = křivka je celá.
signal rolled(state: Array, finished: bool)
signal sealed(state: Array)

const Logic := preload("res://minihry/motani/logic.gd")
const PAPER := Color("fdf3dc")
## Dál od čáry se prst nepočítá.
const CATCH := 0.14
## Jak daleko dopředu po křivce se hledá, aby se nedala zkrátit přes střed.
const AHEAD := 0.06
const FROM := 0.08
const TO := 0.92
const GLUE := Color("ffb53a")

var sealing := false:
	set(value):
		if sealing != value:
			sealing = value
			_drop()
			queue_redraw()

var _points := PackedVector2Array()
var _kind := ""
var _at := 0.0
var _sum := 0.0
var _ms := 0.0
var _done := false
var _off := false
var _finger_at := Vector2.ZERO
var _line := PackedVector2Array()
var _started := 0
var _licked := false
var _time := 0.0


func _init() -> void:
	super()
	custom_minimum_size = Vector2(240, 300)


## První pohled nastaví i rozdělanou práci, dál má pravdu prst.
func show_state(kind: String, roll: Array) -> void:
	if kind == _kind:
		return
	_kind = kind
	_points = Logic.curve(kind)
	_at = roll[0]
	_sum = roll[1] * roll[0]
	_ms = roll[2]
	_done = _at >= Logic.ROLL_DONE
	queue_redraw()


func progress() -> float:
	return _at


## Čtverec, do kterého se kreslí.
func _square() -> Rect2:
	var side := minf(size.x, size.y) - 12.0
	return Rect2((size - Vector2.ONE * side) / 2.0, Vector2.ONE * side)


func spot(at: Vector2) -> Vector2:
	var s := _square()
	return s.position + at * s.size


func _norm(at: Vector2) -> Vector2:
	var s := _square()
	return (at - s.position) / s.size


func _process(delta: float) -> void:
	super(delta)
	_time += delta
	if is_held() and not sealing and not _done:
		_ms += delta * 1000.0
	queue_redraw()


func _began(at: Vector2) -> void:
	_finger_at = _norm(at)
	if sealing:
		if not _licked:
			_line = PackedVector2Array([_finger_at])
			_started = Time.get_ticks_msec()
		return
	_trace(_finger_at)


func _moved(at: Vector2) -> void:
	var to := _norm(at)
	if sealing:
		if not _licked and not _line.is_empty():
			_line.append(to)
			_finger_at = to
			if to.x >= TO:
				_finish_seal()
		return
	var from := _finger_at
	var steps := maxi(1, ceili(from.distance_to(to) / 0.012))
	for i in steps:
		_trace(from.lerp(to, (i + 1.0) / steps))
	_finger_at = to
	if not _done:
		_offer([_at, _miss(), _ms])


func _ended(_where: Vector2, lost: bool) -> void:
	_off = false
	if sealing and not lost:
		_finish_seal()
	elif sealing:
		_line.clear()
	elif not _done and _at > 0.0:
		_send_now([_at, _miss(), _ms])


func _send(value: Variant) -> void:
	rolled.emit(value, false)


func _miss() -> float:
	return _sum / maxf(_at, 0.001)


## Posune se po křivce k nejbližšímu místu kousek před prstem.
func _trace(p: Vector2) -> void:
	if _done:
		return
	var last := _points.size() - 1
	var best := INF
	var best_at := _at
	var from := int(_at * last)
	for i in range(from, mini(last, from + ceili(AHEAD * last)) + 1):
		var t := maxf(_at, i / float(last))
		var far := _place(t).distance_to(p)
		if far < best:
			best = far
			best_at = t
	_off = best > CATCH
	if _off or best_at <= _at:
		return
	_sum += best * (best_at - _at)
	_at = best_at
	if _at >= Logic.ROLL_DONE:
		_done = true
		_pending = null
		buzz(60)
		rolled.emit([1.0, _miss(), _ms], true)


func _place(t: float) -> Vector2:
	var at := t * (_points.size() - 1)
	var i := mini(int(at), _points.size() - 2)
	return _points[i].lerp(_points[i + 1], at - i)


## Jeden tah a dost. Krátké ťuknutí se nepočítá.
func _finish_seal() -> void:
	if _licked or _line.size() < 2:
		_line.clear()
		return
	var low := INF
	var high := -INF
	var miss := 0.0
	var long := 0.0
	for i in range(1, _line.size()):
		var step := _line[i].distance_to(_line[i - 1])
		miss += absf((_line[i].y + _line[i - 1].y) / 2.0 - 0.5) * step
		long += step
	for p in _line:
		low = minf(low, p.x)
		high = maxf(high, p.x)
	var cover := clampf((minf(high, TO) - maxf(low, FROM)) / (TO - FROM - 0.04), 0.0, 1.0)
	if cover < Logic.SEAL_DONE:
		_line.clear()
		return
	_licked = true
	buzz(60)
	sealed.emit([cover, miss / maxf(long, 0.001), float(maxi(1, Time.get_ticks_msec() - _started))])


# --- Kreslení ---

func _draw() -> void:
	var s := _square()
	_plate(s.grow(4.0), PAPER, color, 26, 5)
	if sealing:
		_draw_seal(s)
	elif not _points.is_empty():
		_draw_curve(s)


func _draw_curve(s: Rect2) -> void:
	var wide := s.size.x * 0.085
	var all := PackedVector2Array()
	var done := PackedVector2Array()
	for i in _points.size():
		all.append(spot(_points[i]))
		if i / float(_points.size() - 1) <= _at:
			done.append(all[-1])
	draw_polyline(all, Color("e6d3ab"), wide, true)
	draw_circle(all[0], wide / 2.0, Color("e6d3ab"), true, -1.0, true)
	draw_circle(all[-1], wide / 2.0, Color("e6d3ab"), true, -1.0, true)
	for i in range(0, all.size() - 1, 3):
		draw_line(all[i], all[i + 1], Color("a88a55"), 4.0, true)
	var tip := spot(_place(_at))
	if _at > 0.0:
		done.append(tip)
		draw_circle(done[0], wide / 2.0, color, true, -1.0, true)
		if done.size() > 1:
			draw_polyline(done, color, wide, true)
	# Cíl.
	draw_arc(all[-1], wide * 0.75, 0, TAU, 40, Color("d23a4a"), 6.0, true)
	var beat := 0.5 + 0.5 * sin(_time * 6.0)
	var tint := Ui.ROSE if _off else color
	if not is_held() or _off:
		draw_arc(tip, wide * (0.8 + 0.35 * beat), 0, TAU, 40, Color(tint, 0.9 - 0.5 * beat), 7.0, true)
		var way := (spot(_place(minf(1.0, _at + 0.04))) - tip).angle()
		_arrow(tip, way, wide * 0.42, Color("3a2a1a"))
	else:
		_knob(tip, wide * 0.62, tint, 1.0)


func _draw_seal(s: Rect2) -> void:
	var y := s.get_center().y
	var left := s.position.x + FROM * s.size.x
	var right := s.position.x + TO * s.size.x
	var wide := s.size.y * 0.1
	draw_rect(Rect2(s.position.x + 6.0, y - s.size.y * 0.3, s.size.x - 12.0, s.size.y * 0.3), Color("f3e2bd"))
	draw_line(Vector2(left, y), Vector2(right, y), Color(GLUE, 0.45), wide, true)
	draw_dashed_line(Vector2(left, y), Vector2(right, y), Color("a8742a"), 5.0, 16.0, true, true)
	if _line.size() > 1:
		var ink := PackedVector2Array()
		for p in _line:
			ink.append(spot(p))
		draw_polyline(ink, Color("ff6b86", 0.85), wide * 0.75, true)
	var at := Vector2(left, y)
	if not _line.is_empty():
		at = spot(_line[-1])
	else:
		_arrow(Vector2(lerpf(left, right, fmod(_time * 0.7, 1.0)), y - wide * 1.6), 0.0, 20.0, Color("a8742a"))
	if not _licked:
		_draw_tongue(at, wide)


## Jazyk, který jede pod prstem.
func _draw_tongue(at: Vector2, wide: float) -> void:
	var r := wide * 0.72
	for part: Array in [[r + 4.0, Color("8f1d36")], [r, Color("ff6b86")]]:
		draw_circle(at, part[0], part[1], true, -1.0, true)
		draw_rect(Rect2(at.x - part[0], at.y, part[0] * 2.0, r * 1.7), part[1])
	draw_line(at + Vector2(0, -r * 0.4), at + Vector2(0, r * 1.4), Color("d8405f"), 5.0, true)
	draw_circle(at + Vector2(-r * 0.4, -r * 0.35), r * 0.16, Color(1, 1, 1, 0.8), true, -1.0, true)
