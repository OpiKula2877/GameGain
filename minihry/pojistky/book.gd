class_name PojistkyBook
extends Control
## Stránka obrázkového návodu. Ukazuje jen tu, která patří k modulu na řadě.

const PAPER := Color("f7ecd3")
const LINE := Color("cdb58a")

var _book := {}
var _kind := ""
## Obrázky drží prvek sám. Bez odkazu by se uvolnily dřív, než se vykreslí.
var _textures := {}


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	size_flags_horizontal = Control.SIZE_EXPAND_FILL


func show_page(book: Dictionary, kind: String) -> void:
	if kind != _kind or book != _book:
		_kind = kind
		_book = book.duplicate(true)
		queue_redraw()


func _draw() -> void:
	if _kind == "":
		return
	draw_style_box(Ui.box(Color("c93a42"), 20, 0), Rect2(Vector2.ZERO, size))
	var page := Rect2(Vector2.ZERO, size).grow(-8.0)
	draw_style_box(Ui.box(PAPER, 14, 0), page)
	page = page.grow(-8.0)
	if _kind == "tlacitka":
		_rows(page)
	else:
		_signs(page)


## Štítky po dvou vedle sebe a pod každým, co s ním.
func _signs(page: Rect2) -> void:
	var entries: Dictionary = _book[_kind]
	var cell := Vector2(page.size.x / 2.0, page.size.y / 3.0)
	var i := 0
	for name: String in entries:
		var r := Rect2(page.position + Vector2(i % 2, i / 2) * cell, cell)
		if i % 2 == 1:
			draw_line(r.position + Vector2(0, 10), r.position + Vector2(0, cell.y - 10), LINE, 2.0)
		if i >= 2:
			draw_line(r.position + Vector2(10, 0), r.position + Vector2(cell.x - 10, 0), LINE, 2.0)
		var low := cell.y * 0.34
		var side := minf(cell.x - 20.0, cell.y - low - 14.0)
		_picture(name, Rect2(r.position + Vector2((cell.x - side) / 2.0, 6), Vector2.ONE * side))
		var strip := Rect2(r.position + Vector2(12, cell.y - low - 4), Vector2(cell.x - 24, low - 4))
		if _kind == "draty":
			_wire(strip, PojistkyBox.WIRES[entries[name]])
		else:
			var wide := minf(strip.size.x / 4.0, strip.size.y * 0.72)
			for k in 4:
				var x := strip.get_center().x + (k - 2) * wide
				PojistkyBox.breaker(self, Rect2(x + 2, strip.position.y, wide - 4, strip.size.y), entries[name][k])
		i += 1


## Přestřižený drát a nad mezerou nůžky.
func _wire(r: Rect2, tint: Color) -> void:
	var y := r.get_center().y
	var x := r.get_center().x
	for side: float in [-1.0, 1.0]:
		var ends := PackedVector2Array([Vector2(x + side * 15, y), Vector2(x + side * r.size.x * 0.46, y)])
		draw_polyline(PackedVector2Array([ends[0] - Vector2(side * 3, 0), ends[1] + Vector2(side * 3, 0)]), Ui.NIGHT, 22.0, true)
		draw_polyline(ends, tint, 16.0, true)
	for side: float in [-1.0, 1.0]:
		draw_line(Vector2(x + side * 7, y + 12), Vector2(x - side * 6, y - 15), Color("5d6482"), 4.0, true)
		draw_arc(Vector2(x + side * 8, y + 16), 5.0, 0, TAU, 20, Color("c93a42"), 3.5, true)


## Řádky obrázků, šipka říká, odkud se mačká.
func _rows(page: Rect2) -> void:
	var lines: Array = _book.tlacitka
	var high := page.size.y / lines.size()
	for i in lines.size():
		var top := page.position.y + i * high
		if i > 0:
			draw_line(Vector2(page.position.x + 6, top), Vector2(page.end.x - 6, top), LINE, 2.0)
		var line: Array = lines[i]
		var wide := page.size.x / line.size()
		var side := minf(wide - 4.0, high - 36.0)
		var middle := top + high / 2.0
		for k in line.size():
			_picture(line[k], Rect2(page.position.x + (k + 0.5) * wide - side / 2.0, middle - side / 2.0 - 9.0, side, side))
		var y := middle + side / 2.0 + 6.0
		draw_line(Vector2(page.position.x + 14, y), Vector2(page.end.x - 24, y), Color("c93a42"), 4.0, true)
		var tip := Vector2(page.end.x - 10, y)
		draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(-17, -9), tip + Vector2(-17, 9)]), Color("c93a42"))


func _picture(name: String, r: Rect2) -> void:
	draw_texture_rect(_picture_of(name), r, false)


func _picture_of(name: String) -> Texture2D:
	if not _textures.has(name):
		_textures[name] = TouchControl.picture_of(name)
	return _textures[name]
