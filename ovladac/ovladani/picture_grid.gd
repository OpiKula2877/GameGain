class_name PictureGrid
extends TouchControl
## Mřížka obrázků. Po výběru daného počtu se zamkne a ohlásí volbu.

signal chosen(ids: Array[String])

const SPACE := 12.0

var _items: Array = []
var _textures := {}
var _count := 1
var _picked: Array[String] = []
var _locked := false
var _marks := {}
var _under := -1


func _init() -> void:
	super()
	custom_minimum_size = Vector2(200, 200)


## items: [{id = String, picture = název v ui/obrazky, text = nepovinný popisek, off = nepovinně true}],
## count = kolik se jich vybírá. Stejná nabídka jako minule rozdělaný výběr nesmaže.
func set_items(items: Array, count: int) -> void:
	if items == _items and count == _count:
		return
	_items = items.duplicate(true)
	_count = count
	_picked.clear()
	_marks.clear()
	_locked = false
	_drop()
	for i: Dictionary in _items:
		var name: String = i.get("picture", "")
		if name != "" and not _textures.has(name):
			_textures[name] = TouchControl.picture_of(name)
	queue_redraw()


## Volba podle PC. Prázdná odemkne mřížku, kdyby se zpráva po cestě ztratila s pauzou.
func show_choice(ids: Array) -> void:
	if ids.is_empty():
		if _locked:
			_locked = false
			_picked.clear()
			queue_redraw()
	elif not _locked or _picked != Array(ids, TYPE_STRING, "", null):
		_picked.assign(ids)
		_locked = true
		queue_redraw()


## Zvýrazní obrázky barvou, třeba při odhalení: {id: barva}.
func mark(marks: Dictionary) -> void:
	if marks != _marks:
		_marks = marks.duplicate()
		queue_redraw()


func is_locked() -> bool:
	return _locked


func selected() -> Array[String]:
	return _picked.duplicate()


## Místo obrázku uvnitř prvku.
func cell_of(id: String) -> Rect2:
	for i in _items.size():
		if _items[i].id == id:
			return _cell(i)
	return Rect2()


## Tolik sloupců, aby byly čtverce co největší. Neúplná poslední řada je uprostřed.
func _cell(index: int) -> Rect2:
	var n := maxi(1, _items.size())
	var cols := 1
	var side := 0.0
	for c in range(1, n + 1):
		var rows := ceili(n / float(c))
		var s := minf((size.x - SPACE * (c - 1)) / c, (size.y - SPACE * (rows - 1)) / rows)
		if s > side + 0.5:
			side = s
			cols = c
	var rows := ceili(n / float(cols))
	var row := index / cols
	var in_row := mini(cols, n - row * cols)
	var origin := Vector2(size.x - side * in_row - SPACE * (in_row - 1), size.y - side * rows - SPACE * (rows - 1)) / 2.0
	return Rect2(origin + Vector2(index % cols, row) * (side + SPACE), Vector2.ONE * side)


func _hit(at: Vector2) -> int:
	for i in _items.size():
		if _cell(i).grow(SPACE / 2.0).has_point(at) and not _items[i].get("off", false):
			return i
	return -1


func _began(at: Vector2) -> void:
	_under = -1 if _locked else _hit(at)


func _moved(at: Vector2) -> void:
	if _under >= 0 and _hit(at) != _under:
		_under = -1


func _ended(at: Vector2, lost: bool) -> void:
	if lost or _locked or _under < 0 or _hit(at) != _under:
		_under = -1
		return
	var id: String = _items[_under].id
	_under = -1
	buzz(25)
	if _picked.has(id):
		_picked.erase(id)
	else:
		_picked.append(id)
	if _picked.size() == _count:
		_locked = true
		chosen.emit(_picked.duplicate())


func _draw() -> void:
	for i in _items.size():
		var item: Dictionary = _items[i]
		var r := _cell(i)
		var picked: bool = _picked.has(item.id)
		var off: bool = item.get("off", false)
		if i == _under and is_held():
			r = r.grow(-5.0)
		var edge: Color = _marks.get(item.id, color if picked else Color(Ui.MUTED, 0.35))
		var strong: bool = picked or _marks.has(item.id)
		_plate(Rect2(r.position + Vector2(0, 6), r.size), Ui.NIGHT.darkened(0.4), Color.TRANSPARENT, 22, 0)
		_plate(r, Ui.PLUM.lerp(edge, 0.3) if strong else Ui.PLUM, edge, 22, 6 if strong else 3)
		var faded := off or (_locked and not strong)
		var tint := Color(1, 1, 1, 0.3 if faded else 1.0)
		var words: String = item.get("text", "")
		var pad := r.size.x * 0.1
		var place := r.grow(-pad)
		if words != "":
			place = Rect2(place.position + Vector2(pad, 0), place.size - Vector2(pad, pad) * 2.0)
			_text(Vector2(r.get_center().x, r.end.y - pad * 1.5), words, int(r.size.x * 0.13), Color(Ui.CREAM, tint.a))
		var texture: Texture2D = _textures.get(item.get("picture", ""))
		if texture:
			draw_texture_rect(texture, place, false, tint)
		if picked:
			var corner := r.position + Vector2(r.size.x - 20.0, 20.0)
			draw_circle(corner, 15.0, edge, true, -1.0, true)
			draw_polyline(PackedVector2Array([corner + Vector2(-7, 0), corner + Vector2(-2, 6), corner + Vector2(7, -6)]), Ui.NIGHT, 4.0, true)
