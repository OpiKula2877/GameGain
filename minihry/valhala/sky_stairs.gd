class_name SkyStairs
extends Node3D
## Dva pruhy létajících schodů od moře k bráně a všechno kolem nich. Schody a mraky jsou
## v MultiMesh, takže jich smí být hodně.

const COUNT := 80
const PER_FLOOR := 8
const RISE := 0.18
const RUN := 0.6
const LANE := 1.4
const SHIFT := 0.38
const STEP := 0.74
const TOP := Vector3(0, COUNT * RISE, -COUNT * RUN)
## Kde stojí brána a kam doběhne vítěz.
const GATE := TOP + Vector3(0, 0, -5.4)
const WINNER := TOP + Vector3(0, 0, -2.7)

var _flames: Array[Node3D] = []
var _clouds: Node3D
var _time := 0.0


func _init(random: RandomNumberGenerator) -> void:
	_block(Rect2(-4.2, -0.42, 8.4, 3.0), 0.0, ValhallaSky.WATER - 0.6)
	_block(Rect2(-5.5, TOP.z - 11.0, 11.0, 11.3), TOP.y, TOP.y - 3.2)
	var bottom := Look.add(self, "valhala_skala", Vector3(0, TOP.y - 6.6, TOP.z - 5.4), 0.6, 3.1)
	bottom.scale.z = 2.6
	for x: float in [-1.0, 1.0]:
		_torch(Vector3(x * 3.7, 0, 0.1), 0.95)
		_torch(Vector3(x * 3.9, TOP.y, GATE.z + 1.4), 1.0)
		Look.paint(Look.add(self, "valhala_vlajka", Vector3(x * 4.7, TOP.y, GATE.z + 0.3), -x * 0.12), Color("b3242e"), 0.05)
	Look.add(self, "valhala_drakkar", Vector3(-8.2, ValhallaSky.WATER - 0.2, -3.2), 0.5, 1.1)
	for floor in range(1, COUNT / PER_FLOOR):
		var side := -1.0 if floor % 2 == 1 else 1.0
		var at := Vector3(side * (LANE + 1.45), floor * PER_FLOOR * RISE, -floor * PER_FLOOR * RUN)
		_torch(at, 0.8)
		if floor % 3 == 2:
			_statue(at + Vector3(side * 3.4, -0.9, -1.6), -side * 0.55)
	_cloud_banks(random)


# --- Kde se stojí ---

## Místo po zdolání k schodů. 0 je na zemi, COUNT už na nádvoří u brány.
static func place(player: int, steps: String, k: int) -> Vector3:
	var lane := LANE * (-1.0 if player == 0 else 1.0)
	if k <= 0:
		return Vector3(lane, 0, 0.7)
	if k >= COUNT:
		return Vector3(lane * 0.7, TOP.y, TOP.z - 0.4)
	return Vector3(lane + side_at(steps, k) * SHIFT * (0.5 if k % PER_FLOOR == 0 else 1.0), k * RISE, -k * RUN)


## Na které straně pruhu je schod: -1 vlevo, 1 vpravo.
static func side_at(steps: String, k: int) -> float:
	return 0.0 if k <= 0 or k >= COUNT else (-1.0 if steps[k - 1] == "L" else 1.0)


## Totéž mezi schody, s obloučkem na každý krok.
static func between(player: int, steps: String, climbed: float) -> Vector3:
	var k := floori(climbed)
	var part := climbed - k
	if part < 0.001:
		return place(player, steps, k)
	return place(player, steps, k).lerp(place(player, steps, k + 1), part) + Vector3(0, 0.2 * sin(part * PI), 0)


# --- Stavba ---

