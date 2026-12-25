class_name MinigameRegistry
## Seznam miniher. Každá má složku s logic.gd, phone.gd a pc.gd.

const IDS: Array[String] = ["serif", "pretahovana", "minove_pole", "telepatie", "malir"]


static func ids() -> Array[String]:
	return IDS


static func create(id: String) -> Minigame:
	return load("res://minihry/%s/logic.gd" % id).new()


static func phone_screen(id: String) -> Control:
	return load("res://minihry/%s/phone.gd" % id).new()


static func pc_screen(id: String) -> Control:
	return load("res://minihry/%s/pc.gd" % id).new()
