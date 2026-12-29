extends SceneScreen
## Aréna z dlaždic nad mraky, nad ní rozzuřený mrak, který do ní pere blesky.

const SIZE := 1.05
const EYE := Vector3(0, 12.6, 11.4)
const AIM := Vector3(0, 0.15, -1.0)
const STONE: Array[Color] = [Color("f4e6c6"), Color("dfc99c")]
const HOT := Color("ff2a2a")
const SPARKS: Array[Color] = [Color("ffffff"), Color("aef3ff"), Color("ffe27a")]
const CLOUD := Vector3(0, 0.9, -7.3)

var _tiles: Array[Node3D] = []
var _faces: Array[StandardMaterial3D] = []
## Jak dlouho už dlaždice padá, −1 stojí.
var _gone: Array[float] = []
var _cloud: Node3D
var _flash: OmniLight3D
var _view := {}
var _falling: Array[float] = [-1.0, -1.0]


func _build() -> void:
	look(EYE, AIM)
	world.add_child(ValhallaSky.new())
	for i in BlastTiles.CELLS.size():
		_lay(i)
	for p in 2:
		actor(p, Vector3(-3.4 if p == 0 else 3.4, 0, 0), 0.0, SIZE)
	for c: Array in [[-9.5, -1.4, -4.5, 1.5], [9.5, -1.4, -4.5, 1.5], [-7.5, -1.9, 3.0, 1.2], [7.5, -1.9, 3.0, 1.2]]:
		Look.shadowless(Look.add(world, "valhala_mrak", Vector3(c[0], c[1], c[2]), 0.0, c[3]))
	crowd([Vector3(-9.0, 0.1, -4.4), Vector3(-7.4, -0.75, 3.1), Vector3(9.0, 0.1, -4.4), Vector3(7.4, -0.75, 3.1)] as Array[Vector3], 0.0, 1.15)
	for fan in fans:
		fan.rotation.y = -signf(fan.position.x) * 0.7
	_cloud = Look.shadowless(Look.add(world, "blesky_mrak", CLOUD, 0.0, 1.35))
	_flash = lamp(Vector3(0, 3, 0), Color("bfeaff"), 0.0, 14.0)


## Každá dlaždice má vlastní nátěr, červená sama za sebe.
func _lay(i: int) -> void:
	var node := Look.add(world, "blesky_dlazdice", _place(BlastTiles.CELLS[i]))
	Look.paint(node, STONE[i % 2])
	var face: MeshInstance3D = node.find_child("vrsek", true, false)
	var own: StandardMaterial3D = face.get_active_material(0).duplicate()
	own.emission_enabled = true
	own.emission = HOT
	own.emission_energy_multiplier = 0.0
	face.set_surface_override_material(0, own)
	_tiles.append(node)
	_faces.append(own)
	_gone.append(-1.0)


static func _place(at: Vector2, y := 0.0) -> Vector3:
	return Vector3(at.x, y, at.y)


func _update(view: Dictionary) -> void:
	var first := _view.is_empty()
	var restart: bool = not first and view.round != _view.round
	_view = view
	show_rounds(view)
	for i in _tiles.size():
		_paint_tile(i, view.tiles[i], first)
	if news("strikes", view.strikes):
		_strike(view.bolt)
	if news("hits", view.hits):
		pop(_place(view.hit_at, 1.2), "ŤUK!", Ui.GOLD, 0.6)
		shake(0.4)
	for p in 2:
		if news("rams%d" % p, view.rams[p]):
			pawns[p].reach("vpred", 0.08)
			Look.burst(world, pawns[p].position + Vector3(0, 0.2, 0), [Color.WHITE, Ui.PLAYER[p]] as Array[Color], 16, 2.4, 0.1, false, 0.6)
		_watch_fall(p, view, first)
	if restart:
		present({})
	note("Červená zmizí. Ráz přeskočí díru." if view.phase == "hra" and view.round == 0 and view.left > view.total - 5.0 else "")
	if view.phase == "konec":
		present({winner = -1 if view.scores[0] == view.scores[1] else int(view.scores[1] > view.scores[0])})
	elif view.phase == "ukaz":
		present({winner = view.last}, "Nikdo!" if view.last < 0 else "Bod: %s" % _names[view.last])


func _watch_fall(p: int, view: Dictionary, first: bool) -> void:
	if view.down[p] and _falling[p] < 0.0:
		_falling[p] = 2.0 if first else 0.0
		if not first:
			pop(_place(view.pos[p], 1.4), ["ÁÁÁ!", "SBOHEM!", "HUP!"][_random.randi() % 3], Ui.PLAYER[p], 0.8)
	elif not view.down[p] and _falling[p] >= 0.0:
		_falling[p] = -1.0
		pawns[p].visible = true


