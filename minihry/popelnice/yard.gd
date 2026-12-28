class_name PopelniceYard
extends Node3D
## Vnitroblok pod sodíkovými lampami. Uprostřed asfalt, po kterém jezdí kontejner, kolem trávník a poklady.

const FAR_Z := -19.5
## [model, x, z, natočení, velikost]
const THINGS := [
	["klepadlo", -10.2, -5.6, 0.5, 1.2], ["pradlo", 10.4, -6.2, -0.5, 1.15],
	["piskoviste", -10.4, -11.4, 0.3, 1.1], ["prolezacka", 10.8, -11.8, -0.4, 1.1],
	["houpacka", -6.4, -16.2, 0.2, 1.1], ["trafacka", 13.6, -16.4, -0.3, 1.0],
	["auto", 3.6, -16.4, 1.35, 1.0], ["garaz", -13.6, -16.0, 0.4, 1.0],
	["strom", -8.2, -14.6, 0.0, 1.0], ["strom", 8.6, -15.6, 2.0, 1.1], ["ker", -7.9, -7.8, 0.0, 1.2],
	["ker", 8.0, -9.4, 1.0, 1.2], ["ker", -7.6, -3.2, 2.0, 1.1], ["ker", 7.7, -3.0, 0.6, 1.2],
	["kocka", -7.4, -9.6, 1.2, 1.3], ["trpaslik", 7.9, -7.4, -0.8, 1.2]]
const CHALK := Color("e8dcc0")


func _init() -> void:
	var lawn := Look.plate(self, "trava", Vector2(70, 50), 0.45, Color(0.70, 0.92, 0.50))
	lawn.position = Vector3(0, -0.02, -14)
	var court := Look.plate(self, "asfalt", Vector2(13.8, 12.6), 0.3, Color(0.62, 0.58, 0.58))
	court.position = Vector3(0, 0.0, -8.9)
	for x: float in [-6.95, 6.95]:
		_box(Vector3(0.22, 0.16, 12.9), Vector3(x, 0.06, -8.9), Color("a8917c"))
	for z: float in [-15.25, -2.55]:
		_box(Vector3(14.1, 0.16, 0.22), Vector3(0, 0.06, z), Color("a8917c"))
	_hopscotch()
	Look.add(self, "popelnice_dum", Vector3(0, 0, FAR_Z))
	for side: float in [-1.0, 1.0]:
		Look.add(self, "popelnice_dum", Vector3(side * 16.4, 0, FAR_Z - 0.6))
	for t: Array in THINGS:
		Look.add(self, t[0], Vector3(t[1], 0, t[2]), t[3], t[4])


## Skákací panák křídou, aby asfalt nebyl prázdný.
func _hopscotch() -> void:
	var rows := [[0.0], [0.0], [-0.42, 0.42], [0.0], [-0.42, 0.42]]
	for i in rows.size():
		for x: float in rows[i]:
			for k: float in [-0.4, 0.4]:
				_box(Vector3(0.05, 0.01, 0.8), Vector3(-4.6 + x + k, 0.012, -5.0 - i * 0.8), CHALK)
				_box(Vector3(0.8, 0.01, 0.05), Vector3(-4.6 + x, 0.012, -5.0 - i * 0.8 + k), CHALK)


func _box(size: Vector3, at: Vector3, tint: Color) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	Shapes.add(self, mesh, tint, at).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
