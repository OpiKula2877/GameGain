class_name StatsScreen
extends PcScreen
## Konec večera: kdo vyhrál a co to koho stálo.

const ROWS := [["palice", "Palice", "clubs"], ["mince", "Prachy na konci", "money"], ["mince", "Vyděláno", "earned"],
		["mince", "Utraceno", "spent"], ["fajfka", "Vyhrané minihry", "wins"], ["brko", "Hozené potahy", "puffs"]]


func _init(s: GameState, winner: int) -> void:
	super(1120.0, 0.66)
	column.add_child(Ui.sign(MapKing.title(s.settings.get("map", "")).to_upper(), 104, Ui.GOLD))
	var body := Ui.row(40)
	column.add_child(body)
	var king := Ui.column(12)
	king.alignment = BoxContainer.ALIGNMENT_CENTER
	king.custom_minimum_size.x = 380
	king.add_child(Ui.center(Ui.portrait(s.players[winner].pawn, 300.0, Ui.PLAYER[winner])))
	king.add_child(Ui.heading(s.players[winner].name, 38, Ui.PLAYER[winner]))
	body.add_child(king)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 20)
	grid.add_theme_constant_override("v_separation", 8)
	for c: Control in [Control.new(), Control.new()]:
		grid.add_child(c)
	for p in 2:
		grid.add_child(Ui.center(Ui.portrait(s.players[p].pawn, 78.0, Ui.PLAYER[p])))
	for r: Array in ROWS:
		grid.add_child(Ui.picture(r[0], 38.0))
		var what := Ui.label(r[1], 25)
		what.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		what.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(what)
		for p in 2:
			var n := Ui.number(str(s.players[p].get(r[2])), 30, Ui.PLAYER[p])
			n.custom_minimum_size.x = 120
			grid.add_child(n)
	var panel := Ui.neon_panel(grid, Ui.NEON, 24)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(panel)
	column.add_child(Ui.label("Odveta, nebo konec? Rozhodněte na telefonu.", 26))
