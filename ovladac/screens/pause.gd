extends PhoneScreen

var _text: Label
var _resume: Button


func _build() -> void:
	column.add_child(Ui.spacer())
	var sign := Ui.sign("PAUZA", 92, Ui.GOLD)
	sign.dead = [3]
	column.add_child(sign)
	_text = Ui.label("", 26)
	column.add_child(_text)
	column.add_child(Ui.spacer())
	_resume = Ui.button("Pokračovat", Ui.LEAF, 120)
	_resume.pressed.connect(func(): action.emit({a = "pauza"}))
	column.add_child(_resume)


func _turned() -> void:
	column.add_theme_constant_override("separation", 6 if wide else 16)
	_resume.custom_minimum_size = Vector2(380, 92) if wide else Vector2(0, 120)
	_resume.size_flags_horizontal = Control.SIZE_SHRINK_CENTER if wide else Control.SIZE_FILL


func show_view(view: Dictionary) -> void:
	var missing: String = view.get("waiting_for", "")
	_resume.visible = missing == ""
	_text.text = "Dejte si vodu." if missing == "" else "Čeká se, až se vrátí %s." % missing
