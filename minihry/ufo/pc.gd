extends SceneScreen
## Noční pastvina z ptačí perspektivy. Ukradené krávy stojí v ohradách po stranách, takže skóre
## je vidět i bez čísel.

const Logic := preload("res://minihry/ufo/logic.gd")
const Ship := preload("res://minihry/ufo/ship.gd")

const EYE := Vector3(0, 12.0, 10.0)
const AIM := Vector3(0, 0, 0.0)
const PILOT := 0.82
const PEN_X := 8.45

var _ships: Array[Ship] = []
var _pens: Array[Node3D] = []
var _cows := {}
var _farmer: Node3D
var _fork: Node3D
var _reach: MeshInstance3D
var _reach_paint: StandardMaterial3D
var _view := {}


func _build() -> void:
	look(EYE, AIM)
	Look.add_night(world, 0.0)
	_meadow()
	for p in 2:
		var x := PEN_X * (-1.0 if p == 0 else 1.0)
		var at := Logic.pad(p)
		Look.paint(Look.add(world, "ufo_plocha", Vector3(at.x, 0, at.y)), Ui.PLAYER[p], 0.5)
		Look.paint(Look.add(world, "ufo_ohrada", Vector3(x, 0, 0)), Ui.PLAYER[p], 0.8)
		lamp(Vector3(x * 0.85, 2.6, 0.6), Ui.PLAYER[p], 1.5, 5.0)
		var pen := Node3D.new()
		pen.position = Vector3(x, 0.04, 0)
		world.add_child(pen)
		_pens.append(pen)
		var ship := Ship.new(Ui.PLAYER[p], Logic.BEAM)
		world.add_child(ship)
		_ships.append(ship)
		ship.position = Vector3(at.x, 0, at.y)
		var pilot := actor(p, Vector3(0, 0.42, 0), 0.0, PILOT, ship.hull)
		pilot.ring.visible = false
	_farmer = Look.add(world, "ufo_sedlak", Vector3.ZERO, 0.0, 1.25)
	_fork = Look.add(_farmer, "ufo_vidle", Vector3(0, 0.6, 0.33))
	var circle := TorusMesh.new()
	circle.inner_radius = Logic.Farmer.REACH - 0.07
	circle.outer_radius = Logic.Farmer.REACH
	_reach = Shapes.add(world, circle, Color("ff4438"), Vector3(0, 0.03, 0), Vector3.ZERO, 0.6)
	_reach_paint = _reach.material_override
	_reach_paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA


func _meadow() -> void:
	Look.plate(world, "trava", Vector2(60, 44), 0.42, Color(0.44, 0.66, 0.74))
	# Vyšlapané kruhy, jak se na návštěvu z vesmíru sluší.
	for spec: Array in [[Vector3(0, 0, 0), 1.9], [Vector3(0, 0, 0), 1.2], [Vector3(-3.3, 0, 2.5), 0.7], [Vector3(3.3, 0, 2.5), 0.7], [Vector3(-3.3, 0, -2.5), 0.7], [Vector3(3.3, 0, -2.5), 0.7]]:
		var ring := TorusMesh.new()
		ring.inner_radius = spec[1] - 0.2
		ring.outer_radius = spec[1]
		var node := Shapes.add(world, ring, Color.WHITE, spec[0])
		node.scale.y = 0.12
		node.material_override = Look.world_surface("trava", 0.8, Color(1.0, 1.15, 0.62))
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in 19:
		Look.add(world, "plot", Vector3(-10.1 + 1.12 * i, 0, -5.0), 0.0, 1.0)
		Look.add(world, "plot", Vector3(-10.1 + 1.12 * i, 0, 5.0), 0.0, 1.0)
	Look.add(world, "ufo_stodola", Vector3(-3.6, 0, -6.9), 0.12, 0.9)
	lamp(Vector3(-3.4, 1.7, -5.6), Color("ffb14e"), 3.0, 6.5)
	for spec: Array in [["strom", -8.2, -6.4, 1.3], ["jedle", 7.6, -6.8, 1.3], ["jedle", 9.4, -6.0, 1.1], ["strom", 5.6, -7.0, 1.2], ["ker", -6.2, -5.6, 1.2], ["ker", 8.2, 5.9, 1.3], ["ker", -8.0, 5.9, 1.3], ["ker", -3.6, 6.2, 1.1], ["ker", 4.2, 6.2, 1.1]]:
		Look.add(world, spec[0], Vector3(spec[1], 0, spec[2]), spec[1], spec[3])
	for spec: Array in [[-0.6, -5.7, 0.2], [-7.4, -5.5, 1.3], [6.2, 5.9, 0.5], [-6.2, 5.9, -0.5]]:
		Look.add(world, "ufo_balik", Vector3(spec[0], 0, spec[1]), spec[2], 1.0)
	crowd([Vector3(0.9, 0, -5.7), Vector3(2.2, 0, -5.7), Vector3(3.5, 0, -5.7), Vector3(4.8, 0, -5.7)], 0.0, 1.05)
	world.add_child(Look.fireflies(36, Vector3(9, 1.2, 5)))
	spot(Vector3(4, 15, 7), Vector3.ZERO, Color("bcd0ff"), 3.0, 46.0, false)


