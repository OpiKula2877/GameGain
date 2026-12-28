class_name GapBar
extends Control
## Kdo vede a o kolik metrů. Pruh roste od středu na stranu toho, kdo je vpředu. Je na PC i na telefonu.

## Tolik metrů náskoku pruh úplně vyplní.
const FULL := 60.0

## Kdo je vlevo. Na PC hráč 0, na telefonu vždycky ten, komu patří.
var left := 0

var _pos: Array = [0.0, 0.0]
var _shown := 0.0


func _init(wide := 200.0) -> void:
	custom_minimum_size = Vector2(wide, 58)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func show_gap(pos: Array) -> void:
	_pos = pos.duplicate()


func _process(delta: float) -> void:
	_shown = lerpf(_shown, _pos[left] - _pos[1 - left], 1.0 - exp(-delta * 9.0))
	queue_redraw()


func _draw() -> void:
	var bar := Rect2(0, 0, size.x, size.y)
	draw_style_box(Ui.box(Color(Ui.INK, 0.88), 18, 0), bar)
	var middle := size / 2.0
	var half := size.x / 2.0 - 8.0
	var ahead := left if _shown > 0.0 else 1 - left
	var tint: Color = Ui.PLAYER[ahead]
	var wide := half * clampf(absf(_shown) / FULL, 0.0, 1.0)
	if wide > 3.0:
		var from := middle.x - wide if _shown > 0.0 else middle.x
		draw_style_box(Ui.box(tint.darkened(0.25), 10, 0), Rect2(from, 8, wide, size.y - 16))
	if absf(_shown) >= 0.5:
		draw_line(Vector2(middle.x, 6), Vector2(middle.x, size.y - 6), Color(Ui.CREAM, 0.7), 3.0, true)
	var font := Ui.sign_font()
	var text := "%d m" % roundi(absf(_shown)) if absf(_shown) >= 0.5 else "nastejno"
	var span := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x
	var at := middle.x - span / 2.0
	if absf(_shown) >= 0.5:
		at = middle.x - half / 2.0 - span / 2.0 if _shown > 0.0 else middle.x + half / 2.0 - span / 2.0
	draw_string_outline(font, Vector2(at, middle.y + 10), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, 10, Ui.INK)
	draw_string(font, Vector2(at, middle.y + 10), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Ui.CREAM)