func lay(steps: String) -> void:
	for p in 2:
		var spots: Array[Transform3D] = []
		for k in range(1, COUNT):
			var size := Vector3(STEP * 1.5, STEP, STEP * 1.2) if k % PER_FLOOR == 0 else Vector3.ONE * STEP
			spots.append(Transform3D(Basis.from_scale(size), place(p, steps, k)))
		var model := Look.model("valhala_schod")
		Look.paint(model, Ui.PLAYER[p], 1.1)
		_multiply(model, spots, self)


## Stejný model na mnoha místech naráz. Předlohu po použití uvolní.
static func _multiply(model: Node3D, spots: Array[Transform3D], parent: Node3D) -> void:
	for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var own: Mesh = part.mesh.duplicate()
		for i in own.get_surface_count():
			own.surface_set_material(i, part.get_active_material(i))
		var inside := part.transform
		var above := part.get_parent()
		while above != model and above is Node3D:
			inside = (above as Node3D).transform * inside
			above = above.get_parent()
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.mesh = own
		many.instance_count = spots.size()
		for i in spots.size():
			many.set_instance_transform(i, spots[i] * inside)
		var node := MultiMeshInstance3D.new()
		node.multimesh = many
		parent.add_child(node)
	model.free()


func _block(area: Rect2, top: float, bottom: float) -> void:
	var middle := area.get_center()
	var floor := Look.plate(self, "dlazba", area.size, 0.36, Color("b4c4dc"))
	floor.position = Vector3(middle.x, top, middle.y)
	var box := MeshInstance3D.new()
	box.mesh = Shapes.box(Vector3(area.size.x, top - bottom - 0.02, area.size.y))
	box.material_override = Look.world_surface("cihly", 0.27, Color("7387a6"))
	box.position = Vector3(middle.x, (top + bottom) / 2.0 - 0.01, middle.y)
	add_child(box)


func _torch(at: Vector3, size: float) -> void:
	var node := Look.shadowless(Look.add(self, "valhala_pochoden", at, 0.0, size))
	for part in ["plamen", "jadro"]:
		_flames.append(node.find_child(part, true, false))
	if at.y > 0.0 and at.y < TOP.y:
		_multiply(Look.model("valhala_schod"), [Transform3D(Basis.from_scale(Vector3.ONE * 0.5), at)] as Array[Transform3D], self)
	var lamp := OmniLight3D.new()
	lamp.light_color = Color("ff9440")
	lamp.light_energy = 2.2
	lamp.light_specular = 0.2
	lamp.omni_range = 4.6
	lamp.position = at + Vector3(0, 2.0 * size, 0)
	add_child(lamp)


func _statue(at: Vector3, turn: float) -> void:
	Look.add(self, "valhala_skala", at + Vector3(0, -2.6, 0), at.z, 1.25)
	Look.add(self, "valhala_socha", at, turn, 0.95)


## Mraky po stranách a pod schody. Před kamerou uprostřed žádný není.
func _cloud_banks(random: RandomNumberGenerator) -> void:
	_clouds = Node3D.new()
	add_child(_clouds)
	var spots: Array[Transform3D] = []
	for i in 34:
		var side := -1.0 if i % 2 == 0 else 1.0
		var along := i / 33.0
		var low := i % 3 == 0
		var at := Vector3(side * (random.randf_range(1.0, 4.0) if low else random.randf_range(6.4, 11.0)),
				along * TOP.y + (-3.6 if low else random.randf_range(-1.8, 1.6)), 1.0 + along * (TOP.z - 6.0))
		var size := random.randf_range(0.9, 1.7)
		spots.append(Transform3D(Basis(Vector3.UP, random.randf_range(-0.4, 0.4)).scaled(Vector3.ONE * size), at))
	_multiply(Look.model("valhala_mrak"), spots, _clouds)
	Look.shadowless(_clouds)


func _process(delta: float) -> void:
	_time += delta
	_clouds.position = Vector3(0.5 * sin(_time * 0.2), 0.15 * sin(_time * 0.37), 0)
	for i in _flames.size():
		ValhallaLife.sway_flame(_flames[i], _time * 9.0 + i * 1.7)
