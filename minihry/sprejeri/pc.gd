extends SceneScreen
## Zeď garáží v noci. Dva sprejeři po stranách, plechovky lítají po zdi a hlídač chodí s baterkou.

const Logic := preload("res://minihry/sprejeri/logic.gd")
const SIZE := 1.5
## Omítnutá plocha: levý horní roh a rozměr.
const CORNER := Vector2(-4.0, 5.0)
const WALL := Vector2(8.0, 4.9)
const FACE := 0.05
## Kde hlídač čeká mimo obraz.
const AWAY := 6.5
## Jemnost obrysu šablony na jedno políčko.
const FINE := 7

var _view := {}
var _paint: Image
var _paint_map: ImageTexture
var _last_paint: Array = []
var _cans: Array[Node3D] = []
var _mist: Array[GPUParticles3D] = []
var _guard: Node3D
var _torch: Node3D
var _beam: SpotLight3D
var _over := false


func _build() -> void:
	look(Vector3(0, 3.1, 10.2), Vector3(0, 2.75, 0))
	Look.add_night(world, 0.008)
	Look.plate(world, "asfalt", Vector2(40, 24), 0.3, Color("77799a")).position = Vector3(0, 0, 6)
	Look.add(world, "sprejeri_zed")
	Look.add(world, "popelnice_kontejner", Vector3(-7.6, 0, 1.2), 0.3, 1.0)
	Look.add(world, "panelak_velky", Vector3(-9, 0, -16), 0.0, 1.6)
	Look.add(world, "panelak_velky", Vector3(9, 0, -18), 0.0, 1.6)
	_paint = Image.create_empty(SprayStencil.W * 2, SprayStencil.H, false, Image.FORMAT_RGBA8)
	_paint_map = ImageTexture.create_from_image(_paint)
	_layer(_paint_map, FACE, 0.25)
	actor(0, Vector3(-5.1, 0, 1.3), 0.5, SIZE)
	actor(1, Vector3(5.1, 0, 1.3), -0.5, SIZE)
	for p in 2:
		var can := Look.add(world, "sprejeri_plechovka", Vector3(-5.1 if p == 0 else 5.1, 2.6, 0.9), PI, 1.5)
		Look.paint(can, Ui.PLAYER[p])
		_cans.append(can)
		var mist := Look.smoke(0.22, 24, 0.4, Color(Ui.PLAYER[p], 0.5))
		mist.emitting = false
		world.add_child(mist)
		_mist.append(mist)
	_guard = Look.add(world, "stehovani_pan", Vector3(AWAY, 0, 4.4), PI - 0.2, 1.4)
	_torch = Look.add(world, "sprejeri_baterka", Vector3(AWAY, 1.3, 4.0), PI, 1.1)
	_beam = spot(Vector3(6.4, 1.6, 4.2), Vector3(5, 2.5, 0), Color("fff0b8"), 0.0, 22.0)
	_beam.spot_range = 24.0
	lamp(Vector3(-3.4, 5.6, 3.6), Color("ffd9a0"), 2.6, 9.0)
	lamp(Vector3(3.4, 5.6, 3.6), Color("ffd9a0"), 2.6, 9.0)


## Průsvitná vrstva přes omítku, z je výška nad zdí a glow, jak moc svítí.
func _layer(map: Texture2D, z: float, glow: float) -> void:
	var quad := QuadMesh.new()
	quad.size = WALL
	var m := StandardMaterial3D.new()
	m.albedo_texture = map
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.6
	if glow > 0.0:
		m.emission_enabled = true
		m.emission_texture = map
		m.emission_energy_multiplier = glow
	quad.material = m
	var node := MeshInstance3D.new()
	node.mesh = quad
	node.position = Vector3(0, CORNER.y - WALL.y / 2.0, z)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(node)


## Křídový obrys šablony, uvnitř slabá výplň.
func _add_outline(kind: String) -> void:
	var w := SprayStencil.W * 2 * FINE
	var h := SprayStencil.H * FINE
	var hits := PackedByteArray()
	hits.resize(w * h)
	for y in h:
		for x in w:
			var at := SprayStencil.spot(0, Vector2(x + 0.5, y + 0.5) / FINE)
			hits[y * w + x] = int(SprayStencil.inside(kind, at.x, at.y))
	var image := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	for y in range(1, h - 1):
		for x in range(1, w - 1):
			var i := y * w + x
			if hits[i] != hits[i + 1] or hits[i] != hits[i + w] or hits[i] != hits[i - 1] or hits[i] != hits[i - w]:
				image.set_pixel(x, y, Color("241a38"))
			elif hits[i] == 1:
				image.set_pixel(x, y, Color(0.14, 0.1, 0.22, 0.16))
	_layer(ImageTexture.create_from_image(image), FACE + 0.01, 0.0)


