class_name Blanket
extends MeshInstance3D
## Kostkovaná deka mezi dvěma konci. Každý snímek se přepočítá: povolená se prověsí, napnutá se zúží
## a po dopadu věci se promáčkne a zase vymrští.

const Logic := preload("res://minihry/deka/logic.gd")
const ACROSS := 26
const DEEP := 10
const HEIGHT := 1.12
const WHITE := Color("fff3df")

## 1 = drží ji v rukou, 0 = leží na zemi.
var lift := 1.0

var _mesh := ArrayMesh.new()
var _colors := [Color("d8293a"), Color("ec8f8a"), WHITE]
var _left := -1.4
var _right := 1.4
## Promáčknutí: kde, jak hluboko a jak rychle se vrací.
var _dent_at := 0.0
var _dent := 0.0
var _dent_speed := 0.0


func _init() -> void:
	mesh = _mesh
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.normal_enabled = true
	m.normal_texture = Look.texture("latka", "normal")
	m.normal_scale = 0.6
	m.roughness = 0.95
	material_override = m


func stretch(left: float, right: float) -> void:
	_left = left
	_right = right


## Něco dopadlo do deky v místě x.
func hit(x: float, power := 1.0) -> void:
	_dent_at = x
	_dent = 0.12
	_dent_speed = 5.5 * power


func _process(delta: float) -> void:
	_dent_speed += (-190.0 * _dent - 9.0 * _dent_speed) * delta
	_dent += _dent_speed * delta
	_rebuild()


## Výška látky v místě x. Používá ji i to, co v dece leží.
func height_at(x: float) -> float:
	var gap := _right - _left
	var t := clampf((x - _left) / gap, 0.0, 1.0)
	var y := HEIGHT - Logic.sag(gap + Logic.ARM * 2.0) * 4.0 * t * (1.0 - t)
	return maxf(0.05, y - _dent * exp(-pow((x - _dent_at) / 0.55, 2.0)) * 4.0 * t * (1.0 - t))


func _point(i: int, k: int) -> Vector3:
	var t := i / float(ACROSS)
	var x := lerpf(_left, _right, t)
	var side := k / float(DEEP) * 2.0 - 1.0
	var gap := _right - _left
	# Natažená látka je uprostřed užší, u rukou je nabraná.
	var width := 0.86 - 0.16 * sin(t * PI) * clampf((gap - Logic.CLOTH) / 1.4, 0.0, 1.0) - 0.28 * pow(absf(t * 2.0 - 1.0), 4.0)
	var y := height_at(x)
	# Volné okraje visí a prověšená látka se vlní.
	var loose := clampf((Logic.CLOTH - gap) / 1.4, 0.0, 1.0)
	y += -0.10 * side * side + sin(t * 19.0) * 0.05 * loose + sin(t * 40.0) * 0.012
	return Vector3(x, maxf(0.04, y * lift), side * width)


func _rebuild() -> void:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var uvs := PackedVector2Array()
	var grid: Array[PackedVector3Array] = []
	for i in ACROSS + 1:
		var row := PackedVector3Array()
		for k in DEEP + 1:
			row.append(_point(i, k))
		grid.append(row)
	for i in ACROSS:
		for k in DEEP:
			var color: Color = _colors[(i / 2) % 2 + (k / 2) % 2]
			for corner: Array in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
				var a: int = i + corner[0]
				var b: int = k + corner[1]
				points.append(grid[a][b])
				normals.append((grid[a][mini(b + 1, DEEP)] - grid[a][maxi(b - 1, 0)]).cross(
						grid[mini(a + 1, ACROSS)][b] - grid[maxi(a - 1, 0)][b]).normalized())
				colors.append(color)
				uvs.append(Vector2(a * 0.2, b * 0.2))
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = points
	data[Mesh.ARRAY_NORMAL] = normals
	data[Mesh.ARRAY_COLOR] = colors
	data[Mesh.ARRAY_TEX_UV] = uvs
	_mesh.clear_surfaces()
	_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)
