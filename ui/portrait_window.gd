class_name PortraitWindow
extends Control
## Portrét figurky jako rozsvícené okno paneláku. Kdo prohrál nebo není doma, má tmu.

var lit := true:
	set(v):
		lit = v
		_refresh()
## Stažená roleta: byt už patří druhému.
var blind := false:
	set(v):
		blind = v
		_refresh()
var frame_color := Ui.CREAM:
	set(v):
		frame_color = v
		queue_redraw()

var _face: TextureRect


static func create(id: String, side: float, frame := Ui.CREAM) -> PortraitWindow:
	var w := PortraitWindow.new()
	w.custom_minimum_size = Vector2(side, side)
	w.mouse_filter = Control.MOUSE_FILTER_IGNORE
	w.frame_color = frame
	w._face = Ui.picture("portret_" + id, 0.0)
	w._face.show_behind_parent = false
	w.add_child(w._face)
	w.resized.connect(w._refresh)
	w.set_pawn(id)
	return w


func set_pawn(id: String) -> void:
	var path := "res://ui/obrazky/portret_%s.webp" % id
	_face.texture = load(path) if ResourceLoader.exists(path) else null
	_refresh()


func _refresh() -> void:
	var pane := _pane()
	_face.position = pane.position
	_face.size = pane.size
	_face.modulate = Color.WHITE if lit else Color(0.2, 0.17, 0.36)
	_face.visible = not blind
	queue_redraw()


## Sklo uvnitř rámu. Čtvercové, na střed a nad parapetem.
func _pane() -> Rect2:
	var side := minf(size.x, size.y)
	var edge := maxf(3.0, side * 0.065)
	var at := (size - Vector2(side, side)) / 2.0
	return Rect2(at + Vector2(edge * 1.6, edge), Vector2(side - edge * 3.2, side - edge * 3.2))


func _draw() -> void:
	var pane := _pane()
	var edge := maxf(3.0, minf(size.x, size.y) * 0.065)
	var outer := pane.grow(edge)
	if lit and not blind:
		for i in 3:
			draw_rect(outer.grow(edge * (0.5 + i * 0.6)), Color(Ui.GOLD, 0.07))
	draw_rect(outer.grow(edge * 0.35), Ui.INK)
	draw_rect(outer, frame_color if not blind else frame_color.lerp(Ui.NIGHT, 0.5))
	var top := Color("ffd873") if lit else Color("241a40")
	var bottom := Color("f08a4a") if lit else Color("2f2352")
	draw_polygon([pane.position, pane.position + Vector2(pane.size.x, 0), pane.end, pane.position + Vector2(0, pane.size.y)],
			[top, top, bottom, bottom])
	if blind:
		var slat := pane.size.y / 9.0
		for i in 9:
			draw_rect(Rect2(pane.position + Vector2(0, i * slat), Vector2(pane.size.x, slat * 0.8)), Color("5d4b86") if i % 2 == 0 else Color("554479"))
	else:
		_curtains(pane, Color("fff3d6") if lit else Color("4a3a72"))
	var sill := Rect2(outer.position.x - edge * 0.6, outer.end.y - edge * 0.4, outer.size.x + edge * 1.2, edge * 1.5)
	draw_rect(sill.grow(edge * 0.35), Ui.INK)
	draw_rect(sill, frame_color.darkened(0.18) if not blind else frame_color.lerp(Ui.NIGHT, 0.6))


func _curtains(pane: Rect2, cloth: Color) -> void:
	var w := pane.size.x
	for side: float in [0.0, 1.0]:
		var x := pane.position.x + side * w
		var into := 1.0 - side * 2.0
		var y := pane.position.y
		draw_colored_polygon([Vector2(x, y), Vector2(x + into * w * 0.3, y), Vector2(x + into * w * 0.16, y + w * 0.34),
				Vector2(x, y + w * 0.6)], Color(cloth, 0.75))
