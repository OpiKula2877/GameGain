class_name Backdrop
extends Control
## Sídliště v noci za obrazovkami: obloha, paneláky a okna, ve kterých se sem tam rozsvítí.

const WARM: Array[Color] = [Color("ffcf4a"), Color("ff9d52"), Color("ffe6a8"), Color("8fd8ff")]

## Jak velký kus výšky zaberou paneláky.
var height := 0.34
## Velikost jednoho okna v bodech.
var cell := 17.0

var _houses: Array[Dictionary] = []
var _lit := {}
var _wait := 1.0


static func create(share := 0.34, window := 17.0) -> Backdrop:
	var b := Backdrop.new()
	b.height = share
	b.cell = window
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Ui.fill(b)
	b.resized.connect(b._plan)
	return b


## Rozestaví domy zleva doprava, pokaždé stejně.
func _plan() -> void:
	_houses.clear()
	_lit.clear()
	var random := RandomNumberGenerator.new()
	random.seed = 5
	for layer in 2:
		var x := -cell * random.randf_range(0.0, 3.0)
		while x < size.x:
			var columns := random.randi_range(4, 8)
			var rows := int(size.y * height * (random.randf_range(0.75, 1.0) if layer == 0 else random.randf_range(0.35, 0.62)) / (cell * 1.45))
			_houses.append({x = x, columns = columns, rows = rows, layer = layer, mast = random.randf() < 0.5})
			for i in columns * rows:
				if random.randf() < (0.13 if layer == 0 else 0.2):
					_lit[Vector2i(_houses.size() - 1, i)] = WARM[random.randi() % WARM.size()]
			x += columns * cell * 1.3 + cell * (0.7 + random.randf() * (2.5 if layer == 0 else 5.0))
	queue_redraw()


func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0 or _houses.is_empty() or not is_visible_in_tree():
		return
	_wait = randf_range(0.8, 2.2)
	var h := randi() % _houses.size()
	var key := Vector2i(h, randi() % maxi(_houses[h].columns * _houses[h].rows, 1))
	if _lit.has(key):
		_lit.erase(key)
	else:
		_lit[key] = WARM.pick_random()
	if _lit.size() > 90:
		_lit.erase(_lit.keys().pick_random())
	queue_redraw()


func _draw() -> void:
	var top := Color("130c26")
	var low := Color("3b2560")
	draw_polygon([Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)], [top, top, low, low])
	var random := RandomNumberGenerator.new()
	random.seed = 11
	for i in int(size.x * size.y / 9000.0):
		var at := Vector2(random.randf() * size.x, random.randf() * size.y * (1.0 - height))
		draw_circle(at, random.randf_range(0.7, 1.7), Color(Ui.CREAM, random.randf_range(0.12, 0.4)))
	for h in _houses.size():
		_house(h)


func _house(index: int) -> void:
	var h := _houses[index]
	var wall := Color("2a1b49") if h.layer == 0 else Color("1c1236")
	var wide: float = h.columns * cell * 1.3 + cell * 0.5
	var tall: float = h.rows * cell * 1.45 + cell * 0.9
	var corner := Vector2(h.x, size.y - tall)
	draw_rect(Rect2(corner, Vector2(wide, tall)), wall)
	draw_rect(Rect2(corner - Vector2(2, 4), Vector2(wide + 4, 5)), wall.lightened(0.07))
	if h.mast:
		draw_line(corner + Vector2(wide * 0.3, 0), corner + Vector2(wide * 0.3, -cell * 1.6), wall, 2.0)
		draw_circle(corner + Vector2(wide * 0.3, -cell * 1.6), 2.5, Color(Ui.ROSE, 0.8))
	for i: int in h.columns * h.rows:
		var pane := Rect2(corner + Vector2(cell * 0.4 + (i % h.columns) * cell * 1.3, cell * 0.7 + (i / h.columns) * cell * 1.45),
				Vector2(cell, cell * 0.85))
		var light: Variant = _lit.get(Vector2i(index, i))
		draw_rect(pane, Color(light, 0.22 if h.layer == 0 else 0.34) if light else wall.lightened(0.045))
