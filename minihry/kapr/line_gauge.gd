class_name LineGauge
extends Control
## Tlakoměr napětí vlasce a pod ním cesta kapra z vany do ruky.
## Ručička se mezi zprávami dopočítává z toho, co prst zrovna dělá, takže nečeká na síť.

const Logic := preload("res://minihry/kapr/logic.gd")

var color := Ui.GOLD
var holding := false

var _state := "ceka"
var _tension := 0.0
var _force := 0.0
var _pulled := 0.0
var _goal := 0.0
var _time := 0.0
var _shaking := 0.0
var _fish := TouchControl.picture_of("vec_kapr_lov")


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(240, 250)
	size_flags_vertical = Control.SIZE_EXPAND_FILL


func show_state(state: String, tension: float, force: float, pulled: float) -> void:
	if state != _state or absf(tension - _tension) > 0.2:
		_tension = tension
	else:
		_tension = lerpf(_tension, tension, 0.35)
	if state == "prasklo" and _state == "boj":
		_shaking = 1.0
	_state = state
	_force = force
	if _time == 0.0:
		_pulled = pulled
	_goal = pulled


func in_green() -> bool:
	return _state == "boj" and _tension >= Logic.GREEN_LOW and _tension <= Logic.GREEN_HIGH


func _process(delta: float) -> void:
	_time += delta
	_shaking = maxf(0.0, _shaking - delta * 1.6)
	_pulled = lerpf(_pulled, _goal, 1.0 - exp(-delta * 9.0))
	if _state == "boj":
		_tension = clampf(_tension + delta * Logic.strain(holding, _force), 0.0, 1.0)
	queue_redraw()


static func _angle(tension: float) -> float:
	return PI + PI * tension


func _draw() -> void:
	var strip := 74.0
	var r := minf(size.x * 0.44, size.y - strip - 26.0)
	var middle := Vector2(size.x / 2.0, r + 16.0 + (size.y - strip - r - 26.0) * 0.4)
	middle += Vector2(sin(_time * 70.0), cos(_time * 83.0)) * 12.0 * _shaking * _shaking
	var live := _state == "boj"
	var fade := 1.0 if live else 0.35
	draw_circle(middle, r + 13.0, Color("d9a441"), true, -1.0, true)
	draw_circle(middle, r + 6.0, Color("fdf6e2") if live else Color("8f86a0"), true, -1.0, true)
	draw_rect(Rect2(middle.x - r - 20.0, middle.y + r * 0.24, r * 2.0 + 40.0, r + 20.0), Ui.NIGHT)
	var band := r * 0.3
	for zone: Array in [[0.0, Logic.GREEN_LOW, Color("86cbe8")], [Logic.GREEN_LOW, Logic.GREEN_HIGH, Color("4fc23a")], [Logic.GREEN_HIGH, 1.0, Color("ef3a4a")]]:
		var bright: bool = live and _tension >= zone[0] and _tension <= zone[1]
		var tint: Color = zone[2] if bright else (zone[2] as Color).lerp(Color("fdf6e2") if live else Color("8f86a0"), 0.45)
		draw_arc(middle, r - band / 2.0, _angle(zone[0]) + 0.012, _angle(zone[1]) - 0.012, 40, tint, band + (8.0 if bright else 0.0), true)
	for i in 11:
		var way := Vector2.from_angle(_angle(i / 10.0))
		draw_line(middle + way * (r - band - 6.0), middle + way * (r - band - 18.0), Color(Ui.NIGHT, fade), 3.0, true)
	if _state == "zabral":
		_draw_bite(middle, r)
	elif _state == "prasklo":
		_say(middle - Vector2(0, r * 0.3), "PRASKLO", r * 0.24, Color("7d0a26"))
	elif _state == "ceka":
		_say(middle - Vector2(0, r * 0.3), ["…", ". .", " . "][int(_time * 2.0) % 3], r * 0.3, Ui.NIGHT)
	else:
		_draw_needle(middle, r)
	_draw_way(Rect2(6, size.y - strip, size.x - 12, strip))


func _draw_needle(middle: Vector2, r: float) -> void:
	var tremble := 0.03 * sin(_time * 60.0) if _tension > Logic.GREEN_HIGH else 0.0
	var way := Vector2.from_angle(_angle(_tension) + tremble)
	var side := way.orthogonal()
	draw_colored_polygon(PackedVector2Array([middle + side * 9.0, middle + way * r * 0.96, middle - side * 9.0, middle - way * 16.0]), Color("2b1a44"))
	draw_circle(middle, 17.0, Color("d9a441"), true, -1.0, true)
	draw_circle(middle, 9.0, Color("2b1a44"), true, -1.0, true)


## Záběr: vykřičník, který se nedá přehlédnout.
func _draw_bite(middle: Vector2, r: float) -> void:
	var beat := 0.5 + 0.5 * sin(_time * 26.0)
	draw_circle(middle - Vector2(0, r * 0.38), r * (0.42 + 0.06 * beat), Ui.GOLD.lerp(Ui.ROSE, beat), true, -1.0, true)
	_say(middle - Vector2(0, r * 0.38), "!", r * 0.62, Ui.NIGHT)


## Cesta kapra: vpravo voda, vlevo ruka hráče.
func _draw_way(rect: Rect2) -> void:
	draw_style_box(Ui.box(Ui.PLUM, 26, 0), rect)
	var left := rect.position.x + 44.0
	var right := rect.end.x - 48.0
	var y := rect.get_center().y
	draw_line(Vector2(left, y), Vector2(right, y), Color(Ui.MUTED, 0.4), 6.0, true)
	var at := lerpf(right, left, _pulled)
	draw_line(Vector2(at, y), Vector2(right, y), color, 10.0, true)
	draw_circle(Vector2(left - 12.0, y), 17.0, color, true, -1.0, true)
	draw_circle(Vector2(left - 12.0, y), 8.0, Ui.NIGHT, true, -1.0, true)
	if _fish:
		var wiggle := 0.25 * sin(_time * (8.0 + 14.0 * _force)) * (1.0 if _state == "boj" else 0.25)
		draw_set_transform(Vector2(at, y), wiggle)
		draw_texture_rect(_fish, Rect2(-46, -46, 92, 92), false)
		draw_set_transform(Vector2.ZERO)


func _say(at: Vector2, text: String, tall: float, tint: Color) -> void:
	var font: Font = load("res://ui/pisma/Bungee-Regular.ttf")
	var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, int(tall)).x
	draw_string(font, at + Vector2(-wide / 2.0, tall * 0.36), text, HORIZONTAL_ALIGNMENT_LEFT, -1, int(tall), tint)
