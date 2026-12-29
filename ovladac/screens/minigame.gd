extends PhoneScreen
## Obal minihry: vloží její obrazovku a předává vstupy.

var _id := ""
var _game: Control


func show_view(view: Dictionary) -> void:
	if view.id != _id:
		_id = view.id
		Ui.clear(column)
		_game = MinigameRegistry.phone_screen(_id)
		_game.size_flags_vertical = Control.SIZE_EXPAND_FILL
		_game.input.connect(func(data: Dictionary): action.emit({a = "vstup", data = data}))
		column.add_child(_game)
	# Číslo hráče potřebují hry, kde pohled ukazuje oba.
	_game.show_view(view.game.merged({me = view.player}))
