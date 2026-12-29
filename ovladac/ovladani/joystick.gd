class_name Joystick
extends TouchControl
## Joystick. Střed si najde pod prstem, takže palec nemusí nic trefovat.

## Směr s délkou 0 až 1. Po puštění vždy Vector2.ZERO.
signal moved(direction: Vector2)

const DEAD := 0.14

var direction := Vector2.ZERO

var _center := Vector2.ZERO
var _sent := Vector2.INF


func _init() -> void:
	super()
	custom_minimum_size = Vector2(150, 150)


func radius() -> float:
	return minf(minf(size.x, size.y) * 0.395, 100.0)


func _rest() -> void:
	_send_now(Vector2.ZERO)


func _began(at: Vector2) -> void:
	var room := Vector2.ONE * minf(radius() * 1.25, minf(size.x, size.y) / 2.0)
	_center = at.clamp(room, size - room)
	buzz(12)
	_moved(at)


func _moved(at: Vector2) -> void:
	var pull := (at - _center) / radius()
	var length := pull.length()
	direction = Vector2.ZERO if length < DEAD \
			else pull / length * minf((length - DEAD) / (1.0 - DEAD), 1.0)
	if direction.distance_to(_sent) > 0.04 or (direction == Vector2.ZERO) != (_sent == Vector2.ZERO):
		_offer(direction)


func _ended(_at: Vector2, _lost: bool) -> void:
	direction = Vector2.ZERO
	_send_now(Vector2.ZERO)


func _send(value: Variant) -> void:
	_sent = value
	moved.emit(value)


func _draw() -> void:
	var r := radius()
	var middle := _center if is_held() else size / 2.0
	var tint := _tint()
	draw_circle(middle, r * 1.24, Color(Ui.NIGHT.lightened(0.05), 0.9), true, -1.0, true)
	draw_circle(middle, r * 1.12, Color(Ui.PLUM, 1.0), true, -1.0, true)
	draw_arc(middle, r * 1.18, 0, TAU, 64, Color(tint, 0.35 + 0.65 * _press), 4.0, true)
	for i in 4:
		var side := Vector2.from_angle(i * PI / 2.0)
		var lit := maxf(0.0, direction.dot(side))
		_arrow(middle + side * r * 0.88, i * PI / 2.0, 9.0 + 4.0 * lit, Color(tint, 0.35 + 0.65 * lit))
	var knob := middle + direction * r * 0.78
	for i in 6:
		draw_circle(middle.lerp(knob, i / 6.0), r * (0.16 + 0.05 * i), Color(tint, 0.10 * direction.length()), true, -1.0, true)
	if is_held():
		_glow(knob, r * 0.5, tint, _press)
	_knob(knob, r * 0.5, tint, _press)
