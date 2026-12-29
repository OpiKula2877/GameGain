class_name ResultScreen
extends PcScreen
## Výsledek rvačky: vítězi se svítí v okně, poražený má tmu a možná i Hulivu.

var _gains: Array[Counter] = []
var _clubs: Array[Counter] = [null, null]
var _event: Dictionary


## e je událost „vysledek“ z GameFlow, comment hláška moderátora.
func _init(e: Dictionary, players: Array[PlayerState], comment := "") -> void:
	super(960.0, 0.62)
	_event = e
	column.add_child(Ui.label(e.info.title, 28, Ui.MUTED))
	column.add_child(Ui.heading(verdict_text(e, players), 62, verdict_color(e)))
	var row := Ui.row(90)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_child(row)
	for p in 2:
		row.add_child(_side(p, players[p]))
	if comment != "":
		column.add_child(Ui.label(comment, 26))


static func won(e: Dictionary, player: int) -> bool:
	return e.result.success if e.info.kind == "coop" else e.result.winner == player


static func verdict_text(e: Dictionary, players: Array[PlayerState]) -> String:
	if e.info.kind == "coop":
		return "Povedlo se!" if e.result.success else "Společný průšvih"
	return "Remíza" if e.result.winner == -1 else "Vítěz: %s" % players[e.result.winner].name


static func verdict_color(e: Dictionary) -> Color:
	if e.info.kind == "coop":
		return Ui.LEAF if e.result.success else Ui.ROSE
	return Ui.CREAM if e.result.winner == -1 else Ui.PLAYER[e.result.winner]


## Kdo po rvačce hází Hulivou. Stejně to počítá Stake.settle.
static func rollers(e: Dictionary) -> Array:
	if e.stake == "prachy":
		return []
	if e.info.kind == "coop":
		return [] if e.result.success else [0, 1]
	return [] if e.result.winner == -1 else [1 - int(e.result.winner)]


func _side(p: int, who: PlayerState) -> Control:
	var tie: bool = _event.info.kind == "duel" and _event.result.winner == -1
	var bright := tie or won(_event, p)
	var col := Ui.column(12)
	col.custom_minimum_size.x = 380
	var window := Ui.portrait(who.pawn, 250.0 if bright else 200.0, Ui.PLAYER[p])
	window.lit = bright
	window.size_flags_vertical = Control.SIZE_SHRINK_END | Control.SIZE_EXPAND
	window.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(window)
	col.add_child(Ui.number(who.name, 26, Ui.PLAYER[p]))
	var gain := Ui.money(0, 60.0)
	gain.prefix = "+"
	gain.visible = _event.gains[p] != 0
	_gains.append(gain)
	var goods := Ui.row(26)
	goods.alignment = BoxContainer.ALIGNMENT_CENTER
	goods.add_child(gain)
	if clubs_shown()[p] > 0:
		# Palice je víc než prachy, proto je největší.
		_clubs[p] = Ui.clubs(0, 92.0)
		_clubs[p].prefix = "+"
		goods.add_child(_clubs[p])
	col.add_child(goods)
	var tag: Control = Ui.badge("Hází Hulivou", Ui.LEAF, 22) if rollers(_event).has(p) else Control.new()
	tag.custom_minimum_size.y = maxf(tag.custom_minimum_size.y, 40.0)
	col.add_child(tag)
	return col


## Palice, které minihra rozdala. Obvykle žádné.
func clubs_shown() -> Array:
	return _event.get("clubs", [0, 0])


## Prachy se připíšou, až se obrazovka rozsvítí.
func _ready() -> void:
	await get_tree().create_timer(0.5).timeout
	for p in 2:
		_gains[p].value = _event.gains[p]
		if _clubs[p]:
			_clubs[p].value = clubs_shown()[p]
