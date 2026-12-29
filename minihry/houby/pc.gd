extends SceneScreen
## Mechová paseka. Houby vykukují z mechu, sebraná letí do košíku a muchomůrka tam nadělá škodu.

const Logic := preload("res://minihry/houby/logic.gd")
const EYE := Vector3(0, 6.9, 7.3)
const AIM := Vector3(0, 0.45, -0.95)
const GAP := Vector2(1.65, 1.5)
const BASKET := Vector3(4.9, 0, 0.9)
const PICKER := Vector3(-4.7, 0, 0.6)
const FLIGHT := 0.4
const MOST_SHOWN := 14

## Místo -> {node, good, age}
var _shown := {}
var _pile: Array[Node3D] = []


func _build() -> void:
	look(EYE, AIM)
	var back := HillBackdrop.new(Rect2(-11, -8, 22, 13), 5200, _grows)
	world.add_child(back)
	back.forest(-7.0, -13.0, 17.0, 26)
	back.put([["kamen", -6.6, -3.4, 0.4, 1.5], ["ker", 6.8, -3.6, 1.0, 1.5], ["ker", -7.6, -1.0, 2.0, 1.2], ["kamen", 7.0, -0.6, 2.0, 1.1],
			["polena_spalek", -3.6, -4.2, 0.6, 0.8], ["trpaslik", 3.2, -4.2, -0.2, 1.0]])
	for cell in Logic.CELLS:
		_mound(_place(cell))
	Look.add(world, "houby_kosik", BASKET, 0.35, 1.55)
	actor(game.active_player if game else 0, PICKER, 0.5, 1.5)
	world.add_child(Look.fireflies(26, Vector3(7, 1.2, 4)))


static func _place(cell: int) -> Vector3:
	return Vector3((cell % 4 - 1.5) * GAP.x, 0.12, (cell / 4 - 1) * GAP.y)


func _grows(x: float, z: float) -> bool:
	for cell in Logic.CELLS:
		var at := _place(cell)
		if Vector2(x - at.x, (z - at.z) * 1.1).length() < 0.62:
			return false
	return Vector2(x - BASKET.x, z - BASKET.z).length() > 0.9


## Kopeček mechu, ze kterého houba leze.
func _mound(at: Vector3) -> void:
	var moss := Shapes.add(world, Shapes.ball(0.62, 0.42), Color.WHITE, Vector3(at.x, -0.08, at.z))
	moss.material_override = Look.world_surface("trava", 1.3, Color(1.15, 1.5, 0.62))


func _update(view: Dictionary) -> void:
	if _seen.is_empty():
		title("Houby")
	clock(view.left if view.phase == "hra" else -1.0, 10.0)
	corner(view.player, "v košíku: %d" % view.basket)
	countdown(view.left if view.phase == "priprava" else 0.0, "SBÍREJ!")
	note(_advice(view))
	var picked: Dictionary = view.picked
	var fresh := news("picked", [picked, view.basket])
	_sync(view.mushrooms, picked if fresh else {})
	if fresh and not picked.is_empty():
		_react(picked)
	_fill(view.basket)
	if view.phase in ["vysledek", "konec"]:
		pawns[0].rotation.y = 0.35
		present({points = view.points}, ["Nic moc smaženice", "Bude aspoň polívka", "Slušný košík!", "Plný košík!"][view.points])


func _advice(view: Dictionary) -> String:
	if view.phase == "vysledek" or view.phase == "konec":
		return ""
	for i in Logic.NEED.size():
		if view.basket < Logic.NEED[i]:
			return "Na %s chybí ještě %d" % [["první hvězdu", "druhou hvězdu", "třetí hvězdu"][i], Logic.NEED[i] - view.basket]
	return "Košík je plný, teď už jen nic nepokazit."


func _sync(mushrooms: Array, picked: Dictionary) -> void:
	var alive := {}
	for m: Dictionary in mushrooms:
		alive[m.cell] = true
		var old: Dictionary = _shown.get(m.cell, {})
		# Na stejném místě mohla mezitím vyrůst jiná.
		if not old.is_empty() and m.age < old.age:
			_drop(m.cell, picked)
			old = {}
		if old.is_empty():
			old = {node = Look.add(world, "houby_hrib" if m.good else "houby_muchomurka", _place(m.cell), _random.randf_range(-0.5, 0.5)),
					good = m.good}
			_shown[m.cell] = old
		old.age = m.age
		# Vyleze, chvíli vyčkává a zase zajede.
		var up := clampf(minf(m.age / 0.14, (1.0 - m.age) / 0.16), 0.0, 1.0)
		(old.node as Node3D).scale = Vector3(1.15, 1.15 + 0.05 * sin(m.age * 26.0), 1.15) * maxf(0.05, up)
	for cell: int in _shown.keys():
		if not alive.has(cell):
			_drop(cell, picked)


## Zmizí, nebo když ji hráč sebral, odletí do košíku.
func _drop(cell: int, picked: Dictionary) -> void:
	var node: Node3D = _shown[cell].node
	var good: bool = _shown[cell].good
	_shown.erase(cell)
	if picked.get("cell", -1) != cell or picked.get("good") != good:
		node.queue_free()
		return
	node.scale = Vector3.ONE * 1.15
	var from := node.position
	var t := create_tween()
	t.tween_method(func(k: float) -> void:
		node.position = from.lerp(BASKET + Vector3(0, 0.8, 0), k) + Vector3(0, sin(k * PI) * 2.0, 0)
		node.rotation.z = -k * TAU, 0.0, 1.0, FLIGHT)
	t.tween_callback(node.queue_free)


func _react(picked: Dictionary) -> void:
	var at := _place(picked.cell) + Vector3(0, 0.9, 0)
	var pawn := pawns[0]
	pawn.face(Vector2(at.x - pawn.position.x, at.z - pawn.position.z), 1.0, 20.0)
	if picked.good:
		pop(at, "+1", Ui.LEAF, 0.7)
		Look.burst(world, at, [Color("8fbf4a"), Color("6b4a2a"), Color("e9d9a8")] as Array[Color], 18, 3.0, 0.1, false, 0.7)
		pawn.hop()
	else:
		pop(at, "FUJ! −2", Ui.ROSE, 0.85)
		Look.burst(world, at, [Color("e3211c"), Color.WHITE, Color("8a4ec9")] as Array[Color], 50, 4.5, 0.12, false, 0.9)
		Look.burst(world, BASKET + Vector3(0, 0.9, 0), [Color("8a4ec9"), Color("b88be0")] as Array[Color], 40, 3.0, 0.14, false, 1.0)
		pawn.squash(1.0)
		shake(0.6)


## Hromádka v košíku podle počtu.
func _fill(basket: int) -> void:
	var want := mini(basket, MOST_SHOWN)
	while _pile.size() < want:
		var i := _pile.size()
		var a := i * 2.4
		var r := 0.42 * sqrt((i % 7) / 6.0)
		var node := Look.add(world, "houby_hrib", BASKET + Vector3(cos(a) * r, 0.38 + 0.3 * (i / 7), sin(a) * r), a, 0.52)
		node.rotation.x = 0.35 * sin(a)
		_pile.append(node)
	while _pile.size() > want:
		(_pile.pop_back() as Node3D).queue_free()
