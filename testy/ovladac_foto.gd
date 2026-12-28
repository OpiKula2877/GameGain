extends Ovladac
## Ovladač bez sítě a bez vlastního okna, jen na focení.


func _ready() -> void:
	_build()


## Ukáže obrazovku v daném stavu.
func pose(name: String, view: Dictionary) -> void:
	if name == "pripojeni":
		_show_screen("pripojeni", ConnectScreen)
		_pause.visible = false
		_player.visible = false
		if view.has("found"):
			_screen.add_host("192.168.1.20", "OBYVAK-PC")
		return
	_landscape = size.x > size.y
	_place_pause()
	var screen: String = view.get("screen", name)
	_show_screen(screen, SCREENS[screen])
	_pause.visible = screen not in ["pauza", "statistiky", "lobby"]
	_show_player(0 if screen not in ["lobby", "pauza"] else -1)
	_screen.show_view({player = 0}.merged(view))