func _update(view: Dictionary) -> void:
	show_rounds(view)
	for p in 2:
		if news("loaded%d" % p, view.loaded[p]):
			pop(_over(p), "BÚÚÚ!", Ui.CREAM, 0.55)
			pawns[p].hop()
		if news("stab%d" % p, view.stabbed[p]):
			pop(_over(p), "PÍCH!", Color("ff6a5a"), 0.8)
			Look.burst(world, _over(p), [Color("ffe08a"), Color("ff6a4a"), Color.WHITE] as Array[Color], 40, 5.0, 0.1, false, 0.8)
			shake(0.7)
		if news("lost%d" % p, view.lost[p]):
			pawns[p].reach("nahoru", 0.1)
			Look.burst(world, _over(p), [Color.WHITE, Color("2a2430"), Ui.PLAYER[p]] as Array[Color], 30, 4.5, 0.12, false, 0.9)
		if news("score%d" % p, view.scores[p]):
			_delivered(p, view.scores[p] - _view.scores[p])
		corner(p, "Prázdná loď" if view.cargo[p].is_empty() else ("Veze vykrmenou" if view.cargo[p].fat else "Veze krávu"))
	if news("bumps", view.bumps):
		var middle := (_ships[0].position + _ships[1].position) / 2.0 + Vector3(0, Ship.HEIGHT + 0.3, 0)
		Look.burst(world, middle, [Color("fff0a0"), Color("ffffff"), Color("ffb040")] as Array[Color], 34, 5.5, 0.09, false, 0.7)
		if view.stun.has(true):
			pop(middle, ["PRÁSK!", "BUM!", "KŘACH!"][_random.randi() % 3], Ui.GOLD, 0.7)
		shake(0.6)
	note("Kráva je za 1, vykrmená za 2" if view.phase == "pripravit" or (view.phase == "hra" and view.total - view.left < 4.0) else "", Ui.GOLD)
	_fill_pens(view.scores)
	_show_cows(view)
	_view = view
	if view.phase in ["ukaz", "konec"]:
		_finish(-1 if view.scores[0] == view.scores[1] else int(view.scores[1] > view.scores[0]))


## Kamera se přiblíží k vítězné lodi a nechá ji pod nápisem.
func _finish(winner: int) -> void:
	if _outcome.is_empty() and winner >= 0:
		var to := Vector3(clampf(_view.pos[winner].x, -5.0, 5.0), Ship.HEIGHT + 0.7, clampf(_view.pos[winner].y, -3.0, 3.0) - 0.8)
		travel(to + Vector3(0, 6.2, 6.2), to, 1.3)
	present({winner = winner})


func _over(p: int) -> Vector3:
	return _ships[p].position + Vector3(0, Ship.HEIGHT + 1.1, 0)


func _delivered(p: int, points: int) -> void:
	var at := Logic.pad(p)
	pop(Vector3(at.x, 1.4, at.y), "+%d" % points, Ui.LEAF, 0.9)
	Look.burst(world, Vector3(at.x, 0.5, at.y), [Ui.LEAF, Ui.GOLD, Ui.PLAYER[p]] as Array[Color], 40, 4.5, 0.1, false, 1.0)
	cheer(0.8)


## V ohradě stojí tolik krav, kolik má hráč bodů.
func _fill_pens(scores: Array) -> void:
	for p in 2:
		var pen := _pens[p]
		while pen.get_child_count() > scores[p]:
			pen.get_child(-1).free()
		while pen.get_child_count() < scores[p]:
			var i := pen.get_child_count()
			var at := Vector3((i % 2 - 0.5) * 0.66, 0, 2.15 - (i / 2 % 7) * 0.72)
			Look.add(pen, "krava", at, (0.5 if p == 0 else -0.5) + (i * 5 % 4 - 1.5) * 0.25, 0.4)


func _show_cows(view: Dictionary) -> void:
	for id: int in _cows.keys():
		if not view.cows.has(id):
			_cows[id].queue_free()
			_cows.erase(id)
	for id: int in view.cows:
		if not _cows.has(id):
			var c: Dictionary = view.cows[id]
			_cows[id] = Look.add(world, "krava", Vector3(c.pos.x, 0, c.pos.y), id * 2.4)
			Ship.dress(_cows[id], c.fat)
			if c.fat:
				Ship.add_halo(_cows[id])


func _process(delta: float) -> void:
	super(delta)
	if _view.is_empty():
		return
	var over: bool = _view.phase in ["ukaz", "konec"]
	for p in 2:
		var ship := _ships[p]
		var at: Vector2 = _view.pos[p]
		ship.position = Smooth.vec(ship.position, Vector3(at.x, 0, at.y), 30.0, delta)
		ship.show_state(_view.vel[p], _view.beam[p], _view.stun[p], _view.cargo[p], delta)
		if not over:
			pawns[p].reach("nahoru" if _view.stun[p] else "vpred", 0.15)
			var way: Vector2 = _view.vel[p]
			pawns[p].rotation.y = Smooth.angle(pawns[p].rotation.y, clampf(way.x * 0.16, -0.8, 0.8), 6.0, delta)
	for id: int in _view.cows:
		_move_cow(_cows[id], _view.cows[id], id, delta)
	_move_farmer(delta)


func _move_cow(node: Node3D, c: Dictionary, id: int, delta: float) -> void:
	var height := 0.0
	if c.holder >= 0:
		height = _view.lift[c.holder] * (Ship.HANG_FAT if c.fat else Ship.HANG)
	var goal := Vector3(c.pos.x, height, c.pos.y)
	node.position = Smooth.vec(node.position, goal, 14.0, delta)
	if c.holder >= 0:
		node.rotation.y += delta * 1.6
		node.rotation.z = 0.16 * sin(_age * 11.0 + id)
	elif c.down:
		node.rotation.z = Smooth.num(node.rotation.z, 1.35, 12.0, delta)
		node.position.y = Smooth.num(node.position.y, 0.24, 12.0, delta)
	else:
		var walking: bool = c.way != Vector2.ZERO
		if walking:
			node.rotation.y = Smooth.angle(node.rotation.y, atan2(c.way.x, c.way.y), 4.0, delta)
		node.rotation.z = Smooth.num(node.rotation.z, 0.06 * sin(_age * 9.0 + id) if walking else 0.0, 10.0, delta)


func _move_farmer(delta: float) -> void:
	var f: Dictionary = _view.farmer
	_farmer.position = Smooth.vec(_farmer.position, Vector3(f.pos.x, 0, f.pos.y), 20.0, delta)
	_farmer.rotation.y = Smooth.angle(_farmer.rotation.y, atan2(f.facing.x, f.facing.y), 10.0, delta)
	_farmer.rotation.z = 0.1 * sin(_age * 11.0) if f.walking else 0.0
	# Při nápřahu stáhne vidle k sobě a vztyčí je, po bodnutí je má vyražené vzhůru.
	var stabbing: bool = f.rest > Logic.Farmer.REST - 0.35
	var tip: float = -0.35 - 0.75 * f.windup if not stabbing else -1.15
	_fork.rotation.x = Smooth.num(_fork.rotation.x, -tip, 22.0, delta)
	_fork.position.y = Smooth.num(_fork.position.y, 0.6 + (0.65 if stabbing else -0.15 * f.windup), 24.0, delta)
	_reach.position = _farmer.position + Vector3(0, 0.03, 0)
	var angry: float = f.windup
	_reach_paint.albedo_color.a = (0.35 + 0.65 * angry) if f.rest <= 0.0 else 0.1
	_reach_paint.emission_energy_multiplier = 0.4 + 2.2 * angry
