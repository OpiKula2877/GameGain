class_name LiftHouse
extends Node3D
## Panelák v řezu: třináct pater, uprostřed šachta a v pokojích sousedi a věci, které v bytě nemají co dělat.

const FLOOR := 3.0
const FLOORS := 13
const ROOM := 3.3
const WALLS: Array[Color] = [Color("c9a24e"), Color("5f9d8c"), Color("c26a5a"), Color("7a78bf"), Color("9aa84e"), Color("c77ba0")]
## [model, výška, natočení]
const TENANTS := [["stehovani_pan", 1.9, 0.3], ["krava", 1.7, 0.8], ["kapr_vana", 1.1, 0.0], ["zachod_mama", 1.9, -0.3], ["ufo_talir", 1.0, 0.0],
		["koulovacka_snehulak", 2.0, 0.2], ["stehovani_pani", 1.9, 0.3], ["pracka", 1.5, 0.3], ["trpaslik", 1.6, -0.3], ["plamenak_krk", 1.8, 0.6],
		["ufo_sedlak", 1.9, 0.3], ["zachod_misa", 1.2, 0.5], ["raketa", 2.2, 0.0], ["kocour_televize", 1.5, 0.4], ["valhala_socha", 2.2, 0.0],
		["mina", 1.3, 0.3], ["skvrny_pohovka", 1.2, 0.2], ["kaktus", 1.9, 0.0], ["kocour_lednice", 2.0, 0.3], ["kachna", 1.6, 0.7],
		["sud", 1.4, 0.0], ["tanecek_kazetak", 1.3, 0.2], ["kolobezky_pes", 1.3, 0.7], ["konopi", 2.1, 0.0], ["skvrny_knihovna", 2.2, 0.0], ["motani_dyne", 1.4, 0.0]]

var _marks: Array[Node3D] = []


func _init() -> void:
	for i in FLOORS:
		var part := Look.add(self, "vytah_patro", Vector3(0, i * FLOOR, 0))
		Look.paint(part, WALLS[i % WALLS.size()])
		for k in 2:
			var number := Label3D.new()
			number.text = str(i)
			number.font = load("res://ui/pisma/Bungee-Regular.ttf")
			number.font_size = 96
			number.pixel_size = 0.0055
			number.modulate = Ui.CREAM
			number.outline_modulate = Ui.NIGHT
			number.outline_size = 26
			number.position = Vector3(1.75 * (1 - 2 * k), i * FLOOR + 2.3, 1.15)
			add_child(number)
	_roof()


func _roof() -> void:
	var top := FLOORS * FLOOR
	for k in [-1, 1]:
		Shapes.add(self, Shapes.box(Vector3(4.6, 0.3, 2.8)), Color("5c5670"), Vector3(k * ROOM, top - 0.05, 0))
	Shapes.add(self, Shapes.box(Vector3(2.8, 0.3, 2.8)), Color("5c5670"), Vector3(0, top + 0.6, 0))
	Look.add(self, "satelit", Vector3(3.6, top + 0.1, 0.3), 0.3, 1.5)


## Nastěhuje nájemníky všude kromě cílového patra, tam čekají diváci.
func settle(random: RandomNumberGenerator, target: int) -> void:
	var left := Minigame.shuffled(TENANTS, random)
	for i in FLOORS * 2:
		if i / 2 == target or left.is_empty():
			continue
		var who: Array = left.pop_back()
		_fit(Look.add(self, who[0], Vector3.ZERO, who[2]), who[1], Vector3(ROOM * (1 if i % 2 else -1), (i / 2) * FLOOR + 0.03, 0.0))
	_mark(target)


## Modely mají různou velikost i počátek, do pokoje se srovnají podle obrysu.
func _fit(thing: Node3D, height: float, at: Vector3) -> void:
	var box := AABB()
	for m: MeshInstance3D in thing.find_children("*", "MeshInstance3D", true, false):
		var local := Transform3D.IDENTITY
		var node: Node3D = m
		while node != thing:
			local = node.transform * local
			node = node.get_parent()
		var own := Transform3D(thing.basis, Vector3.ZERO) * local * m.get_aabb()
		box = own if box.size == Vector3.ZERO else box.merge(own)
	var grow := minf(minf(height / box.size.y, 3.2 / box.size.x), 2.1 / box.size.z)
	thing.scale *= grow
	thing.position = at - Vector3(box.get_center().x, box.position.y, box.get_center().z) * grow


## Cílové patro: zelený rám kolem dveří a šipky.
func _mark(target: int) -> void:
	var y := target * FLOOR
	for k in [-1, 1]:
		Shapes.add(self, Shapes.box(Vector3(0.13, 2.7, 0.12)), Ui.LEAF, Vector3(k * 1.2, y + 1.35, 1.36), Vector3.ZERO, 1.6)
		var arrow := Shapes.add(self, Shapes.cone(0.3, 0.0, 0.5), Ui.LEAF, Vector3(k * 1.62, y + 0.02, 1.5), Vector3(0, 0, k * PI / 2.0), 1.8)
		_marks.append(arrow)
	Shapes.add(self, Shapes.box(Vector3(2.5, 0.12, 0.12)), Ui.LEAF, Vector3(0, y + 2.72, 1.36), Vector3.ZERO, 1.6)


func pulse(age: float) -> void:
	for i in _marks.size():
		_marks[i].position.x = (1 if i % 2 else -1) * (1.62 + 0.14 * sin(age * 7.0))
