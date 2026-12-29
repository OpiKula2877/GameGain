extends Node3D
## Sklep ve scéně: podlaha, bedny, petardy, ohrožená místa, plameny a trubky. Všechno kreslí z pohledu,
## takže se postaví správně i uprostřed hry.

const Cellar := preload("res://minihry/petardy/cellar.gd")

const FIRE_SECONDS := 0.42
const FUSE := 2.0
const FALL_SECONDS := 0.35
const DROPS := {petarda = "petardy_svazek", dosah = "petardy_kanystr", boty = "petardy_bota"}
const FIRE := [Color(1.0, 0.26, 0.02), Color(1.0, 0.74, 0.12)]

## Bouchlo na políčku. Scéna k tomu přidá otřes.
signal boomed(at: Vector3)

var _tiles := PackedByteArray()
var _things := {}
var _bombs := {}
var _drops := {}
var _falls := {}
var _danger: MultiMesh
var _flames: Array[MultiMesh] = []
var _age := 0.0


static func place(cell: Vector2) -> Vector3:
	return Vector3(cell.x - (Cellar.SIZE.x - 1) / 2.0, 0, cell.y - (Cellar.SIZE.y - 1) / 2.0)


static func _cell(i: int) -> Vector2i:
	return Vector2i(i % Cellar.SIZE.x, i / Cellar.SIZE.x)


func _ready() -> void:
	_floor()
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	paint.albedo_texture = _frame_picture()
	var quad := PlaneMesh.new()
	quad.size = Vector2.ONE * 0.98
	quad.material = paint
	_danger = _many(quad)
	for color: Color in FIRE:
		var glow := StandardMaterial3D.new()
		glow.albedo_color = color
		glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		var ball := Shapes.ball(0.5)
		ball.material = glow
		_flames.append(_many(ball))


## Jedno políčko podlahy vedle druhého, střídají se dva odstíny.
func _floor() -> void:
	var slab := Shapes.box(Vector3(0.965, 0.12, 0.965))
	var stone := Look.world_surface("beton", 0.45)
	stone.vertex_color_use_as_albedo = true
	stone.vertex_color_is_srgb = true
	slab.material = stone
	var many := _many(slab)
	for i in many.instance_count:
		var c := _cell(i)
		many.set_instance_transform(i, Transform3D(Basis.IDENTITY, place(c) - Vector3(0, 0.06, 0)))
		many.set_instance_color(i, Color("bdb2d6") if (c.x + c.y) % 2 == 0 else Color("9c90bb"))


func _many(mesh: Mesh) -> MultiMesh:
	var m := MultiMesh.new()
	m.transform_format = MultiMesh.TRANSFORM_3D
	m.use_colors = true
	m.mesh = mesh
	m.instance_count = Cellar.SIZE.x * Cellar.SIZE.y
	var node := MultiMeshInstance3D.new()
	node.multimesh = m
	node.custom_aabb = AABB(Vector3(-8, -1, -6), Vector3(16, 4, 12))
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return m


## Výstražné políčko: plný okraj, uvnitř šikmé pruhy.
func _frame_picture() -> ImageTexture:
	var image := Image.create_empty(64, 64, true, Image.FORMAT_RGBA8)
	for y in 64:
		for x in 64:
			var edge := mini(mini(x, y), mini(63 - x, 63 - y))
			var alpha := 0.0 if edge < 3 else (1.0 if edge < 10 else (0.95 if (x + y) % 32 < 16 else 0.55))
			image.set_pixel(x, y, Color(1, 1, 1, alpha))
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)


func show_view(view: Dictionary, delta: float) -> void:
	_age += delta
	_show_tiles(view.tiles)
	_show_bombs(view.bombs)
	_show_drops(view.drops)
	_show_falls(view.falling)
	for i in _danger.instance_count:
		var c := _cell(i)
		_show_danger(i, view.danger.get(c, -1.0), view.falling.has(c))
		_show_fire(i, view.fire.get(c, {}))


# --- Bedny, zdi a trubky ---

func _show_tiles(tiles: PackedByteArray) -> void:
	if tiles == _tiles:
		return
	var first := _tiles.is_empty()
	for i in tiles.size():
		if not first and tiles[i] == _tiles[i]:
			continue
		var c := _cell(i)
		if _things.has(c):
			_things[c].queue_free()
			_things.erase(c)
		var at := place(c)
		if not first and tiles[i] == Cellar.PIPE:
			Look.burst(self, at + Vector3(0, 0.2, 0), [Color("b9b0c8"), Color("8a8199"), Color("c4603a")] as Array[Color], 34, 4.0, 0.13, false, 0.9)
		elif not first and _tiles[i] == Cellar.CRATE:
			Look.burst(self, at + Vector3(0, 0.4, 0), [Color("d08a42"), Color("8a5228"), Color("f0c070")] as Array[Color], 30, 5.0, 0.17, false, 1.0)
		var node := _thing(tiles[i], i)
		if node:
			node.position = at
			_things[c] = node
	_tiles = tiles.duplicate()


## Podoba políčka závisí jen na jeho pořadí, aby po návratu do hry vypadalo stejně.
func _thing(kind: int, i: int) -> Node3D:
	var turn := (i * 7 % 4) * PI / 2.0
	match kind:
		Cellar.PILLAR:
			# O něco nižší, ať je vidět, kdo stojí za ním.
			var pillar := Look.add(self, "petardy_pilir")
			pillar.scale.y = 0.72
			return pillar
		Cellar.LOCKER:
			return Look.add(self, "petardy_koje")
		Cellar.CRATE:
			return Look.add(self, "petardy_bedna" if i * 5 % 7 < 4 else "petardy_krabice", Vector3.ZERO, turn + (i * 3 % 5 - 2) * 0.03)
		Cellar.PIPE:
			return Look.add(self, "petardy_trubka", Vector3.ZERO, turn)
	return null


