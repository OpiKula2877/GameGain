class_name PawnsScreen
extends PcScreen
## Přehlídka figurek, zatímco se vybírá na telefonech.

var _tags := {}


func _init() -> void:
	super(1180.0, 1.0)
	column.add_child(Ui.label("Vyberte si, kým dneska budete", 42, Ui.LEAF))
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 16)
	column.add_child(grid)
	for p: Dictionary in Data.read("postavy"):
		var card := Ui.column(4)
		card.add_child(PawnView.new(p.id))
		card.add_child(Ui.label(p.name, 24))
		card.add_child(Ui.label("„%s“" % p.line, 16, Ui.MUTED))
		var tag := Ui.label(" ", 18)
		card.add_child(tag)
		_tags[p.id] = tag
		var panel := Ui.panel(card, Ui.PLUM, 12)
		panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(panel)


func refresh(s: GameState) -> void:
	for id: String in _tags:
		_tags[id].text = " "
	for i in 2:
		if s.players[i].pawn != "":
			_tags[s.players[i].pawn].text = "bere hráč %d" % (i + 1)
			_tags[s.players[i].pawn].add_theme_color_override("font_color", Ui.PLAYER[i])
