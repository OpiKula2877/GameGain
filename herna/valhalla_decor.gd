class_name ValhallaDecor
extends Node3D
## Co na schodišti stojí a visí: pochodně, runové kameny, sochy, vlajky, štíty, skály a mraky.

const TORCH := 0.78
const SHIELDS: Array[Color] = [Color("c8323a"), Color("1f9e98"), Color("e0a52c"), Color("4f9a3c"), Color("d9d2c0")]

## Plameny pochodní a jejich světla, hýbe s nimi ValhallaLife.
var flames: Array[Node3D] = []
var lights: Array[OmniLight3D] = []
var clouds: Array[Node3D] = []
var ship: Node3D

var _random: RandomNumberGenerator


## taken = políčka, vedle kterých stojí stánek, stands = kde přesně stojí.
func _init(length: int, taken: Array[int], stands: Array[Vector3], random: RandomNumberGenerator) -> void:
	_random = random
	_along_the_path(length, taken)
	_shields(stands)
	_statues()
	_banners()
	_rocks()
	_clouds()
	ship = Look.add(self, "valhala_drakkar", Vector3(20.8, ValhallaSky.WATER - 0.2, 4.6), PI + 0.3, 1.3)


## Kolik zbývá do konce ramene. U zatáčky by věc na okraji zakrývala figurku na dalším rameni.
static func room_ahead(s: float) -> float:
	var part := ValhallaGeometry.part(s)
	return part[2] - s if part[0] == "rameno" else 9.0


static func side_spot(s: float) -> Vector3:
	return ValhallaGeometry.at(s) + ValhallaGeometry.ledge(s) * 1.46


## Za políčky se střídají pochodně a runové kameny.
func _along_the_path(length: int, taken: Array[int]) -> void:
	var spots := ValhallaGeometry.spots(length)
	var last := -9.0
	var count := 0
	for i in range(1, length):
		var s := spots[i]
		var part := ValhallaGeometry.part(s)
		if taken.has(i) or s - last < 3.1 or part[0] in ["molo", "vzhuru", "podesta"] or room_ahead(s) < 2.4 or not _behind(s):
			continue
		last = s
		var at := side_spot(s) + Vector3(0, ValhallaStairs.LIFT, 0)
		if count % 3 == 2:
			Look.add(self, "valhala_runa", at, _random.randf_range(-0.15, 0.15), 0.82)
		else:
			torch(at, TORCH)
		count += 1
	for x: float in [-1.0, 1.0]:
		for z: float in [-7.9, -13.0]:
			torch(Vector3(x * (ValhallaStairs.GRAND + 0.15), _grand_height(z) + 0.32, z), 0.9)
		torch(Vector3(ValhallaGeometry.PIER_LEFT + 0.25, 0.05, ValhallaGeometry.Z_FIRST + x * 0.78), 0.7)


## V první půlce zatáčky by věc stála před figurkou.
static func _behind(s: float) -> bool:
	return ValhallaGeometry.ledge(s).z < 0.1


static func _grand_height(z: float) -> float:
	var t := inverse_lerp(ValhallaGeometry.row_z(4) - ValhallaGeometry.TURN, ValhallaGeometry.Z_TOP + 0.7, z)
	return lerpf(ValhallaGeometry.Y_LANDING, ValhallaGeometry.Y_TOP, clampf(t, 0.0, 1.0)) + 0.2


func torch(at: Vector3, size: float) -> void:
	var node := Look.add(self, "valhala_pochoden", at, _random.randf() * TAU, size)
	Look.shadowless(node)
	node.find_child("drik", true, false).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	for part in ["plamen", "jadro"]:
		flames.append(node.find_child(part, true, false))
	var lamp := OmniLight3D.new()
	lamp.light_color = Color("ff9440")
	lamp.light_energy = 2.0
	lamp.light_specular = 0.2
	lamp.omni_range = 4.2
	lamp.position = Vector3(0, 2.0, 0)
	node.add_child(lamp)
	lights.append(lamp)


## Štíty na stěnách mezi rameny, jen kde je stěna dost vysoká.
func _shields(stands: Array[Vector3]) -> void:
	var n := 0
	for row in ValhallaGeometry.FLIGHTS.size():
		var x := -7.4 + 0.9 * (row % 2)
		while x < 8.0:
			var low := _row_height(row, x)
			var high := _row_height(row + 1, x)
			var at := Vector3(x, low + minf((high - low) * 0.55, 1.9), ValhallaGeometry.row_z(row + 1) + ValhallaStairs.HALF)
			var free := stands.all(func(s: Vector3) -> bool: return absf(s.x - x) > 1.6 or absf(s.z - at.z) > 1.5 or absf(s.y - at.y) > 2.6)
			if low > -1.0 and high - low > 1.75 and free:
				var node := Look.add(self, "valhala_pole", at, 0.0, 1.05)
				node.rotation = Vector3(PI / 2, 0, 0)
				node.set_meta("decor", "stit")
				Look.shadowless(node)
				Look.paint(node, SHIELDS[n % SHIELDS.size()], 0.04)
				Look.tint(node, "krouzek", Color("ffe9b0"))
				n += 1
			x += 2.35


