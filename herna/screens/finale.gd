class_name FinaleScreen
extends PcScreen
## Finále krok po kroku: tabulka, tři bonusové Palice, součet.

var _names: Array[String]
var _step := 0.0


func _init(names: Array[String]) -> void:
	super(1000.0, 0.93)
	_names = names


func run(data: Dictionary) -> void:
	_page("Průběžné skóre")
	_table(data.before)
	await _wait(4.5)
	for b: Dictionary in data.bonuses:
		_page(b.title)
		var drum := Ui.label("A získává ji…", 32, Ui.MUTED)
		column.add_child(drum)
		await _wait(2.6)
		drum.queue_free()
		if b.winners.is_empty():
			column.add_child(Ui.label("Nikdo. Zaslouženě.", 54))
		else:
			var who: Array = b.winners.map(func(i): return _names[i])
			column.add_child(Ui.label(" a ".join(who), 64,
					Ui.PLAYER[b.winners[0]] if b.winners.size() == 1 else Ui.CREAM))
			column.add_child(Ui.label("%s: %d     +1 Palice" % [b.unit, b.value], 28, Ui.MUTED))
		await _wait(3.4)
	_page("Konečné skóre")
	_table(data.after)
	column.add_child(Ui.label("Naprostá shoda. Rozhodne Poslední šluk." if data.winner == -1
			else "Kdo je Král kopce? Ťukněte na telefonu.", 28, Ui.MUTED))


func _page(title: String) -> void:
	Ui.clear(column)
	column.add_child(Ui.label(title, 50, Ui.GOLD))


func _table(rows: Array) -> void:
	for i in 2:
		var row := Ui.row()
		for text: String in [_names[i], GameFlow.clubs_text(rows[i].clubs), "%d prachů" % rows[i].money]:
			var l := Ui.label(text, 34, Ui.PLAYER[i] if text == _names[i] else Ui.CREAM)
			l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(l)
		column.add_child(Ui.panel(row))


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout
