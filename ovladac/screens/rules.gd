extends PhoneScreen

var _title: Label
var _rules: Label
var _stake: Label
var _ok: Button


func _build() -> void:
	column.add_child(Ui.spacer())
	_title = Ui.label("", 40, Ui.LEAF)
	column.add_child(_title)
	_rules = Ui.label("", 24)
	column.add_child(_rules)
	_stake = Ui.label("", 24, Ui.GOLD)
	column.add_child(_stake)
	column.add_child(Ui.spacer())
	_ok = Ui.button("Jdeme na to", Ui.LEAF, 120)
	_ok.pressed.connect(func(): action.emit({a = "pripraven"}))
	column.add_child(_ok)


func show_view(view: Dictionary) -> void:
	_title.text = view.title
	_rules.text = view.rules
	_stake.text = view.stake
	_ok.disabled = view.ready
	_ok.text = "Čekáme na druhého" if view.ready else "Jdeme na to"
