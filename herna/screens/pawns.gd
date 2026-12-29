class_name PawnsScreen
extends PcScreen
## Přehlídka figurek, zatímco se vybírá na telefonech.

var _cards := {}


func _init() -> void:
	# Pravý dolní roh patří tlačítku celé obrazovky.
	super(1110.0, 1.0)
	column.add_theme_constant_override("separation", 14)
	column.add_child(Ui.heading("Kým dneska budete?", 46))
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 18)
	column.add_child(grid)
	for p: Dictionary in Data.read("postavy"):
		var card := Ui.column(2)
		var view := PawnView.new(p.id, 172)
		card.add_child(view)
		card.add_child(Ui.number(p.name, 22))
		card.add_child(Ui.label("„%s“" % p.line, 17, Ui.MUTED))
		var panel := Ui.neon_panel(card, Ui.NEON, 14, false)
		panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(panel)
		var tag := Control.new()
		tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
		view.add_child(tag)
		_cards[p.id] = {panel = panel, tag = tag, owner = -1}


func refresh(s: GameState) -> void:
	for id: String in _cards:
		var owner := -1
		for i in 2:
			if s.players[i].pawn == id:
				owner = i
		var card: Dictionary = _cards[id]
		if owner == card.owner:
			continue
		card.owner = owner
		card.panel.add_theme_stylebox_override("panel", Ui.neon(Ui.PLAYER[owner] if owner >= 0 else Ui.NEON,
				Color(Ui.NIGHT, 0.94), 14, owner >= 0))
		Ui.clear(card.tag)
		if owner >= 0:
			var badge := Ui.badge("Hráč %d" % (owner + 1), Ui.PLAYER[owner], 20)
			badge.position = Vector2(8, 8)
			card.tag.add_child(badge)
			Ui.pop(badge)
