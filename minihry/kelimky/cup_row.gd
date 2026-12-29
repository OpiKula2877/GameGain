class_name CupRow
extends TouchControl
## Řada kelímků ve stejném pořadí jako na PC. Stačí trefit sloupec, platí hned dotyk.

## at je místo zleva, ms čas od chvíle, kdy se dalo klepnout.
signal tapped(at: int, ms: int)

const LIFT := 0.62

var count := 3
## Vlastní tip, -1 žádný.
var picked := -1
## Správné místo po odhalení, -1 zatím nic.
var right := -1
## Tip soupeře po odhalení.
var other := -1
var other_color := Ui.ROSE

var _open := false
var _open_since := 0
var _raised := 0.0
## Kreslení si obrázek samo nedrží.
var _cup := picture_of("vec_kelimek")


func _init() -> void:
	super()
	custom_minimum_size = Vector2(240, 220)


## Smí se klepat? Čas běží od prvního snímku, kdy je to vidět.
func open(on: bool) -> void:
	if on == _open:
		return
	_open = on
	_open_since = 0
	queue_redraw()


func show_cups(cups: int, mine: int) -> void:
	if cups != count or mine != picked:
		count = cups
		picked = mine
		queue_redraw()


func reveal(at: int, theirs: int, tint: Color) -> void:
	if at != right or theirs != other:
		if at < 0:
			_raised = 0.0
		right = at
		other = theirs
		other_color = tint
		queue_redraw()


func middle_of(i: int) -> Vector2:
	return Vector2(size.x * (i + 0.5) / count, size.y * 0.5)


func place_at(at: Vector2) -> int:
	return clampi(int(at.x / size.x * count), 0, count - 1)


func _began(at: Vector2) -> void:
	if not _open or picked >= 0:
		return
	picked = place_at(at)
	buzz(35)
	tapped.emit(picked, Time.get_ticks_msec() - _open_since if _open_since > 0 else 0)


func _process(delta: float) -> void:
	super(delta)
	if _open and _open_since == 0:
		_open_since = Time.get_ticks_msec()
	if right >= 0 and _raised < 1.0:
		_raised = minf(1.0, _raised + delta * 4.0)
		queue_redraw()


func _draw() -> void:
	var wide := size.x / count
	var side := minf(wide * 1.02, size.y * 0.5)
	for i in count:
		var column := Rect2(wide * i + 4.0, 2.0, wide - 8.0, size.y - 4.0)
		var mine := i == picked
		var live := _open and picked < 0
		_plate(column, Ui.PLUM.lerp(color, 0.35) if mine else Ui.PLUM.darkened(0.0 if live else 0.35), color if mine or live else Color(Ui.MUTED, 0.3), 22, 6 if mine else 3)
		var foot := Vector2(column.get_center().x, size.y * 0.5 + side * 0.5)
		var up := side * LIFT * ease(_raised, 0.4) if i == right else 0.0
		if i == right:
			draw_circle(foot - Vector2(0, side * 0.2), side * 0.2, Color("37d6c4"), true, -1.0, true)
			draw_circle(foot - Vector2(side * 0.06, side * 0.27), side * 0.05, Color(1, 1, 1, 0.8), true, -1.0, true)
		if _cup:
			var faint := 1.0 if live or mine or i == right else 0.45
			draw_texture_rect(_cup, Rect2(foot - Vector2(side * 0.5, side + up), Vector2.ONE * side), false, Color(1, 1, 1, faint))
		if i == other:
			draw_circle(Vector2(column.get_center().x, column.end.y - 26.0), 13.0, other_color, true, -1.0, true)
