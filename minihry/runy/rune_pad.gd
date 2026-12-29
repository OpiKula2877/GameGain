class_name RunePad
extends TouchControl
## Šest run ve dvou sloupcích, rozložené jako na kameni. Klepnutí platí při dopadu.

signal chosen(rune: int)

const COLUMNS := 2
const ROWS := 3

## Runa zvýrazněná posledním klepnutím a jestli byla správně.
var _lit := -1
var _good := true
var _fade := 0.0


func _init() -> void:
	super()
	custom_minimum_size = Vector2(300, 420)


func _cell(rune: int) -> Rect2:
	var side := Vector2(size.x / COLUMNS, size.y / ROWS)
	return Rect2(Vector2(rune % COLUMNS, rune / COLUMNS) * side, side).grow(-7.0)


func _began(at: Vector2) -> void:
	for i in COLUMNS * ROWS:
		if _cell(i).has_point(at):
			buzz(18)
			chosen.emit(i)


func flash(rune: int, good: bool) -> void:
	_lit = rune
	_good = good
	_fade = 1.0
	queue_redraw()


func _process(delta: float) -> void:
	super(delta)
	if _fade > 0.0:
		_fade = maxf(0.0, _fade - delta * 2.5)
		queue_redraw()


func _draw() -> void:
	for i in COLUMNS * ROWS:
		var cell := _cell(i)
		var tint: Color = RuneSigns.COLORS[i] if enabled else RuneSigns.COLORS[i].darkened(0.55)
		var lit := _fade if i == _lit else 0.0
		var edge := tint if lit == 0.0 else (Ui.LEAF if _good else Ui.ROSE)
		_plate(cell, Ui.PLUM.lerp(edge, 0.55 * lit), Color(edge, 0.55 + 0.45 * lit), 28, 4)
		var r := minf(cell.size.x, cell.size.y) * 0.3
		for l: Array in RuneSigns.LINES[i]:
			var from := cell.get_center() + Vector2(l[0], -l[1]) * r
			var to := cell.get_center() + Vector2(l[2], -l[3]) * r
			draw_line(from, to, tint, 11.0, true)
			for p: Vector2 in [from, to]:
				draw_circle(p, 5.5, tint, true, -1.0, true)
