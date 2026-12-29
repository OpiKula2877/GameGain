class_name ValhallaActivity
extends SceneScreen
## Společné pro aktivity ve Valhale: hraje jeden, výsledek je 0 až 3 body.

const VERDICTS: Array[String] = ["Ódin se dívá jinam", "Jeden bod", "Dva body", "Tři body!"]

var _view := {}


## Číslo toho, kdo je na tahu. Scéna se staví dřív, než přijde první pohled.
func _who() -> int:
	return game.active_player if game else 0


## Jmenovka, čas a vyhlášení. seconds je časový strop hry.
func _show_activity(view: Dictionary, seconds: float, help: String) -> void:
	_view = view
	title(game.info().title if game else "")
	corner(_who(), "")
	var playing: bool = view.phase == "hra"
	clock(view.left if playing else -1.0, seconds)
	note(help if view.phase in ["priprava", "hra"] else "")
	if view.phase in ["vysledek", "konec"]:
		present({points = view.points}, VERDICTS[view.points])
