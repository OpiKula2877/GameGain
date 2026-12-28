class_name HoldButton
extends TouchControl
## Velké kulaté tlačítko pro podržení i rychlé klepání. Stisk platí hned, puštění kdekoli.

signal pressed_down
## Jak dlouho se drželo. Nula znamená klid ohlášený po postavení prvku.
signal released(seconds: float)

## Nápis na tlačítku.
var text := "":
	set(value):
		if text != value:
			text = value
			queue_redraw()
## Obrázek z ui/obrazky místo nápisu.
var picture := "":
	set(value):
		if picture != value:
			picture = value
			_texture = Ui.picture(value).texture if value != "" else null
			queue_redraw()
## Náplň kruhu kolem tlačítka 0 až 1, třeba nabíjení. Záporná ho schová.
var charge := -1.0:
	set(value):
		if charge != value:
			charge = value
			queue_redraw()
## Délka zavibrování při stisku.
var buzz_ms := 25

var _texture: Texture2D
var _since_press := 0
var _wave := 1.0


func _init(label := "") -> void:
	super()
	custom_minimum_size = Vector2(130, 130)
	text = label


func _rest() -> void:
	released.emit(0.0)


func _began(_at: Vector2) -> void:
	_since_press = Time.get_ticks_msec()
	_wave = 0.0
	buzz(buzz_ms)
	pressed_down.emit()


func _ended(_at: Vector2, _lost: bool) -> void:
	released.emit(maxf(0.001, (Time.get_ticks_msec() - _since_press) / 1000.0))


func _process(delta: float) -> void:
	super(delta)
	if _wave < 1.0:
		_wave = minf(1.0, _wave + delta * 2.6)
		queue_redraw()


func _draw() -> void:
	var middle := size / 2.0
	var r := minf(minf(size.x, size.y) * 0.395, 104.0)
	var tint := _tint()
	if _wave < 1.0:
		draw_arc(middle, r * (1.0 + 0.32 * _wave), 0, TAU, 64, Color(tint, 1.0 - _wave), 7.0 * (1.0 - _wave) + 1.0, true)
	if is_held():
		_glow(middle, r, tint, _press)
	if charge >= 0.0:
		draw_arc(middle, r * 1.2, 0, TAU, 64, Ui.PLUM, 9.0, true)
		if charge > 0.0:
			draw_arc(middle, r * 1.2, -PI / 2.0, -PI / 2.0 + TAU * minf(charge, 1.0), 64, tint, 9.0, true)
	var ready := charge < 0.0 or charge >= 1.0
	var top := _knob(middle, r, tint if ready else tint.darkened(0.45), _press)
	if _texture:
		var side := r * 1.25
		draw_texture_rect(_texture, Rect2(top - Vector2.ONE * side / 2.0, Vector2.ONE * side), false,
				Color.WHITE if enabled and ready else Color(1, 1, 1, 0.5))
	else:
		var fit := int(minf(r * 0.56, r * 2.5 / maxf(3.0, text.length())))
		_text(top, text, fit, Ui.NIGHT if enabled else Ui.MUTED)
