class_name WindowPad
extends TouchControl
## Jedno okno na telefonu. Každé má vlastní prst, takže se smí klepat oběma palci naráz.

## lit je číslo rozsvícení, které bylo vidět (0 tma), ms čas od chvíle, kdy se vykreslilo.
signal tapped(at: int, lit: int, ms: int)

const GLOW := {svetlo = Color("ffdc8a"), zlate = Color("ff5fc8"), soused = Color("c81f2a")}

var at := 0

var _kind := ""
var _lit := 0
var _owner := -1
var _shown_at := 0
## Číslo rozsvícení, na které už se kleplo.
var _done := 0
var _asleep := false
var _wave := 1.0
## Kreslení si obrázek samo nedrží, bez odkazu by z něj zbyl bílý obdélník.
var _angry := picture_of("vec_soused")
var _star := picture_of("hvezda")


func _init(number: int) -> void:
	super()
	at = number
	custom_minimum_size = Vector2(60, 50)


func show_window(w: Dictionary, asleep: bool) -> void:
	if w.kind == _kind and w.lit == _lit and w.owner == _owner and asleep == _asleep:
		return
	if w.lit != _lit:
		_shown_at = 0
	_kind = w.kind
	_lit = w.lit
	_owner = w.owner
	_asleep = asleep
	queue_redraw()


func _process(delta: float) -> void:
	super(delta)
	# Okno svítí až od prvního snímku po změně.
	if _lit != 0 and _shown_at == 0:
		_shown_at = Time.get_ticks_msec()
	if _wave < 1.0:
		_wave = minf(1.0, _wave + delta * 4.0)
		queue_redraw()


func _began(_where: Vector2) -> void:
	if _asleep or (_lit != 0 and _done == _lit):
		return
	_done = _lit
	_wave = 0.0
	buzz(12)
	tapped.emit(at, _lit, Time.get_ticks_msec() - _shown_at if _shown_at > 0 else 0)


func _draw() -> void:
	var rect := Rect2(3, 3, size.x - 6, size.y - 6)
	var fill := Color("131a3c")
	var edge := Color("3d4a78")
	if _kind != "":
		fill = GLOW[_kind]
		edge = fill.lightened(0.5)
	elif _owner >= 0:
		fill = (Ui.PLAYER[_owner] as Color).darkened(0.55)
		edge = (Ui.PLAYER[_owner] as Color).darkened(0.25)
	if _asleep:
		fill = fill.lerp(Ui.NIGHT, 0.7)
		edge = edge.lerp(Ui.NIGHT, 0.6)
	_plate(rect, fill, edge, 10, 4)
	var middle := size / 2.0
	var side := minf(size.x, size.y)
	if _kind == "":
		if _owner >= 0:
			draw_circle(middle, side * 0.2, Color(Ui.PLAYER[_owner], 0.35 if _asleep else 0.9), true, -1.0, true)
		else:
			draw_line(Vector2(middle.x, 8), Vector2(middle.x, size.y - 8), edge, 3.0)
	elif _kind == "svetlo":
		draw_line(Vector2(middle.x, 8), Vector2(middle.x, size.y - 8), fill.darkened(0.25), 4.0)
	else:
		var tall := side * (1.0 if _kind == "soused" else 0.8)
		draw_texture_rect(_angry if _kind == "soused" else _star, Rect2(middle - Vector2.ONE * tall / 2.0, Vector2.ONE * tall), false)
	if _wave < 1.0:
		draw_arc(middle, side * (0.3 + 0.3 * _wave), 0, TAU, 40, Color(color, 1.0 - _wave), 7.0, true)
