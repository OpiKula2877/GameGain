class_name BeatenCarpet
extends Node3D
## Klepadlo s kobercem jednoho hráče: fleky, kruh, plácačka a prach.

const ROD := 3.9
const RING := 1.62
const TOP := 3.55
const FACE := 0.2
const DUST: Array[Color] = [Color("cdbfa6"), Color("a99a86"), Color("e6dcc6")]
const SPOTS: Array[Color] = [Color("5c4a30"), Color("6d7a35"), Color("7a4a68")]

var _side: float
var _cloth: Node3D
var _beater: Node3D
var _ring: MeshInstance3D
var _spots := {}
var _swing := 0.0
var _shake := 0.0
var _age := 0.0


## side -1 vlevo, 1 vpravo. Hráč s plácačkou stojí na vnější straně.
func _init(player: int) -> void:
	_side = -1.0 if player == 0 else 1.0
	Look.add(self, "klepadlo_ram")
	_cloth = Look.add(self, "klepadlo_koberec", Vector3(0, ROD, 0))
	Look.paint(_cloth, Ui.PLAYER[player])
	var torus := TorusMesh.new()
	torus.inner_radius = 0.33
	torus.outer_radius = 0.41
	_ring = Shapes.add(_cloth, torus, Ui.CREAM, Vector3(0, RING - ROD, FACE), Vector3(PI / 2.0, 0, 0), 1.4)
	_beater = Look.add(self, "klepadlo_placacka", Vector3(_side * 1.62, 1.35, 0.75))
	Look.paint(_beater, Ui.PLAYER[player])


## Fleky podle času: v kruhu jsou přesně na dobu.
func show_beats(beats: Array, done: Dictionary, time: float, ahead: float) -> void:
	var alive := {}
	for b: Dictionary in beats:
		var hit: bool = done.get(b.n, 0) > 0
		if hit:
			continue
		alive[b.n] = true
		if not _spots.has(b.n):
			var spot := Shapes.add(_cloth, Shapes.ball(0.27), SPOTS[b.n % 3], Vector3.ZERO, Vector3(0, 0, b.n * 1.7))
			spot.scale = Vector3(1.0, 0.86, 0.22)
			for i in 3:
				Shapes.add(spot, Shapes.ball(0.11), SPOTS[b.n % 3], Vector3(cos(i * 2.1), sin(i * 2.1), 0) * 0.26)
			_spots[b.n] = spot
		var t: float = (b.at - time) / ahead
		var spot: MeshInstance3D = _spots[b.n]
		spot.position = Vector3(0, RING - ROD + (TOP - RING) * t, FACE - 0.02)
		# Co hráč minul, sjede pod kruh a vybledne.
		var gone := clampf(-(b.at - time) / 0.5, 0.0, 1.0)
		spot.scale = Vector3(1.0, 0.86, 0.22) * minf(1.0, (1.0 - t) * 8.0 + 0.05) * (1.0 - gone * 0.8)
	for n: int in _spots.keys():
		if not alive.has(n):
			_spots[n].queue_free()
			_spots.erase(n)


func beat(grade: int) -> void:
	_swing = 1.0
	_shake = maxf(_shake, [0.35, 0.6, 1.0, 0.25][grade])
	if grade > 0:
		Look.burst(self, Vector3(0, RING, 0.35), DUST, 26 + 40 * (grade - 1), 1.8 + grade, 0.12, false, 0.9)
	var m := _ring.material_override as StandardMaterial3D
	var color: Color = [Ui.ROSE, Ui.GOLD, Ui.LEAF, Ui.ROSE][grade]
	m.albedo_color = color
	m.emission = color


func _process(delta: float) -> void:
	_age += delta
	_swing = maxf(0.0, _swing - delta * 5.0)
	_shake = maxf(0.0, _shake - delta * 2.4)
	_cloth.rotation.x = 0.10 * _shake * sin(_age * 24.0) + 0.012 * sin(_age * 1.3)
	# Rána: plácačka z nápřahu plácne do kruhu a vrátí se.
	var hit := sin(PI * clampf(_swing, 0.0, 1.0)) if _swing < 0.5 else 1.0
	_beater.rotation = Vector3(-0.35 * hit + 0.3 * (1.0 - hit), 0, _side * lerpf(0.25, 1.35, hit))
	_ring.scale = Vector3.ONE * (1.0 + 0.25 * _swing)
	var m := _ring.material_override as StandardMaterial3D
	m.albedo_color = m.albedo_color.lerp(Ui.CREAM, 1.0 - exp(-delta * 4.0))
	m.emission = m.albedo_color
