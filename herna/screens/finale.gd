class_name FinaleScreen
extends PcScreen
## Finále krok po kroku: tabulka, tři bonusové Palice, součet.

const ICONS := {zhulenec = "brko", prachova = "mince", rvackova = "fajfka", rozhazovacna = "mince"}

var _players: Array[PlayerState]
var _king: String


func _init(players: Array[PlayerState], king := "Král kopce") -> void:
	super(1040.0, 0.72)
	_players = players
	_king = king


func run(data: Dictionary) -> void:
	_page("Průběžné skóre")
	_table(data.before)
	await _wait(4.5)
	for b: Dictionary in data.bonuses:
		await _bonus(b)
	_page("Konečné skóre")
	_table(data.after)
	column.add_child(Ui.label("Naprostá shoda. Rozhodne Poslední šluk." if data.winner == -1
			else "Kdo je %s? Ťukněte na telefonu." % _king, 30))


## Obě okna jsou zhasnutá, dokud se neví. Pak se vítězi rozsvítí.
func _bonus(b: Dictionary) -> void:
	_page(b.title)
	var row := Ui.row(110)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_child(row)
	var sides: Array[Dictionary] = []
	for p in 2:
		var col := Ui.column(10)
		var window := Ui.portrait(_players[p].pawn, 210.0, Ui.PLAYER[p])
		window.lit = false
		col.add_child(Ui.center(window))
		col.add_child(Ui.number(_players[p].name, 24, Ui.PLAYER[p]))
		var prize := Ui.clubs(1, 64.0)
		prize.prefix = "+"
		prize.modulate.a = 0.0
		col.add_child(Ui.center(prize))
		row.add_child(col)
		sides.append({window = window, prize = prize})
	var verdict := Ui.row(12)
	verdict.alignment = BoxContainer.ALIGNMENT_CENTER
	verdict.custom_minimum_size.y = 48
	column.add_child(verdict)
	verdict.add_child(Ui.label_line("A svítí se u…", 28, Ui.MUTED))
	await _wait(2.4)
	Ui.clear(verdict)
	if b.winners.is_empty():
		verdict.add_child(Ui.label_line("Nikde. Zaslouženě.", 32))
	else:
		verdict.add_child(Ui.picture(ICONS.get(b.id, "palice"), 42.0))
		verdict.add_child(Ui.label_line("%s: %d" % [b.unit, b.value], 30))
	for p: int in b.winners:
		sides[p].window.lit = true
		sides[p].prize.modulate.a = 1.0
		Ui.pop(sides[p].window, 0.85)
		Ui.pop(sides[p].prize)
	await _wait(3.2)


func _page(title: String) -> void:
	Ui.clear(column)
	column.add_child(Ui.heading(title, 56))


func _table(rows: Array) -> void:
	for i in 2:
		var row := Ui.row(24)
		row.add_child(Ui.portrait(_players[i].pawn, 110.0, Ui.PLAYER[i]))
		var who := Ui.heading(_players[i].name, 34, Ui.PLAYER[i])
		who.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(who)
		for c: Control in [Ui.clubs(rows[i].clubs, 72.0), Ui.money(rows[i].money, 56.0)]:
			c.custom_minimum_size.x = 170
			row.add_child(c)
		column.add_child(Ui.neon_panel(row, Ui.PLAYER[i], 22))


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout
