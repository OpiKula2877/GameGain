extends SceneScreen
## Louka shora. Za traktůrky zůstává pruh v barvě hráče a od kol lítá tráva.

const Logic := preload("res://minihry/sekacky/logic.gd")
const EYE := Vector3(0, 11.6, 8.4)
const AIM := Vector3(0, 0, -0.35)
const TUFTS := 11000
const DRIVER := 0.95

var _tractors: Array[Node3D] = []
var _clippings: Array[GPUParticles3D] = []
var _view := {}
var _image: Image
var _texture: ImageTexture
var _painted := PackedByteArray()


func _build() -> void:
	look(EYE, AIM)
	var half := Logic.SIZE / 2.0
	var back := HillBackdrop.new(Rect2(-13, -9, 26, 18), 4200, func(x: float, z: float) -> bool: return absf(x) > half.x + 0.4 or absf(z) > half.y + 0.4)
	world.add_child(back)
	_image = Image.create_empty(Logic.CELLS.x, Logic.CELLS.y, false, Image.FORMAT_RG8)
	_texture = ImageTexture.create_from_image(_image)
	var soil := Look.plate(world, "trava", Logic.SIZE, 0.5)
	soil.position.y = 0.012
	soil.material_override = _paint("zem")
	(soil.material_override as ShaderMaterial).set_shader_parameter("grass", Look.texture("trava", "barva"))
	var grass := Ground.meadow(Rect2(-half, Logic.SIZE), TUFTS, func(_x: float, _z: float) -> bool: return true, _random)
	grass.material_override = _paint("louka")
	world.add_child(grass)
	var edge := half + Vector2(0.25, 0.25)
	back.fence(Vector3(-edge.x, 0, -edge.y), Vector3(edge.x, 0, -edge.y), 0.95)
	back.fence(Vector3(-edge.x, 0, edge.y), Vector3(-edge.x, 0, -edge.y), 0.95)
	back.fence(Vector3(edge.x, 0, -edge.y), Vector3(edge.x, 0, edge.y), 0.95)
	back.put([["chata", -8.6, -5.6, 0.5, 1.6], ["strom", 8.9, -5.4, 0.0, 1.5], ["jedle", 7.4, -6.4, 1.0, 1.4], ["ker", -9.0, 1.4, 0.0, 1.3],
			["ker", 9.0, 0.6, 2.0, 1.4], ["ker", -8.6, 3.6, 1.0, 1.1], ["ker", 8.7, 3.4, 3.0, 1.1], ["polena_spalek", 5.7, -5.3, 0.0, 0.7]])
	for at in Logic.GNOMES:
		Look.add(world, "trpaslik", Vector3(at.x, 0, at.y), at.x * 0.1, 0.92)
	crowd([Vector3(-3.6, 0, -5.0), Vector3(-1.2, 0, -5.0), Vector3(1.2, 0, -5.0), Vector3(3.6, 0, -5.0)] as Array[Vector3], 0.0, 1.15)
	for p in 2:
		var tractor := Look.add(world, "sekacky_traktor", Vector3(-4.8 if p == 0 else 4.8, 0, 0), PI / 2.0 * (1 if p == 0 else -1), 1.0)
		Look.paint(tractor, Ui.PLAYER[p])
		_tractors.append(tractor)
		var driver := actor(p, Vector3(0, 0.36, -0.36), 0.0, DRIVER, tractor)
		driver.ring.visible = false
		_clippings.append(_spray(tractor))
		var smoke := Look.smoke(0.16, 10, 1.1)
		smoke.position = Vector3(0.33, 1.1, 0.6)
		tractor.add_child(smoke)


func _paint(shader: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://minihry/sekacky/%s.gdshader" % shader)
	m.set_shader_parameter("lawn", _texture)
	m.set_shader_parameter("size", Logic.SIZE)
	m.set_shader_parameter("mine", Ui.PLAYER[0])
	m.set_shader_parameter("yours", Ui.PLAYER[1])
	return m


## Posekaná tráva, která lítá zpod sekačky.
func _spray(tractor: Node3D) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = 40
	p.lifetime = 0.6
	p.local_coords = false
	var move := ParticleProcessMaterial.new()
	move.direction = Vector3(1, 0.9, 0)
	move.spread = 28.0
	move.initial_velocity_min = 1.4
	move.initial_velocity_max = 3.0
	move.gravity = Vector3(0, -7, 0)
	move.color = Color("9fce3f")
	p.process_material = move
	p.draw_pass_1 = Look._chip(0.075)
	p.position = Vector3(0.5, 0.2, 0.1)
	p.emitting = false
	tractor.add_child(p)
	return p


func _update(view: Dictionary) -> void:
	var first := _view.is_empty()
	_view = view
	show_rounds(view)
	for p in 2:
		score(p, -1)
		corner(p, "%d %% louky" % view.share[p])
		if news("bumps%d" % p, view.bumps[p]):
			shake(0.35)
			pawns[p].squash(0.6)
	_draw_lawn(view.lawn)
	if first:
		for p in 2:
			_place(p, 1.0)
	if view.phase == "ukaz" or view.phase == "konec":
		_finale(view, first)


func _draw_lawn(lawn: PackedByteArray) -> void:
	if lawn == _painted:
		return
	_painted = lawn
	var data := PackedByteArray()
	data.resize(lawn.size() * 2)
	for i in lawn.size():
		if lawn[i] > 0:
			data[i * 2 + lawn[i] - 1] = 255
	_image.set_data(Logic.CELLS.x, Logic.CELLS.y, false, Image.FORMAT_RG8, data)
	_texture.update(_image)


func _place(p: int, blend: float) -> void:
	var at: Vector2 = _view.pos[p]
	var way: Vector2 = _view.facing[p]
	var tractor := _tractors[p]
	tractor.position = tractor.position.lerp(Vector3(at.x, 0, at.y), blend)
	tractor.rotation.y = lerp_angle(tractor.rotation.y, atan2(way.x, way.y), blend)


func _process(delta: float) -> void:
	super(delta)
	if _view.is_empty():
		return
	for p in 2:
		_place(p, 1.0 - exp(-24.0 * delta))
		var fast: float = clampf(_view.speed[p] / Logic.SPEED, 0.0, 1.0) if _view.phase == "hra" else 0.0
		_clippings[p].emitting = fast > 0.25
		_tractors[p].position.y = absf(sin(_age * 23.0 + p)) * 0.03 * (0.3 + fast)
		if _view.phase in ["pripravit", "hra"]:
			pawns[p].reach("vpred")


func _finale(view: Dictionary, first: bool) -> void:
	var winner := -1 if view.scores[0] == view.scores[1] else int(view.scores[1] > view.scores[0])
	if winner >= 0 and _outcome.is_empty():
		var at := Vector3(view.pos[winner].x * 0.9, 0, view.pos[winner].y)
		travel(at + Vector3(0, 5.6, 6.2), at + Vector3(0, 1.0, -0.6), 0.01 if first else 1.3)
	present({winner = winner})
