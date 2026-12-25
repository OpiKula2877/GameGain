class_name StatsScreen
extends PcScreen

const ROWS := {"Palice": "clubs", "Prachy na konci": "money", "Vyděláno": "earned",
		"Utraceno": "spent", "Vyhrané minihry": "wins", "Hozené potahy": "puffs"}


func _init(s: GameState, winner: int) -> void:
	super(900.0, 0.8)
	column.add_child(Ui.label("KRÁL KOPCE", 28, Ui.MUTED))
	column.add_child(Ui.label(s.players[winner].name, 64, Ui.GOLD))
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 30)
	grid.add_theme_constant_override("v_separation", 8)
	var cells: Array = [["", Ui.MUTED], [s.players[0].name, Ui.PLAYER[0]], [s.players[1].name, Ui.PLAYER[1]]]
	for title: String in ROWS:
		cells.append([title, Ui.MUTED])
		for p in s.players:
			cells.append([str(p.get(ROWS[title])), Ui.CREAM])
	for c: Array in cells:
		var l := Ui.label(c[0], 26, c[1])
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.custom_minimum_size.x = 250
		grid.add_child(l)
	column.add_child(Ui.panel(grid))
	column.add_child(Ui.label("Odveta, nebo konec? Rozhodněte na telefonu.", 24, Ui.MUTED))
