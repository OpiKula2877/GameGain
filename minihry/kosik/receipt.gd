class_name KosikReceipt
extends Node3D
## Účtenka hráče: za každou správnou věc fajfka, za chybu křížek. Zboží se na ni vytiskne až ve výsledku.

const MOST := 8
## Výška řádku nejdelší řady. Kratší řada se tiskne větší, nejvýš BIGGEST krát.
const STEP := 0.355
const BIGGEST := 1.6
const COLUMN := 0.35

var done := 0
var failed := false

var _length := 0
var _printed := false
var _lines: Array[Dictionary] = []


func _init(player: int) -> void:
	Look.paint(Look.add(self, "kosik_uctenka"), Ui.PLAYER[player], 0.35)
	for i in MOST:
		var line := Node3D.new()
		add_child(line)
		var picture := Sprite3D.new()
		picture.pixel_size = STEP * 0.96 / 192.0
		# Bílý papír je ve světle hodně jasný, plné barvy by se v něm ztratily.
		picture.modulate = Color(0.72, 0.72, 0.72)
		line.add_child(picture)
		var tick := _mark(line, Color("2f9e44"), [[Vector3(-0.07, -0.03, 0), 0.7, 0.14], [Vector3(0.05, 0.02, 0), -0.75, 0.26]])
		var cross := _mark(line, Color("d8263a"), [[Vector3.ZERO, 0.785, 0.32], [Vector3.ZERO, -0.785, 0.32]])
		var dash := Shapes.add(line, Shapes.box(Vector3(0.24, 0.045, 0.01)), Color("c9c4b6"))
		_lines.append({node = line, picture = picture, tick = tick, cross = cross, dash = dash})
	_refresh([])


func _mark(line: Node3D, color: Color, strokes: Array) -> Node3D:
	var mark := Node3D.new()
	line.add_child(mark)
	for s: Array in strokes:
		Shapes.add(mark, Shapes.box(Vector3(0.075, s[2], 0.02)), color, s[0], Vector3(0, 0, s[1]), 0.25)
	return mark


## row je prázdná, dokud se ťuká.
func show_state(length: int, right: int, wrong: bool, row: Array) -> void:
	if length == _length and right == done and wrong == failed and _printed == not row.is_empty():
		return
	_length = length
	done = right
	failed = wrong
	_printed = not row.is_empty()
	_refresh(row)


func _refresh(row: Array) -> void:
	var big := minf(BIGGEST, MOST / maxf(1.0, _length))
	for i in MOST:
		var line := _lines[i]
		line.node.scale = Vector3.ONE * big
		line.node.position = Vector3(0, -0.1 - STEP * big * (i + 0.5), 0.04)
		line.picture.position.x = -COLUMN / big
		for part: Node3D in [line.tick, line.cross, line.dash]:
			part.position.x = COLUMN / big
		line.node.visible = i < _length
		line.tick.visible = i < done
		line.cross.visible = i == done and failed
		line.dash.visible = not line.tick.visible and not line.cross.visible
		line.picture.visible = i < row.size()
		if i < row.size():
			line.picture.texture = load("res://ui/obrazky/vec_ko_%s.webp" % row[i])
