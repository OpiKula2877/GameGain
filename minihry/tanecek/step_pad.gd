class_name StepPad
extends SwipeArea
## Plocha na švihy se čtyřmi šipkami. Ukazuje, kam se teď nesmí a proč, vlastní krok
## a po odhalení i krok druhého. Uprostřed ubývá čas doby.

const WHY := {ban = "ZÁKAZ", cramp = "KŘEČ", last = "UŽ BYLO"}
const RED := Color("d8323c")

## Směr: proč nejde. Klíče z WHY.
var blocked := {}:
	set(value):
		if blocked != value:
			blocked = value
			queue_redraw()
## Vlastní krok, prázdný = ještě žádný.
var chosen := "":
	set(value):
		if chosen != value:
			chosen = value
			queue_redraw()
## Krok druhého hráče, až když se smí vědět.
var other := "":
	set(value):
		if other != value:
			other = value
			queue_redraw()
var other_color := Ui.CREAM
## Kolik doby zbývá, 0 až 1.
var left := 0.0:
	set(value):
		if left != value:
			left = value
			queue_redraw()

var _refused := ""
var _refusal := 0.0


## Zakázaný směr zatřese křížkem.
func refuse(way: String) -> void:
	_refused = way
	_refusal = 1.0
	buzz(120)


func _process(delta: float) -> void:
	super(delta)
	if _refusal > 0.0:
		_refusal = maxf(0.0, _refusal - delta * 2.5)
		queue_redraw()


func _draw() -> void:
	_plate(Rect2(Vector2.ZERO, size), Ui.PLUM, Color(color, 0.35 + 0.65 * _press))
	var middle := size / 2.0
	var side := minf(size.x * 0.29, size.y * 0.21)
	for w: String in WAYS:
		_draw_way(w, middle + WAYS[w] * Vector2(size.x * 0.33, minf(size.y * 0.33, size.x * 0.52)), side)
	_draw_clock(middle, side * 0.42)
	for i in range(1, _trail.size()):
		var t := i / float(_trail.size())
		draw_line(_trail[i - 1][0], _trail[i][0], Color(color.lightened(0.4), t), 4.0 + 16.0 * t, true)


func _draw_way(w: String, at: Vector2, side: float) -> void:
	var angle: float = WAYS[w].angle()
	if _refused == w:
		at.x += sin(_refusal * 40.0) * 9.0 * _refusal
	var fill := color.darkened(0.15)
	var ink := Ui.NIGHT
	var edge := color.lightened(0.35)
	if blocked.has(w):
		fill = Ui.NIGHT.lerp(RED, 0.3 if blocked[w] == "ban" else 0.12)
		ink = Color(Ui.CREAM, 0.28)
		edge = RED if blocked[w] != "last" else Color(Ui.MUTED, 0.45)
	elif w != chosen and w != other and (chosen != "" or left <= 0.0):
		fill = fill.darkened(0.6)
		edge = Color(edge, 0.3)
	var big := side
	if w == chosen:
		fill = color
		edge = Color.WHITE
		big = side * 1.14
		_glow(at, side * 0.62, color, 1.6)
	elif w == other:
		fill = other_color
		edge = Color.WHITE
	_plate(Rect2(at - Vector2.ONE * big / 2.0, Vector2.ONE * big), fill, edge, int(side * 0.24), 4)
	if not blocked.has(w):
		_arrow(at + WAYS[w] * side * 0.06, angle, side * 0.30, ink)
		return
	_arrow(at + Vector2(0, -side * 0.12), angle, side * 0.2, ink)
	if blocked[w] != "last":
		var k := side * 0.24
		draw_line(at + Vector2(-k, k * 0.5), at + Vector2(k, -k * 1.5), RED.lightened(0.1), side * 0.075, true)
	_text(at + Vector2(0, side * 0.31), WHY[blocked[w]], int(side * 0.155), Ui.CREAM if blocked[w] != "last" else Ui.MUTED)


func _draw_clock(at: Vector2, r: float) -> void:
	draw_arc(at, r, 0, TAU, 48, Ui.NIGHT, 11.0, true)
	if left > 0.0:
		draw_arc(at, r, -PI / 2.0, -PI / 2.0 + TAU * left, 48, Ui.ROSE if left < 0.3 else Ui.CREAM, 11.0, true)
