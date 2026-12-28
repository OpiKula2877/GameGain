class_name NeonSign
extends Control
## Vývěsní štít: každé písmeno je zvlášť ohnutá trubice na společné liště. Jedno občas zabliká.

var text := "":
	set(v):
		text = v
		_measure()
var color := Ui.LEAF:
	set(v):
		color = v
		queue_redraw()
## Písmena, která nesvítí. Vtip pro štíty, na které nikdo nesáhl od roku 1989.
var dead: Array[int] = []

var _font_size := 80
var _wide := 0.0
var _weak := -1
var _dark := false
var _wait := 1.5


static func create(words: String, font_size := 80, tint := Ui.LEAF) -> NeonSign:
	var s := NeonSign.new()
	s._font_size = font_size
	s.color = tint
	s.text = words
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	s.resized.connect(s.queue_redraw)
	return s


func _measure() -> void:
	_wide = 0.0
	for i in text.length():
		_wide += _advance(text[i], _font_size)
	custom_minimum_size.y = _font_size * 1.35
	queue_redraw()


static func _advance(letter: String, font_size: int) -> float:
	return Ui.sign_font().get_string_size(letter, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x + font_size * 0.13


func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0 or text == "" or not is_visible_in_tree():
		return
	_dark = not _dark
	if _dark:
		_weak = randi() % text.length()
	_wait = randf_range(0.05, 0.12) if _dark else (0.08 if randf() < 0.55 else randf_range(2.0, 6.0))
	queue_redraw()


func _draw() -> void:
	if text == "" or size.x < 8.0:
		return
	var font := Ui.sign_font()
	var fs := mini(_font_size, int(_font_size * (size.x - _font_size * 0.3) / _wide))
	var wide := _wide * fs / _font_size
	var x := (size.x - wide) / 2.0
	var base := (size.y + font.get_ascent(fs) * 0.72) / 2.0
	for k: float in [0.2, 0.56]:
		draw_rect(Rect2(x - fs * 0.12, base - fs * k - fs * 0.05, wide + fs * 0.16, fs * 0.07), Ui.INK)
	for i in text.length():
		var step := _advance(text[i], fs)
		if text[i] != " ":
			var lit := not dead.has(i) and not (_dark and i == _weak)
			var lean := 0.035 * (1.0 if i % 3 == 1 else (-1.0 if i % 3 == 2 else 0.0))
			draw_set_transform(Vector2(x, base + fs * 0.02 * (i % 2)), lean)
			_letter(font, text[i], fs, lit)
		x += step
	draw_set_transform(Vector2.ZERO)


func _letter(font: Font, letter: String, fs: int, lit: bool) -> void:
	var tube := color if lit else color.lerp(Ui.NIGHT, 0.72)
	if lit:
		for halo: Array in [[0.95, 0.05], [0.68, 0.08], [0.44, 0.15]]:
			draw_string_outline(font, Vector2.ZERO, letter, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, int(fs * halo[0]), Color(color, halo[1]))
	draw_string_outline(font, Vector2.ZERO, letter, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, maxi(int(fs * 0.25), 22), Ui.INK)
	draw_string_outline(font, Vector2.ZERO, letter, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, maxi(int(fs * 0.17), 15), tube)
	if lit:
		draw_string_outline(font, Vector2.ZERO, letter, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, maxi(int(fs * 0.075), 7), color.lerp(Color.WHITE, 0.7))
	draw_string(font, Vector2.ZERO, letter, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, color.lerp(Ui.INK, 0.84 if lit else 0.92))
