extends VBoxContainer
## Čtyři obrázky. Vzhled dodá větev s novým UI.

signal input(data: Dictionary)

var _title: Label
var _options: Array = []
var _tiles: Array[Button] = []


func _init() -> void:
	add_theme_constant_override("separation", 14)
	_title = Ui.label("", 24)
	add_child(_title)
	for i in 4:
		var b := Ui.button("", Ui.PLAYER[1], 90)
		b.size_flags_vertical = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func(): input.emit({choice = _options[i]}))
		add_child(b)
		_tiles.append(b)


func show_view(view: Dictionary) -> void:
	_options = view.options
	_title.text = "Vyber to samé co druhý"
	for i in 4:
		_tiles[i].text = _options[i]
		_tiles[i].disabled = view.has("mine") or view.phase != "vyber"
