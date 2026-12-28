class_name Estate
extends BoardMap
## Sídliště po půlnoci: od zastávky nočního autobusu po lešení až na střechu ke gauči.
## Divák je pořád na straně +Z, takže nápisy i obličeje jsou vždycky čitelné.

const EYE := Vector3(0, 2.75, 5.9)
## Mezi patry lešení kouká kamera níž, ať ji neruší podlaha nad hlavou.
const EYE_UNDER_DECK := Vector3(0, 1.95, 6.1)
const OVERVIEW_EYE := Vector3(0, 14.0, 26.0)
const OVERVIEW_AIM := Vector3(0, 4.7, 0)
const SWAY := 0.17

var _length: int
var _time := 0.0
var _markers: Array[Node3D] = []
var _stars: EstateStars


func _init(board: Board) -> void:
	_length = board.top()
	super(board)
	_stars = EstateStars.new(_pawns)
	add_child(_stars)
	var stands: Array[Vector3] = []
	for s in board.stands:
		stands.append(_stand_place(_points[s]))
	for i in board.fields.size():
		if board.fields[i] == "aktivita":
			_stars.add_star(_points[i], stands)


func _path(length: int) -> PackedVector3Array:
	return EstateGeometry.points(length)


func _outward(_p: Vector3) -> Vector3:
	return Vector3.BACK


func _beside(_p: Vector3) -> Vector3:
	return Vector3.RIGHT


## Figurka se natočí trochu po směru chůze, ale obličej zůstane vidět.
func _face(player: int, field: int) -> void:
	var s := EstateGeometry.total() * field / _length
	_pawns[player].rotation.y = 0.35 * signf(snappedf(EstateGeometry.heading(s).x, 0.3))


func _build_surroundings() -> void:
	Look.add_night(self, 0.0045)
	add_child(EstateGround.new(_decor))
	add_child(EstatePath.new(_length))


func _field(p: Vector3, kind: String) -> void:
	var node := Look.add(self, "pole_neon", p + Vector3(0, -0.055, 0))
	var color: Color = FIELD_COLORS[kind]
	if kind == "klid":
		color = Color("3f78e6")
	Look.paint(node, color, 0.55 if kind != "start" else 0.3)
	Look.tint(node, "krouzek", Color("ffc21f") if kind == "aktivita" else color.lightened(0.15), 2.1)


## Za políčkem, a když tam vede cesta nebo stojí zeď, tak vedle něj.
func _stand_place(p: Vector3) -> Vector3:
	var best := p + Vector3(0, 0, -1.12)
	var most := -1.0
	for offset: Vector3 in [Vector3(0, 0, -1.12), Vector3(1.45, 0, 0), Vector3(-1.45, 0, 0),
			Vector3(1.2, 0, -1.0), Vector3(-1.2, 0, -1.0), Vector3(1.9, 0, -1.3), Vector3(-1.9, 0, -1.3)]:
		var place := _down_to_deck(p + offset)
		var free := stand_room(place)
		if free >= 0.66:
			return place
		if free > most:
			most = free
			best = place
	return best


## Stánek u kraje schodů se postaví rovnou na podlahu lešení.
static func _down_to_deck(p: Vector3) -> Vector3:
	for y: float in [EstateGeometry.Y_DECK, EstateGeometry.Y_DECK2]:
		if p.y > y - 0.3 and p.y < y + 0.6 and p.x > EstateGeometry.DECK_LEFT + 0.4 and p.x < EstateGeometry.DECK_RIGHT - 0.4:
			return Vector3(p.x, y, p.z)
	return p


## Kolik místa zbývá mezi stánkem a cestou. Ve zdi paneláku a v plachtě na lešení není žádné.
static func stand_room(p: Vector3) -> float:
	if p.x < -6.2 and p.y > EstateGeometry.Y_DECK2 - 1.8 and p.y < EstateGeometry.Y_ROOF - 0.1 and p.z < EstateGeometry.Z_WALL + 0.9:
		return 0.0
	if p.y < EstateGeometry.Y_ROOF - 0.1 and p.y > EstateGeometry.Y_ARCADE + 0.1 and p.z - 0.27 < EstateGeometry.Z_WALL:
		return 0.0
	var best := 9.0
	var s := 0.0
	while s <= EstateGeometry.total():
		var q := EstateGeometry.at(s)
		if q.y - p.y > -1.7 and q.y - p.y < 1.75:
			var d := Vector2(maxf(absf(q.x - p.x) - 0.57, 0.0), maxf(absf(q.z - p.z) - 0.27, 0.0))
			best = minf(best, d.length())
		s += 0.1
	return best


func _build_stand(p: Vector3) -> void:
	super(p)
	var place := _stand_place(p)
	_stand_floor(place)


