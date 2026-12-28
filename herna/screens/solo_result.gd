class_name SoloResultScreen
extends PcScreen
## Konec aktivity pro jednoho: figurka v okně, až tři hvězdy a prachy.

const VERDICTS: Array[String] = ["Nic. Ale hezký pokus.", "Aspoň něco", "Slušný výkon", "Čistá práce!"]
const MOST := 3

var _stars: Array[TextureRect] = []
var _gain: Counter
var _event: Dictionary


## e je událost „aktivita_konec“ z GameFlow, comment hláška moderátora.
func _init(e: Dictionary, who: PlayerState, comment := "") -> void:
	super(900.0, 0.62)
	_event = e
	var points: int = e.points
	column.add_child(Ui.label(e.info.title, 28, Ui.MUTED))
	column.add_child(Ui.heading(VERDICTS[clampi(points, 0, MOST)], 58, Ui.GOLD if points > 0 else Ui.ROSE))
	var window := Ui.portrait(who.pawn, 190.0, Ui.PLAYER[e.player])
	window.lit = points > 0
	column.add_child(Ui.center(window))
	column.add_child(Ui.number(who.name, 26, Ui.PLAYER[e.player]))
	var row := Ui.row(18)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	for i in MOST:
		var star := Ui.picture("hvezda", 104.0)
		star.modulate = Color(0.24, 0.2, 0.36)
		row.add_child(star)
		_stars.append(star)
	column.add_child(row)
	_gain = Ui.money(0, 60.0)
	_gain.prefix = "+"
	_gain.visible = e.amount > 0
	column.add_child(Ui.center(_gain))
	if comment != "":
		column.add_child(Ui.label(comment, 26))


## Hvězdy se rozsvítí jedna po druhé, pak přistanou prachy. Celé trvá do 3 s.
func run() -> void:
	await get_tree().create_timer(0.35).timeout
	for i in _event.points:
		_light(i)
		await get_tree().create_timer(0.25).timeout
	_gain.value = _event.amount
	await get_tree().create_timer(1.8).timeout


func show_all() -> void:
	for i in _event.points:
		_light(i)
	_gain.value = _event.amount


func stars_lit() -> int:
	return _stars.filter(func(s: TextureRect) -> bool: return s.modulate == Color.WHITE).size()


func _light(i: int) -> void:
	_stars[i].modulate = Color.WHITE
	Ui.pop(_stars[i], 1.5)