func _update(view: Dictionary) -> void:
	if _view.is_empty():
		_add_outline(view.kind)
	_view = view
	title("")
	countdown(view.ready_in)
	clock(view.left if view.phase == "hra" else -1.0, view.total)
	for p in 2:
		corner(p, "%d %%" % roundi(view.done[p] * 100))
		_mist[p].emitting = view.cans[p].live
		if news("caught%d" % p, view.caught[p]):
			pop(Vector3(-3.6 if p == 0 else 3.6, 3.2, 1.6), "MÁM TĚ! −%d s" % roundi(Logic.PENALTY), Ui.ROSE, 0.42)
			pawns[p].hop()
			shake(0.7)
	_show_paint(view.paint)
	if news("patrol", view.patrol) and view.patrol == "varuje":
		pop(Vector3(3.6, 2.6, 2.4), "HLÍDAČ!", Ui.GOLD, 0.5)
	match view.phase:
		"pripravit":
			note("Levá půlka %s, pravá půlka %s. Stačí %d %% každé." % [_names[0], _names[1], roundi(Logic.NEED * 100)])
		"hra":
			if view.patrol == "sviti":
				note("Prsty pryč, svítí!", Ui.ROSE)
			elif view.patrol == "varuje":
				note("Jde hlídač, dostříkat a pustit!", Ui.GOLD)
			elif view.over > Logic.MOST_OVER * 0.6:
				note("Už je toho moc vedle!", Ui.ROSE)
			else:
				note("")
		_:
			note("")
			if not _over:
				_over = true
				var good: bool = view.done.min() >= Logic.NEED and view.over <= Logic.MOST_OVER
				present({success = good}, "Galerie na garáži!" if good else ("Víc vedle než v obrázku!" if view.over > Logic.MOST_OVER else "Nedostříkáno!"))


func _show_paint(paint: Array) -> void:
	if paint == _last_paint:
		return
	_last_paint = paint.duplicate()
	for p in 2:
		var tint: Color = Ui.PLAYER[p]
		for i in SprayStencil.W * SprayStencil.H:
			_paint.set_pixel(i % SprayStencil.W + p * SprayStencil.W, i / SprayStencil.W, Color(tint, [0.0, 0.22, 0.8, 0.92, 1.0][paint[p][i]]))
	_paint_map.update(_paint)


func _process(delta: float) -> void:
	super(delta)
	if _view.is_empty():
		return
	for p in 2:
		var can: Dictionary = _view.cans[p]
		var home := Vector3(-4.6 if p == 0 else 4.6, 1.9 + 0.05 * sin(_age * 3.0 + p), 1.9)
		var cell: Vector2 = can.at
		var hit := Vector3(CORNER.x + (cell.x + p * SprayStencil.W) / (SprayStencil.W * 2.0) * WALL.x, CORNER.y - cell.y / SprayStencil.H * WALL.y, FACE)
		var goal := hit + Vector3(0, -0.84, 0.8) if can.live else home
		_cans[p].position = _cans[p].position.lerp(goal, 1.0 - exp(-delta * 18.0))
		_cans[p].rotation.z = sin(_age * 30.0) * 0.06 if can.live else 0.0
		_mist[p].position = hit + Vector3(0, 0, 0.15)
	_patrol(delta)


func _patrol(delta: float) -> void:
	var calm: bool = _view.patrol == "klid" or _view.phase != "hra"
	var x := AWAY if calm else 0.9
	_guard.position.x = Smooth.num(_guard.position.x, x, 4.0, delta)
	_guard.position.y = absf(sin(_age * 9.0)) * 0.1 if absf(_guard.position.x - x) > 0.2 else 0.0
	_torch.position = _guard.position + Vector3(-0.75, 1.75, -0.5)
	var goal := Vector3(6.0, 1.0 + 0.4 * sin(_age * 5.0), 0)
	if _view.patrol == "sviti":
		goal = Vector3(4.6 * cos(_view.t * TAU), 2.6 + 0.7 * sin(_view.t * TAU * 2.0), 0)
	# Světlo začíná kus před baterkou, jinak by si ji samo zastínilo.
	_beam.position = _torch.position + _torch.position.direction_to(goal) * 0.6
	_beam.look_at(goal)
	_beam.light_energy = Smooth.num(_beam.light_energy, 0.0 if calm else (16.0 if _view.patrol == "sviti" else 6.0), 10.0, delta)
	_torch.look_at(goal, Vector3.UP, true)
