class_name VozikyLot
extends Node3D
## Parkoviště před hypermarketem Hyperdraho: svodidla, sloupky, dvě závory a pruh, kterým si auta krátí cestu.

const Logic := preload("res://minihry/voziky/logic.gd")
## Polovina průjezdu pro auto.
const GAP := 1.95
const PAINT := Color(1.5, 1.45, 1.4)
const YELLOW := Color(1.75, 1.25, 0.32)
const CARS := [
	[Vector3(-10.6, 0, -2.9), 1.5, Color("7a4fc4")], [Vector3(-10.7, 0, 0.2), 1.64, Color("e9e4da")], [Vector3(-10.5, 0, 3.4), 1.55, Color("4f9a4a")],
	[Vector3(10.6, 0, -2.8), -1.6, Color("e9e4da")], [Vector3(10.6, 0, 3.2), -1.5, Color("7a4fc4")],
]

var _arms: Array[Node3D] = []
var _strips: Array[MeshInstance3D] = []
var _open := 0.0


func _init() -> void:
	_ground()
	_rails()
	for at in Logic.POSTS:
		Look.add(self, "voziky_sloupek", Vector3(at.x, 0, at.y), at.x)
	for side: float in [-1.0, 1.0]:
		_gate(side)
		var strip := Shapes.add(self, Shapes.box(Vector3(0.16, 0.03, Logic.FIELD.y)), Ui.ROSE, Vector3(side * 1.15, 0.02, 0), Vector3.ZERO, 2.2)
		strip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		strip.visible = false
		_strips.append(strip)
	_around()


func _ground() -> void:
	Look.plate(self, "asfalt", Vector2(70, 50), 0.22, Color(0.56, 0.54, 0.72)).position.y = -0.03
	Look.plate(self, "asfalt", Logic.FIELD + Vector2(0.3, 0.3), 0.3, Color(0.74, 0.72, 0.92))
	var half := Logic.FIELD / 2.0
	# Parkovací stání podél delších stran.
	for side: float in [-1.0, 1.0]:
		for i in 5:
			for way: float in [-1.0, 1.0]:
				_line(Vector3(way * (2.15 + i * 1.36), 0.006, side * (half.y - 1.0)), Vector2(0.1, 1.8), PAINT)
		_line(Vector3(side * 1.15, 0.006, 0), Vector2(0.12, Logic.FIELD.y), YELLOW)
	for i in 9:
		var bar := _line(Vector3(0, 0.005, -half.y + 0.55 + i * 0.94), Vector2(0.2, 2.2), YELLOW)
		bar.rotation.y = 0.9
	var walk := Look.plate(self, "dlazba", Vector2(26, 3.0), 0.45, Color(0.98, 0.90, 0.92))
	walk.position = Vector3(0, 0.02, -6.7)


func _line(at: Vector3, size: Vector2, color: Color) -> MeshInstance3D:
	var line := Look.plate(self, "beton", size, 0.7, color)
	line.position = at
	line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return line


func _rails() -> void:
	var half := Logic.FIELD / 2.0
	var part := (half.x + 0.1 - GAP) / 3.0
	for side: float in [-1.0, 1.0]:
		for way: float in [-1.0, 1.0]:
			for i in 3:
				_rail(Vector3(way * (GAP + part * (i + 0.5)), 0, side * (half.y + 0.08)), 0.0 if side < 0.0 else PI, part / 2.0)
		for i in 4:
			_rail(Vector3(side * (half.x + 0.08), 0, (i - 1.5) * half.y / 2.0), -side * PI / 2.0, half.y / 4.0)


func _rail(at: Vector3, turn: float, long: float) -> void:
	Look.add(self, "voziky_svodidlo", at, turn).scale.x = long


func _gate(side: float) -> void:
	var at := Vector3(-GAP + 0.15, 0, side * (Logic.FIELD.y / 2.0 + 0.3))
	Look.add(self, "voziky_zavora", at)
	var arm := Look.add(self, "voziky_rameno", at + Vector3(0.0, 0.95, 0.32))
	_arms.append(arm)


func _around() -> void:
	Look.add(self, "voziky_hypermarket", Vector3(0, 0, -8.3))
	Look.add(self, "voziky_pristresek", Vector3(-9.9, 0, -6.6), 0.35)
	Look.add(self, "voziky_pristresek", Vector3(9.9, 0, -6.6), -0.35)
	for c: Array in CARS:
		var car := Look.add(self, "auto", c[0], c[1], 1.45)
		Look.tint(car, "lak_auto", c[2])
	for side: float in [-1.0, 1.0]:
		Look.add(self, "lampa", Vector3(side * 8.6, 0, -4.9), 0.0, 1.25)
		Look.add(self, "kvetinac", Vector3(side * 5.6, 0, -7.2), side, 1.3)


## warning > 0 bliká pruhem a zvedá závory, driving je drží nahoře.
func follow(warning: float, driving: bool, delta: float) -> void:
	_open = move_toward(_open, float(warning > 0.0 or driving), delta * 2.4)
	for arm in _arms:
		arm.rotation.z = smoothstep(0.0, 1.0, _open) * 1.35
	for strip in _strips:
		strip.visible = driving or (warning > 0.0 and fmod(warning, 0.34) < 0.2)
