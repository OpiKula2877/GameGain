class_name FlamingoGauge
extends Control
## Vlastní plameňák na telefonu, roste spolu s tím na PC.

const SMALLEST := 0.34

var _size_shown := 0.0
var _size := 0.0
var _burst := false
var _picture: Texture2D


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	custom_minimum_size.y = 160
	_picture = TouchControl.picture_of("vec_plamenak")


func show_size(value: float, burst: bool) -> void:
	_size = value
	if burst != _burst:
		_burst = burst
		queue_redraw()


func _process(delta: float) -> void:
	if absf(_size - _size_shown) > 0.0005:
		_size_shown = lerpf(_size_shown, _size, 1.0 - exp(-delta * 14.0))
		queue_redraw()


func _draw() -> void:
	var side := minf(size.x, size.y) * lerpf(SMALLEST, 1.0, _size_shown)
	var ground := size.y - 6.0
	draw_line(Vector2(size.x * 0.12, ground), Vector2(size.x * 0.88, ground), Color(Ui.MUTED, 0.3), 4.0, true)
	if _burst:
		_draw_rags(Vector2(size.x / 2.0, ground - side * 0.45), side * 0.5)
	elif _picture:
		draw_texture_rect(_picture, Rect2(size.x / 2.0 - side / 2.0, ground - side, side, side), false)


## Po prasknutí zbude hvězda z cárů.
func _draw_rags(at: Vector2, r: float) -> void:
	for i in 11:
		var way := Vector2.from_angle(i * TAU / 11.0 + 0.2)
		var far := r * (0.75 + 0.25 * sin(i * 2.7))
		var side := way.orthogonal() * r * 0.09
		draw_colored_polygon(PackedVector2Array([at + way * r * 0.3 - side, at + way * far, at + way * r * 0.3 + side]),
				Color("ff5c8f") if i % 2 else Ui.ROSE.darkened(0.25))