## Výška ramene v daném x, mimo rameno −9.
static func _row_height(row: int, x: float) -> float:
	var k := -1
	for part in ValhallaGeometry.parts():
		if part[0] != "rameno":
			continue
		k += 1
		if k != row:
			continue
		var a := ValhallaGeometry.at(part[1])
		var b := ValhallaGeometry.at(part[2])
		if x > minf(a.x, b.x) + 0.8 and x < maxf(a.x, b.x) - 0.8:
			return lerpf(a.y, b.y, inverse_lerp(a.x, b.x, x))
	return -9.0


func _statues() -> void:
	for s: Array in [[5.5, 8.7, -8.6, -0.25, 0.92], [-5.5, 8.7, -9.2, 0.25, 0.92], [15.6, 1.4, 3.4, -0.45, 1.05], [-15.2, 3.4, 0.0, 0.45, 1.05]]:
		var base := Vector3(s[0], s[1], s[2])
		_pillar(base, 1.5 * s[4])
		var statue := Look.add(self, "valhala_socha", base, s[3], s[4])
		var smoke := Look.smoke(0.34, 10, 3.0, Color(0.85, 0.95, 0.92, 0.3))
		smoke.position = Vector3(0.38, 2.5, 1.12)
		statue.add_child(smoke)


## Osmihranný pilíř z moře pod sochu.
func _pillar(top: Vector3, r: float) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = r
	mesh.bottom_radius = r * 1.12
	mesh.height = top.y - ValhallaStairs.SEA
	mesh.radial_segments = 8
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = Look.world_surface("cihly", 0.27, Color("7387a6"))
	node.position = Vector3(top.x, (top.y + ValhallaStairs.SEA) / 2.0, top.z)
	node.rotation.y = PI / 8
	add_child(node)


func _banners() -> void:
	var y := ValhallaGeometry.Y_TOP + ValhallaStairs.LIFT
	for b: Array in [[-4.9, y, -14.5, 0.12, 1.0, "b3242e"], [4.9, y, -14.5, -0.12, 1.0, "b3242e"],
			[-9.6, 0.0, 4.75, 0.2, 0.85, "15807c"]]:
		Look.paint(Look.add(self, "valhala_vlajka", Vector3(b[0], b[1], b[2]), b[3], b[4]), Color(b[5]), 0.05)


## Skály, ze kterých schodiště vyrůstá.
func _rocks() -> void:
	for r: Array in [[14.6, -1.6, -2.8, 2.3, 0.3], [10.6, 0.6, -6.4, 2.6, 1.4], [8.2, 4.0, -10.4, 2.5, 2.6], [9.6, 6.4, -15.0, 2.4, 4.0],
			[-15.4, 0.2, -6.2, 2.5, 5.2], [-10.2, 3.6, -8.6, 2.6, 0.9], [-9.4, 6.6, -14.2, 2.5, 3.3], [0.0, 5.0, -24.5, 4.2, 1.9],
			[-18.4, -2.2, 0.8, 1.3, 2.0], [12.6, -2.4, 9.4, 0.7, 0.8], [13.8, -2.4, 11.0, 0.5, 2.8],
			[4.4, -2.5, 10.4, 0.5, 1.1], [-4.6, -2.5, 11.2, 0.42, 3.9]]:
		var rock := Look.add(self, "valhala_skala", Vector3(r[0], r[1], r[2]), r[4], r[3])
		rock.scale.y *= 1.25


## Mraky lemují schodiště po stranách a za ním. Před rameny nejsou, tam lítá kamera.
func _clouds() -> void:
	for c: Array in [[-19.8, 2.2, 1.4, 1.5], [19.4, 3.8, -1.2, 1.7], [-16.4, 6.6, -5.4, 1.6], [14.6, 8.2, -7.4, 1.5], [-12.8, 10.6, -13.0, 1.7],
			[13.0, 11.4, -15.4, 1.8], [-7.6, 10.4, -20.5, 1.7], [7.8, 10.4, -21.0, 1.7], [0.4, 10.2, -25.5, 2.4], [-22.5, 8.0, -14.0, 2.4],
			[23.0, 9.4, -17.0, 2.5], [-20.5, -0.8, 6.6, 1.4], [-19.0, 14.5, -26.0, 2.2], [20.0, 16.0, -28.0, 2.0]]:
		var cloud := Look.add(self, "valhala_mrak", Vector3(c[0], c[1], c[2]), _random.randf_range(-0.4, 0.4), c[3])
		clouds.append(Look.shadowless(cloud))
