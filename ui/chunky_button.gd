class_name ChunkyButton
extends Button
## Tlačítko, které se při stisku zamáčkne. Písmo zmenší tak, aby se text vešel.

const LONG_TEXT := 26

## Základní velikost písma, ze které se zmenšuje.
var text_size := 26:
	set(v):
		text_size = v
		_fit()

var _picture: TextureRect
var _fitted := ""


func _init() -> void:
	focus_mode = Control.FOCUS_NONE
	autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	resized.connect(_fit)
	minimum_size_changed.connect(_check_text)
	draw.connect(_check_text)
	button_down.connect(_move_picture.bind(true))
	# Přepínač zůstane zamáčknutý i s obrázkem.
	button_up.connect(func(): _move_picture(toggle_mode and button_pressed))
	toggled.connect(_move_picture)


## Přebarví všechny stavy najednou.
func paint(color: Color) -> void:
	var ink := Ui.INK if color.get_luminance() > 0.42 else Ui.CREAM
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		add_theme_color_override(state, ink)
	add_theme_color_override("font_disabled_color", Color(Ui.CREAM, 0.5))
	add_theme_stylebox_override("normal", ChunkyBox.create(color))
	add_theme_stylebox_override("hover", ChunkyBox.create(color.lightened(0.06)))
	for state in ["pressed", "hover_pressed"]:
		add_theme_stylebox_override(state, ChunkyBox.create(color.darkened(0.08), true))
	add_theme_stylebox_override("disabled", ChunkyBox.create(Ui.PLUM.lerp(Ui.NIGHT, 0.35), true))


## Zamčená volba zůstane svítit svou barvou.
func paint_locked(color: Color) -> void:
	add_theme_stylebox_override("disabled", ChunkyBox.create(color, true))
	add_theme_color_override("font_disabled_color", Ui.INK if color.get_luminance() > 0.42 else Ui.CREAM)


## Obrázek přes celou plochu tlačítka.
func show_picture(id: String, margin := 10.0) -> void:
	if _picture:
		_picture.queue_free()
	_picture = Ui.picture(id, 0.0)
	add_child(_picture)
	_picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, int(margin))
	_picture.set_meta("top", margin - 2.0)
	_move_picture(toggle_mode and button_pressed)


func picture_node() -> TextureRect:
	return _picture


func _move_picture(down: bool) -> void:
	if _picture:
		var shift := ChunkyBox.LIFT - 2.0 if down else 0.0
		_picture.offset_top = _picture.get_meta("top") + shift
		_picture.offset_bottom = shift - ChunkyBox.LIFT - _picture.get_meta("top")


func _check_text() -> void:
	if text != _fitted:
		_fit()


func _fit() -> void:
	_fitted = text
	var font := Ui.sign_font() if text.length() <= LONG_TEXT else ThemeDB.fallback_font
	add_theme_font_override("font", font)
	var style := get_theme_stylebox("normal")
	var room := size.x - style.content_margin_left - style.content_margin_right
	add_theme_font_size_override("font_size", Ui.fitting_size(font, text, text_size, room))