func _paint_tile(i: int, state: float, first: bool) -> void:
	var node := _tiles[i]
	if state <= 0.0:
		if _gone[i] < 0.0:
			_gone[i] = 9.0 if first else 0.0
			node.visible = not first
		return
	if _gone[i] >= 0.0:
		_gone[i] = -1.0
		node.visible = true
		node.rotation = Vector3.ZERO
	var hot := 1.0 - state
	# Bliká čím dál rychleji a před úderem se třese.
	var beat := 0.65 + 0.35 * sin(hot * hot * 46.0)
	_faces[i].albedo_color = STONE[i % 2].lerp(HOT, 0.85 if hot > 0.0 else 0.0)
	_faces[i].emission_energy_multiplier = (0.5 + 1.3 * hot) * beat if hot > 0.0 else 0.0
	node.position = _place(BlastTiles.CELLS[i], -0.05 * hot + (0.03 * sin(_age * 60.0) if hot > 0.6 else 0.0))


func _strike(i: int) -> void:
	var at := _place(BlastTiles.CELLS[i])
	_draw_bolt(_cloud.position + Vector3(0, 0.2, 0.6), at)
	Look.burst(world, at + Vector3(0, 0.2, 0), SPARKS, 40, 5.0, 0.13, true, 0.6)
	_flash.position = at + Vector3(0, 1.6, 0)
	_flash.light_energy = 7.0
	shake(0.35)


## Klikatý blesk z pár hranolů, dvakrát blikne a zmizí.
func _draw_bolt(from: Vector3, to: Vector3) -> void:
	var root := Node3D.new()
	world.add_child(root)
	var before := from
	for k in range(1, 7):
		var next := from.lerp(to, k / 6.0)
		if k < 6:
			next += Vector3(_random.randf_range(-0.6, 0.6), _random.randf_range(-0.2, 0.2), _random.randf_range(-0.4, 0.4))
		var way := next - before
		var part := Shapes.add(root, Shapes.box(Vector3(0.13, 0.13, way.length() + 0.08)), Color("d9f8ff"), (before + next) / 2.0, Vector3.ZERO, 5.0)
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		part.basis = Basis(Quaternion(Vector3.BACK, way.normalized()))
		before = next
	var t := create_tween()
	for step: Array in [[0.09, false], [0.05, true]]:
		t.tween_interval(step[0])
		t.tween_callback(root.set_visible.bind(step[1]))
	t.tween_interval(0.08)
	t.tween_callback(root.queue_free)


func _process(delta: float) -> void:
	super(delta)
	if _view.is_empty():
		return
	_flash.light_energy = Smooth.num(_flash.light_energy, 0.0, 9.0, delta)
	for i in _tiles.size():
		if _gone[i] >= 0.0 and _gone[i] < 1.5:
			_gone[i] += delta
			_tiles[i].position.y = -7.0 * _gone[i] * _gone[i]
			_tiles[i].rotation = Vector3(1.4, 0, 0.9) * _gone[i]
			_tiles[i].visible = _gone[i] < 1.0
	for p in 2:
		_move(p, delta)
	var goal := CLOUD + Vector3(clampf((_view.pos[0].x + _view.pos[1].x) * 0.5, -3.0, 3.0), 0.25 * sin(_age * 1.7), 0)
	_cloud.position = Smooth.vec(_cloud.position, goal, 1.6, delta)
	_cloud.scale = Vector3.ONE * (1.35 + 0.03 * _flash.light_energy)


func _move(p: int, delta: float) -> void:
	var pawn := pawns[p]
	var at: Vector2 = _view.pos[p]
	if _falling[p] >= 0.0:
		_falling[p] += delta
		var t := _falling[p]
		pawn.position = _place(at, 0.7 * t - 7.5 * t * t)
		pawn.rotation.y += delta * 9.0
		pawn.visible = t < 1.0
		return
	var air: float = _view.air[p]
	pawn.position = _place(at, 0.5 * sin(clampf(air / 0.36, 0.0, 1.0) * PI))
	if _view.phase != "hra":
		pawn.stride(0.0, delta)
		pawn.face(Vector2.DOWN, delta, 6.0)
		return
	pawn.face(_view.facing[p], delta)
	pawn.stride(_view.speed[p] if air <= 0.0 else 0.0, delta)
	if air <= 0.0:
		pawn.reach("klid", 0.25)
