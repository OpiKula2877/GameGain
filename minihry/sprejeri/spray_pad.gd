class_name SprayPad
extends DrawArea
## Půlka šablony na telefonu. Kreslí barvu, která na zdi opravdu je, ne tah prstu.

signal sprayed(at: Vector2)

## Drží-li prst na místě, ozve se aspoň takhle často.
const REPEAT := 0.2

var _cells := PackedByteArray()
var _paint := PackedByteArray()
var _idle := 0.0


func _init() -> void:
	super()
	show_ink = false
	stroke.connect(func(points: PackedVector2Array, _start: bool) -> void: _tell(points[-1]))
	lifted.connect(clear)


func show_wall(kind: String, half: int, paint: PackedByteArray) -> void:
	if _cells.is_empty():
		_cells = SprayStencil.cells(kind, half)
	if paint != _paint:
		_paint = paint
		queue_redraw()


func _tell(at: Vector2) -> void:
	_idle = 0.0
	sprayed.emit(at)


func _process(delta: float) -> void:
	super(delta)
	_idle += delta
	if is_held() and _idle > REPEAT:
		_tell(_last.clamp(Vector2.ZERO, size) / size)


func _draw() -> void:
	super()
	if _cells.is_empty():
		return
	var step := size / Vector2(SprayStencil.W, SprayStencil.H)
	for i in _cells.size():
		# Na celé pixely, ať mezi políčky nejsou vidět spáry.
		var cell := Vector2(i % SprayStencil.W, i / SprayStencil.W)
		var at := (cell * step).round()
		var box := Rect2(at, ((cell + Vector2.ONE) * step).round() - at)
		var part := _cells[i] == 1
		if part:
			draw_rect(box, Color(Ui.CREAM, 0.3))
		if _paint[i] > 0:
			var tint := color if part else (color.darkened(0.35) if _cells[i] == 2 else Ui.ROSE)
			draw_rect(box, Color(tint, [0.0, 0.25, 0.85, 0.93, 1.0][_paint[i]]))
	if is_held():
		_glow(_last.clamp(Vector2.ZERO, size), step.x * 1.6, color, 1.6)
