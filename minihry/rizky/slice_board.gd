class_name SliceBoard
extends TouchControl
## Prkno, nad kterým létá jídlo a prst ho krájí. Kusy se hýbou podle stejného vzorce jako na PC
## a zásah počítá telefon podle toho, co je opravdu vidět, takže na síti nezáleží.

## Kusy zasažené jedním tahem.
signal cut(ids: Array)

const Logic := preload("res://minihry/rizky/logic.gd")
const KINDS := ["rizek", "klobasa", "cibule", "buchta", "budik"]
const JUICE := {rizek = Color("ffd88a"), klobasa = Color("ff8a6a"), cibule = Color("f2f7c4"), buchta = Color("6a5a8a"), budik = Color("ffd34a")}
## Jak velká část obrázku se dá trefit. Budík má míň, aby netrestal těsný tah vedle.
const REACH := 0.52
const REACH_ALARM := 0.32
## Pomalejší prst nekrájí, v bodech za padesátinu sekundy.
const SLOW := 14.0
const SLOW_MS := 50
## Dlouhý tah se pošle po částech, ať kus mezitím nespadne.
const BATCH_SECONDS := 0.2
const GRAVITY := 1500.0

## Kolik sekund ještě zvoní budík.
var ringing := 0.0

var _food := {}
## Rozkrojené kusy se už nevrátí, i když je ještě ukáže starší pohled.
var _done := {}
var _batch: Array = []
var _batch_age := 0.0
var _batch_alarm := false
var _trail: Array = []
var _halves: Array[Dictionary] = []
var _drops: Array[Dictionary] = []
var _notes: Array[Dictionary] = []
var _time := 0.0
var _pictures := {}


func _init() -> void:
	super()
	clip_contents = true
	custom_minimum_size = Vector2(240, 300)
	for kind: String in KINDS:
		_pictures[kind] = picture_of("vec_kr_" + kind)


## Místo kusu na ploše v bodech.
func spot(f: Dictionary) -> Vector2:
	var at := Logic.place(f)
	return Vector2(at.x * size.x, (1.0 - at.y) * size.y)


func _side() -> float:
	return minf(size.x * 0.34, size.y * 0.25)


static func _turn(f: Dictionary) -> float:
	return f.id * 1.7 + f.age * (1.5 if f.id % 2 else -1.5)


## Stav z PC. Stáří se dorovnává plynule, aby jídlo po každé zprávě necuklo.
func show_food(flying: Array) -> void:
	for f: Dictionary in flying:
		if _done.has(f.id):
			continue
		if _food.has(f.id):
			var known: Dictionary = _food[f.id]
			var gap: float = f.age - known.age
			known.age += gap * 0.25 if absf(gap) < 0.25 else gap
		else:
			_food[f.id] = f.duplicate()


func _process(delta: float) -> void:
	super(delta)
	_time += delta
	ringing = maxf(0.0, ringing - delta)
	for id: int in _food.keys():
		_food[id].age += delta
		if Logic.place(_food[id]).y < -0.2:
			_food.erase(id)
	if not _batch.is_empty():
		_batch_age += delta
		if _batch_age >= BATCH_SECONDS:
			_flush()
	for list: Array in [_halves, _drops]:
		for h: Dictionary in list:
			h.age += delta
			h.speed.y += GRAVITY * delta
			h.at += h.speed * delta
	for n in _notes:
		n.age += delta
	_halves = _halves.filter(func(h: Dictionary) -> bool: return h.at.y < size.y + 200.0)
	_drops = _drops.filter(func(d: Dictionary) -> bool: return d.age < 0.6)
	_notes = _notes.filter(func(n: Dictionary) -> bool: return n.age < 0.8)
	var now := Time.get_ticks_msec()
	while not _trail.is_empty() and now - _trail[0][1] > 160:
		_trail.pop_front()
	queue_redraw()


# --- Tah ---

func _began(at: Vector2) -> void:
	_trail = [[at, Time.get_ticks_msec()]]


func _moved(at: Vector2) -> void:
	var now := Time.get_ticks_msec()
	var from: Vector2 = _trail[-1][0] if not _trail.is_empty() else at
	_trail.append([at, now])
	var travelled := 0.0
	for i in range(_trail.size() - 1, 0, -1):
		if now - _trail[i - 1][1] > SLOW_MS:
			break
		travelled += _trail[i][0].distance_to(_trail[i - 1][0])
	if travelled < SLOW:
		return
	for id: int in _food.keys():
		var f: Dictionary = _food[id]
		var place := spot(f)
		var reach := _side() * (REACH_ALARM if f.kind == "budik" else REACH)
		if Geometry2D.get_closest_point_to_segment(place, from, at).distance_to(place) <= reach:
			_slice(f, place, (at - from).angle())


func _ended(_at: Vector2, _lost: bool) -> void:
	_flush()


