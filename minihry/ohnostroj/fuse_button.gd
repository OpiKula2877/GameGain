class_name FuseButton
extends HoldButton
## Odpalovač: měří délku stisku a rozlišuje, jestli prst zvedl hráč, nebo o něj prvek přišel
## (pauza, výpadek, ztráta okna).

## Prst zvedl hráč, držel ho tolik milisekund.
signal let_go(ms: int)
## Prvek ohlásil klid, nebo o prst přišel. Puštění to není.
signal dropped

## Zadaný čas, píše se nad tlačítko.
var target := "":
	set(value):
		if target != value:
			target = value
			queue_redraw()
## Odpaly v partii: true je shoda.
var history: Array = []:
	set(value):
		if history != value:
			history = value.duplicate()
			queue_redraw()
var rounds := 5


func _rest() -> void:
	dropped.emit()


func _ended(_at: Vector2, lost: bool) -> void:
	if lost:
		dropped.emit()
	else:
		let_go.emit(held_ms())


## Jak dlouho už prst drží.
func held_ms() -> int:
	return Time.get_ticks_msec() - _since_press


func _draw() -> void:
	_plate(Rect2(Vector2.ZERO, size), Ui.PLUM, Color(color, 0.35 + 0.65 * _press))
	super()
	var middle := size / 2.0
	var r := minf(minf(size.x, size.y) * 0.395, 104.0)
	var above := (middle.y - r * 1.2) / 2.0
	_text(Vector2(middle.x, above), target, int(minf(74.0, above * 0.8)), Ui.CREAM)
	for i in rounds:
		var at := Vector2(middle.x + (i - (rounds - 1) / 2.0) * 46.0, size.y - above * 0.8)
		var tint := Ui.NIGHT
		if i < history.size():
			tint = Ui.LEAF if history[i] else Ui.ROSE
		draw_circle(at, 15.0, Color(Ui.CREAM, 0.5), true, -1.0, true)
		draw_circle(at, 12.5, tint, true, -1.0, true)
