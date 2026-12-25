extends PhoneScreen

var _text: Label
var _resume: Button


func _build() -> void:
	column.add_child(Ui.spacer())
	column.add_child(Ui.label("Pauza", 56, Ui.GOLD))
	_text = Ui.label("", 24, Ui.MUTED)
	column.add_child(_text)
	column.add_child(Ui.spacer())
	_resume = Ui.button("Pokračovat")
	_resume.pressed.connect(func(): action.emit({a = "pauza"}))
	column.add_child(_resume)


func show_view(view: Dictionary) -> void:
	var missing: String = view.get("waiting_for", "")
	_resume.visible = missing == ""
	_text.text = "Dejte si vodu." if missing == "" else "Čeká se, až se vrátí %s." % missing
