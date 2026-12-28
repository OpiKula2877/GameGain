class_name PhoneScreen
extends MarginContainer
## Základ obrazovky telefonu. Potomek postaví prvky v _build() a obnoví je v show_view().

signal action(data: Dictionary)

## Výška horní lišty s hráčem a pauzou, obsah začíná pod ní.
const TOP := 62
const TOP_WIDE := 58

var column: VBoxContainer
## Telefon leží na šířku.
var wide := false


func _init() -> void:
	column = Ui.column()
	add_child(column)
	_margins()
	_build()


func _margins() -> void:
	for side in ["left", "right", "top", "bottom"]:
		add_theme_constant_override("margin_" + side, 20)
	add_theme_constant_override("margin_top", TOP_WIDE if wide else TOP)
	if wide:
		add_theme_constant_override("margin_bottom", 14)


func _build() -> void:
	pass


func show_view(_view: Dictionary) -> void:
	pass


## Kolik místa je na displeji. Mění ho otočení telefonu i klávesnice.
func set_room(room: Vector2) -> void:
	if (room.x > room.y) != wide:
		wide = room.x > room.y
		_margins()
		_turned()


## Obrazovky, které umějí ležet na šířku, tady přeskládají prvky.
func _turned() -> void:
	pass


## Obrázek, který vyplní volné místo a na dlouhém displeji vyroste.
func hero(name: String, least := 120.0) -> TextureRect:
	var p := Ui.picture(name, least)
	p.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return p
