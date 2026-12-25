extends PhoneScreen

var _title: Label
var _text: Label
var _area: FlingArea


func _build() -> void:
	_title = Ui.label("", 38, Ui.GOLD)
	column.add_child(_title)
	_text = Ui.label("", 22, Ui.MUTED)
	column.add_child(_text)
	_area = FlingArea.new()
	_area.flung.connect(func(_strength):
		_area.enabled = false
		Input.vibrate_handheld(60)
		action.emit({a = "hod"}))
	column.add_child(_area)


func show_view(view: Dictionary) -> void:
	_title.text = view.title
	_text.text = view.text
	_area.enabled = true