## Mimo zem a podlahu lešení dostane stánek vlastní plošinu.
func _stand_floor(p: Vector3) -> void:
	var on_ground := EstateGround.level(p) > p.y - 0.06
	var on_deck := false
	for y: float in [EstateGeometry.Y_DECK, EstateGeometry.Y_DECK2]:
		on_deck = on_deck or (absf(p.y - y) < 0.02 and p.x > EstateGeometry.DECK_LEFT and p.x < EstateGeometry.DECK_RIGHT)
	if on_ground or on_deck or p.y > EstateGeometry.Y_ROOF - 0.01:
		return
	var solid := p.y < EstateGeometry.Y_ARCADE
	var high := p.y - EstateGround.level(p) if solid else 0.08
	var slab := BoxMesh.new()
	slab.size = Vector3(1.6, high + 0.02, 0.95)
	var node := MeshInstance3D.new()
	node.mesh = slab
	node.material_override = Look.world_surface("beton" if solid else "drevo", 0.7, Color("b9aec2") if solid else Color("d9a468"))
	node.position = p + Vector3(0, -high / 2.0, 0)
	add_child(node)
	if solid:
		return
	# Nohy až na zem, nad jiným patrem jen krátké konzoly.
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color("8b90aa")
	steel.metallic = 0.5
	var legs := Tubes.new(steel)
	var foot := EstateGround.level(p) if p.y < EstateGeometry.Y_DECK and p.x > EstateGeometry.DECK_RIGHT else p.y - 0.45
	for x: float in [-0.7, 0.7]:
		for z: float in [-0.4, 0.4]:
			legs.add(p + Vector3(x, -0.05, z), Vector3(p.x + x, foot, p.z + z), 0.03)
	legs.finish()
	add_child(legs)


func _build_goal(p: Vector3) -> void:
	var couch := Look.add(self, "gauc", p + Vector3(-1.75, 0, -0.55), 0.32, 1.35)
	var l := _text("GAUČ", 72, Ui.GOLD)
	l.font = load("res://ui/pisma/Bungee-Regular.ttf")
	l.pixel_size = 0.0062
	l.position = Vector3(0, 1.05, 0.1)
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	couch.add_child(l)
	var lamp := OmniLight3D.new()
	lamp.light_color = Color("ffcf8a")
	lamp.light_energy = 2.4
	lamp.omni_range = 5.5
	lamp.position = p + Vector3(-0.8, 2.3, 0.6)
	add_child(lamp)


func _build_scenery() -> void:
	var tower := EstateTower.new(_points)
	add_child(tower)
	var stands: Array[Vector3] = []
	for node in get_children():
		if node.get_meta("decor", "") == "stanek":
			stands.append((node as Node3D).position)
	var yard := EstateYard.new(_points, stands, _decor)
	add_child(yard)
	add_child(EstateLife.new(tower.neons, yard.manholes))


# --- Figurky a kamera ---

func set_pawns(ids: Array[String], positions: Array[int]) -> void:
	super(ids, positions)
	_markers.clear()
	for i in _pawns.size():
		var tip := Shapes.add(_pawns[i], Shapes.cone(0.0, 0.26, 0.42), Ui.PLAYER[i], Vector3(0, 2.0, 0), Vector3.ZERO, 1.6)
		tip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tip.set_meta("glow", true)
		_markers.append(tip)


func _process(delta: float) -> void:
	_time += delta
	# V celkovém pohledu ukazuje na figurky šipka, zblízka by překážela.
	for i in _markers.size():
		_markers[i].visible = _follow < 0
		_markers[i].position.y = 2.0 + 0.12 * sin(_time * 4.0 + i * 1.5)
	super(delta)


func _place_camera() -> void:
	_camera.position = OVERVIEW_EYE
	_camera.look_at_from_position(OVERVIEW_EYE, OVERVIEW_AIM)
	# Přisvítí obličeje, měsíc na ně sám nestačí.
	var torch := OmniLight3D.new()
	torch.light_color = Color("ffe2c4")
	torch.light_energy = 1.3
	torch.light_specular = 0.1
	torch.omni_range = 9.0
	torch.omni_attenuation = 0.7
	_camera.add_child(torch)


func _view(_delta: float) -> Array[Vector3]:
	if _follow < 0:
		return [OVERVIEW_EYE.rotated(Vector3.UP, SWAY * sin(_time * 0.11)), OVERVIEW_AIM]
	return Estate.follow_view(_pawns[_follow].position)


## Kamera stojí pořád před figurkou na straně diváka.
static func follow_view(pawn_pos: Vector3) -> Array[Vector3]:
	var under := smoothstep(EstateGeometry.Y_ARCADE + 1.2, EstateGeometry.Y_DECK - 0.1, pawn_pos.y) \
			* smoothstep(EstateGeometry.Y_DECK + 0.9, EstateGeometry.Y_DECK + 0.1, pawn_pos.y)
	return [pawn_pos + EYE.lerp(EYE_UNDER_DECK, under), pawn_pos + Vector3(0, 0.75, 0)]