# --- Petardy a věci na zemi ---

func _show_bombs(bombs: Dictionary) -> void:
	for c: Vector2i in _bombs.keys():
		if not bombs.has(c):
			_bombs[c].queue_free()
			_bombs.erase(c)
			_boom(place(c))
	for c: Vector2i in bombs:
		if not _bombs.has(c):
			_bombs[c] = _bomb(c, bombs[c].owner)
		var node: Node3D = _bombs[c]
		# Čím blíž k ráně, tím rychleji pulzuje.
		var near: float = 1.0 - bombs[c].left / FUSE
		var beat := absf(sin(_age * (5.0 + 14.0 * near)))
		node.scale = Vector3(1.0 + 0.16 * beat * near, 1.0 + 0.1 * beat, 1.0 + 0.16 * beat * near) * 1.15
		var spark: Node3D = node.get_child(-1)
		spark.scale = Vector3.ONE * (0.7 + 0.6 * absf(sin(_age * 31.0 + c.x)))


func _bomb(cell: Vector2i, owner_id: int) -> Node3D:
	var node := Look.add(self, "petardy_petarda", place(cell))
	Look.paint(node, Ui.PLAYER[owner_id], 0.35)
	Shapes.add(node, Shapes.ball(0.075), Color("fff0a0"), Vector3(0.14, 0.66, 0), Vector3.ZERO, 5.0)
	return node


func _boom(at: Vector3) -> void:
	var flash := OmniLight3D.new()
	flash.light_color = Color("ffb050")
	flash.light_energy = 3.5
	flash.omni_range = 5.5
	flash.position = at + Vector3(0, 1.2, 0)
	add_child(flash)
	var t := flash.create_tween()
	t.tween_property(flash, "light_energy", 0.0, 0.45)
	t.tween_callback(flash.queue_free)
	Look.burst(self, at + Vector3(0, 0.4, 0), [Color("ff5a2a"), Color("ffd35e"), Color("ffffff"), Color("d8203a")] as Array[Color], 40, 6.5, 0.12, false, 0.9)
	boomed.emit(at)


func _show_drops(drops: Dictionary) -> void:
	for c: Vector2i in _drops.keys():
		if not drops.has(c):
			_drops[c].queue_free()
			_drops.erase(c)
	for c: Vector2i in drops:
		if not _drops.has(c):
			_drops[c] = _drop(c, drops[c])
		var thing: Node3D = _drops[c].get_child(-1)
		thing.position.y = 0.2 + 0.09 * sin(_age * 3.4 + c.x)
		thing.rotation.y = sin(_age * 1.6 + c.y) * 0.6


func _drop(cell: Vector2i, kind: String) -> Node3D:
	var node := Node3D.new()
	node.position = place(cell)
	add_child(node)
	Shapes.add(node, Shapes.cone(0.42, 0.42, 0.03), Ui.LEAF, Vector3(0, 0.02, 0), Vector3.ZERO, 0.25)
	Look.add(node, DROPS[kind], Vector3.ZERO, 0.0, 1.25)
	return node


# --- Ohrožení, plameny a strop ---

func _show_danger(i: int, left: float, under_pipe: bool) -> void:
	if left < 0.0 and not under_pipe:
		_danger.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
		return
	_danger.set_instance_transform(i, Transform3D(Basis.IDENTITY, place(_cell(i)) + Vector3(0, 0.012, 0)))
	if left < 0.0:
		_danger.set_instance_color(i, Color(1.0, 0.72, 0.0, 0.75 + 0.25 * sin(_age * 16.0)))
		return
	var near := clampf(1.0 - left / FUSE, 0.0, 1.0)
	var beat := 0.5 + 0.5 * sin(_age * (6.0 + 16.0 * near))
	_danger.set_instance_color(i, Color(lerpf(0.72, 1.0, near * beat), 0.3 * near * beat, 0.06, 0.72 + 0.28 * near * beat))


func _show_fire(i: int, fire: Dictionary) -> void:
	for layer in 2:
		if fire.is_empty():
			_flames[layer].set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
			continue
		var gone: float = 1.0 - fire.left / FIRE_SECONDS
		var size := minf(1.0, 0.55 + gone * 6.0) * (1.0 - smoothstep(0.45, 1.0, gone))
		size *= 1.0 + 0.1 * sin(_age * 60.0 + i)
		var way: Vector2i = fire.way
		# V kříži se plamen táhne po ose, uprostřed je koule.
		var shape := Vector3(1.0, 0.95, 1.0) if way == Vector2i.ZERO else (Vector3(1.55, 0.72, 0.74) if way.x != 0 else Vector3(0.74, 0.72, 1.55))
		if layer == 1:
			shape *= Vector3(1.0 if way.x != 0 else 0.6, 0.68, 1.0 if way.y != 0 else 0.6)
		var at := place(_cell(i)) + Vector3(0, 0.34 + (0.24 if layer == 1 else 0.0), 0.0)
		_flames[layer].set_instance_transform(i, Transform3D(Basis.from_scale((shape * size).max(Vector3.ONE * 0.001)), at))


func _show_falls(falling: Dictionary) -> void:
	for c: Vector2i in _falls.keys():
		if not falling.has(c):
			_falls[c].queue_free()
			_falls.erase(c)
	for c: Vector2i in falling:
		if falling[c] > FALL_SECONDS:
			continue
		if not _falls.has(c):
			_falls[c] = Look.add(self, "petardy_trubka", place(c), ((c.y * Cellar.SIZE.x + c.x) * 7 % 4) * PI / 2.0)
		_falls[c].position.y = 9.0 * falling[c] / FALL_SECONDS
