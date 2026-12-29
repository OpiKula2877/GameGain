class_name TouchControl
extends Control
## Základ ovládacích prvků telefonu. Každý prvek si drží vlastní prst, takže jich funguje víc naráz.
## Tlačítka Godotu umí jen první prst, proto akční hry používají tyhle prvky.
##
## Drženo končí i puštěním mimo prvek, pauzou, ztrátou okna a zmizením prvku. Hned po postavení
## prvek ohlásí klid, takže po pauze nezůstane v logice nic zmáčknuté.

## Prst, kterým je na PC myš.
const MOUSE := 100
## Průběžné hodnoty odcházejí nejvýš 20× za sekundu.
const GAP := 0.05

## Barva prvku, obvykle barva hráče.
var color := Ui.GOLD:
	set(value):
		if color != value:
			color = value
			queue_redraw()
## Vypnutý prvek zešedne a prst nevezme.
var enabled := true:
	set(value):
		if enabled != value:
			enabled = value
			if not value:
				_drop()
			queue_redraw()

var _finger := -1
var _last := Vector2.ZERO
var _since := INF
var _pending: Variant = null
## 0 až 1, plynulé zamáčknutí pro kreslení.
var _press := 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL


func _ready() -> void:
	_rest()


func is_held() -> bool:
	return _finger >= 0


# --- Přepisuje potomek ---

## Prst dopadl na prvek. Souřadnice jsou vždy uvnitř prvku.
func _began(_at: Vector2) -> void:
	pass


func _moved(_at: Vector2) -> void:
	pass


## Prst se zvedl. lost = nezvedl ho hráč, prvek o něj přišel.
func _ended(_at: Vector2, _lost: bool) -> void:
	pass


## Ohlásí klidovou hodnotu.
func _rest() -> void:
	pass


## Odešle průběžnou hodnotu, kterou dostalo _offer().
func _send(_value: Variant) -> void:
	pass


## Smí se prvek na tomhle místě chytit?
func _accepts(at: Vector2) -> bool:
	return Rect2(Vector2.ZERO, size).has_point(at)


# --- Prsty ---

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			_press_at(event.index, event.position)
		else:
			_release(event.index, event.position, event.canceled)
	elif event is InputEventScreenDrag:
		_drag_to(event.index, event.position)
	elif event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_press_at(MOUSE, event.position)
		else:
			_release(MOUSE, event.position, false)
	elif event is InputEventMouseMotion:
		_drag_to(MOUSE, event.position)


func _press_at(finger: int, at: Vector2) -> void:
	var here := _local(at)
	if _finger >= 0 or not enabled or not is_visible_in_tree() or not _accepts(here):
		return
	_finger = finger
	_last = here
	_began(here)
	queue_redraw()


func _drag_to(finger: int, at: Vector2) -> void:
	if finger != _finger:
		return
	_last = _local(at)
	_moved(_last)
	queue_redraw()


func _release(finger: int, at: Vector2, lost: bool) -> void:
	if finger != _finger:
		return
	_last = _local(at)
	_finger = -1
	_ended(_last, lost)
	queue_redraw()


func _drop() -> void:
	if _finger >= 0:
		_finger = -1
		_ended(_last, true)
		queue_redraw()


func _local(at: Vector2) -> Vector2:
	return get_global_transform_with_canvas().affine_inverse() * at


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_EXIT_TREE, NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT, \
		NOTIFICATION_WM_WINDOW_FOCUS_OUT:
			_drop()
		NOTIFICATION_VISIBILITY_CHANGED:
			if not is_visible_in_tree():
				_drop()


# --- Tempo zpráv ---

## Průběžná hodnota. Odejde hned, nebo jakmile uplyne mezera, a vždycky jen ta poslední.
func _offer(value: Variant) -> void:
	if _since >= GAP:
		_send_now(value)
	else:
		_pending = value


## Puštění a konečné hodnoty nečekají.
func _send_now(value: Variant) -> void:
	_pending = null
	_since = 0.0
	_send(value)


func _process(delta: float) -> void:
	_since += delta
	if _pending != null and _since >= GAP:
		_send_now(_pending)
	var goal := 1.0 if is_held() else 0.0
	if _press != goal:
		_press = move_toward(_press, goal, delta * 9.0)
		queue_redraw()


## Obrázek z ui/obrazky na kreslení, null když chybí. Ui.picture() by vytvořilo uzel, který nikdo neuvolní.
static func picture_of(name: String) -> Texture2D:
	var path := "res://ui/obrazky/%s.webp" % name
	return load(path) if name != "" and ResourceLoader.exists(path) else null


# --- Kreslení ve společném stylu ---

static func buzz(ms: int) -> void:
	Input.vibrate_handheld(ms)


func _tint() -> Color:
	return color if enabled else Ui.MUTED.darkened(0.45)


## Měkká záře kolem kruhu.
func _glow(at: Vector2, r: float, tint: Color, power: float) -> void:
	for i in 5:
		draw_circle(at, r + 4.0 + i * 6.0, Color(tint, 0.10 * power * (1.0 - i / 5.0)), true, -1.0, true)


## Kulaté tlačítko s hranou, která se stiskem zamáčkne.
func _knob(at: Vector2, r: float, tint: Color, press: float) -> Vector2:
	var lip := r * 0.13
	var top := at + Vector2(0, lip * (press - 0.5))
	draw_circle(at + Vector2(0, lip * 1.5), r * 1.03, Color(0, 0, 0, 0.35), true, -1.0, true)
	draw_circle(at + Vector2(0, lip * 0.7), r, tint.darkened(0.45), true, -1.0, true)
	draw_circle(top, r, tint.darkened(0.08 * press), true, -1.0, true)
	draw_circle(top + Vector2(0, -r * 0.05), r * 0.84, tint.lightened(0.14 - 0.1 * press), true, -1.0, true)
	draw_arc(top, r * 0.92, PI * 1.12, PI * 1.88, 28, Color(1, 1, 1, 0.45), r * 0.05, true)
	return top


## Zaoblená plocha s neonovým okrajem.
func _plate(rect: Rect2, fill: Color, edge: Color, radius := 26, width := 3) -> void:
	var s := Ui.box(fill, radius, 0)
	s.set_border_width_all(width)
	s.border_color = edge
	s.anti_aliasing_size = 0.8
	draw_style_box(s, rect)


func _text(at: Vector2, text: String, text_size: int, tint: Color) -> void:
	var font: Font = load("res://ui/pisma/Bungee-Regular.ttf")
	var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, text_size).x
	var base := at + Vector2(-wide / 2.0, (font.get_ascent(text_size) - font.get_descent(text_size)) / 2.0)
	draw_string(font, base, text, HORIZONTAL_ALIGNMENT_LEFT, -1, text_size, tint)


## Šipka ve směru úhlu.
func _arrow(at: Vector2, angle: float, r: float, tint: Color) -> void:
	var t := Transform2D(angle, at)
	draw_colored_polygon(t * PackedVector2Array([Vector2(r, 0), Vector2(-r * 0.6, -r * 0.8), Vector2(-r * 0.2, 0), Vector2(-r * 0.6, r * 0.8)]), tint)