func _slice(f: Dictionary, at: Vector2, angle: float) -> void:
	_food.erase(f.id)
	_done[f.id] = true
	if _batch.is_empty():
		_batch_age = 0.0
		_batch_alarm = false
	_batch.append(f.id)
	_batch_alarm = _batch_alarm or f.kind == "budik"
	buzz(20)
	var gain: int = Logic.POINTS[f.kind]
	_notes.append({at = at, text = "%+d" % gain, tint = Ui.GOLD if gain > 0 else Ui.ROSE, size = 34, age = 0.0})
	if _batch.size() == Logic.COMBO and not _batch_alarm:
		_notes.append({at = Vector2(size.x / 2.0, at.y - _side() * 0.6), text = "TROJBOJ +%d" % Logic.COMBO_BONUS, tint = Ui.LEAF, size = 34, age = 0.0})
	for i in 9:
		_drops.append({at = at, speed = Vector2.from_angle(i * 0.7 + f.id) * (160.0 + 40.0 * (i % 4)) + Vector2(0, -160), tint = JUICE[f.kind], age = 0.0})
	if f.kind == "budik":
		return
	# Půlky jsou obrázek rozdělený přímkou tahu.
	var turn := _turn(f)
	var way := Vector2.from_angle(angle - turn)
	var side := _side()
	var square := PackedVector2Array([Vector2(-0.5, -0.5) * side, Vector2(0.5, -0.5) * side, Vector2(0.5, 0.5) * side, Vector2(-0.5, 0.5) * side])
	for k: float in [-1.0, 1.0]:
		var out := way.orthogonal() * k
		var plane := PackedVector2Array([-way * side, way * side, way * side + out * side, -way * side + out * side])
		var parts := Geometry2D.intersect_polygons(square, plane)
		if parts.is_empty():
			continue
		var uv := PackedVector2Array()
		for p in parts[0]:
			uv.append(p / side + Vector2(0.5, 0.5))
		_halves.append({kind = f.kind, at = at, speed = out.rotated(turn) * 190.0 + Vector2(0, -190), turn = turn, spin = 3.0 * k,
				points = parts[0], uv = uv, way = way, age = 0.0})


func _flush() -> void:
	if _batch.is_empty():
		return
	var ids := _batch
	_batch = []
	cut.emit(ids)


# --- Kreslení ---

func _draw() -> void:
	_plate(Rect2(Vector2.ZERO, size), Color("5f3318"), Color(_tint(), 0.55 + 0.45 * _press), 26, 5)
	for i in 5:
		var y := size.y * (0.14 + 0.18 * i)
		draw_line(Vector2(16, y), Vector2(size.x - 16, y + 5 * sin(i * 2.0)), Color("4c2712"), 3.0, true)
	for i in 7:
		var from := Vector2(size.x * (0.14 + 0.12 * i), size.y * (0.3 + 0.13 * (i * 3 % 5)))
		draw_line(from, from + Vector2(46, -30 + 13 * (i % 4)), Color("87502a", 0.6), 2.0, true)
	var side := _side()
	for h in _halves:
		draw_set_transform(h.at, h.turn + h.spin * h.age)
		if _pictures[h.kind]:
			draw_polygon(h.points, PackedColorArray([Color.WHITE]), h.uv, _pictures[h.kind])
		draw_line(-h.way * side * 0.34, h.way * side * 0.34, JUICE[h.kind], 5.0, true)
	# Budík se kreslí navrch, aby se neschoval.
	var order := _food.values()
	order.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.kind != "budik" and b.kind == "budik")
	for f: Dictionary in order:
		draw_set_transform(spot(f), _turn(f) if f.kind != "budik" else 0.3 * sin(_time * 22.0))
		if f.kind == "budik":
			draw_circle(Vector2.ZERO, side * 0.58, Color(Ui.ROSE, 0.35 + 0.15 * sin(_time * 12.0)), true, -1.0, true)
		if _pictures[f.kind]:
			draw_texture_rect(_pictures[f.kind], Rect2(-side / 2.0, -side / 2.0, side, side), false)
	draw_set_transform(Vector2.ZERO)
	for d in _drops:
		draw_circle(d.at, 7.0 * (1.0 - d.age / 0.6), d.tint, true, -1.0, true)
	_draw_blade()
	for n in _notes:
		_text(n.at + Vector2(2, 3 - 60.0 * n.age), n.text, n.size, Color(Ui.INK, 1.0 - n.age))
		_text(n.at + Vector2(0, -60.0 * n.age), n.text, n.size, Color(n.tint, minf(1.0, 2.4 - 3.0 * n.age)))
	if ringing > 0.0:
		draw_style_box(Ui.box(Color(Ui.INK, 0.6), 26, 0), Rect2(Vector2.ZERO, size))
		var big := minf(size.x, size.y) * 0.62
		draw_set_transform(size / 2.0 + Vector2(sin(_time * 61.0), cos(_time * 53.0)) * 7.0, 0.16 * sin(_time * 48.0))
		if _pictures.budik:
			draw_texture_rect(_pictures.budik, Rect2(-big / 2.0, -big / 2.0, big, big), false)
		draw_set_transform(Vector2.ZERO)


## Stopa nože, u prstu nejširší.
func _draw_blade() -> void:
	for i in range(1, _trail.size()):
		var t := i / float(_trail.size())
		draw_line(_trail[i - 1][0], _trail[i][0], Color(_tint().lightened(0.3), 0.5 * t), 6.0 + 20.0 * t, true)
	for i in range(1, _trail.size()):
		var t := i / float(_trail.size())
		draw_line(_trail[i - 1][0], _trail[i][0], Color(1, 1, 1, t), 2.0 + 8.0 * t, true)
