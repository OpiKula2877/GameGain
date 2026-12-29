class_name SlotReel
extends Node3D
## Jeden válec automatu: šestiboký buben, na každé stěně symbol. Místo 0 kouká dopředu, další přijíždí shora.

const PICTURES := ["vec_kapr", "vec_houba", "vec_konopi", "vec_krava", "vec_zuby", "vec_koruna"]
const FACE := 0.66
const WIDTH := 0.54

var _at := 0.0
var _papers: Array[StandardMaterial3D] = []


func fill(strip: Array) -> void:
	var sides := strip.size()
	var reach := FACE / 2.0 / tan(PI / sides)
	for i in sides:
		var side := Node3D.new()
		side.rotation.x = -TAU * i / sides
		add_child(side)
		var paper := Shapes.add(side, Shapes.box(Vector3(WIDTH, FACE - 0.03, 0.04)), Color("a89c86"), Vector3(0, 0, reach))
		_papers.append(paper.material_override)
		var quad := QuadMesh.new()
		quad.size = Vector2.ONE * WIDTH * 0.96
		var picture := Shapes.add(side, quad, Color.WHITE, Vector3(0, 0, reach + 0.025))
		var m := picture.material_override as StandardMaterial3D
		m.albedo_texture = load("res://ui/obrazky/%s.webp" % PICTURES[strip[i]])
		m.albedo_color = Color(0.8, 0.8, 0.8)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.alpha_scissor_threshold = 0.4


## Točí se podle logiky, po zastavení rychle dojede na symbol.
func turn(to: float, stopped: bool, delta: float) -> void:
	var sides := float(_papers.size())
	var way := fposmod(to - _at, sides)
	if way > sides - 0.5:
		way -= sides
	_at = fposmod(_at + way * (1.0 - exp(-22.0 * delta)) if stopped else to, sides)
	rotation.x = TAU * _at / sides


## Rozsvítí papír pod symbolem, který vyhrál.
func light(face: int, color: Color, power: float) -> void:
	for i in _papers.size():
		_papers[i].emission_enabled = i == face and power > 0.0
		_papers[i].emission = color
		_papers[i].emission_energy_multiplier = power
