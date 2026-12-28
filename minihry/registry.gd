class_name MinigameRegistry
## Seznam miniher podle složek. Každá složka má logic.gd, phone.gd a pc.gd.

static var _ids: Array[String] = []


static func ids() -> Array[String]:
	if _ids.is_empty():
		# ResourceLoader vidí složky i v hotovém programu, kde jsou skripty přejmenované.
		for name in ResourceLoader.list_directory("res://minihry"):
			var id := name.trim_suffix("/")
			if name.ends_with("/") and ResourceLoader.exists("res://minihry/%s/logic.gd" % id):
				_ids.append(id)
		_ids.sort()
	return _ids


static func create(id: String) -> Minigame:
	return load("res://minihry/%s/logic.gd" % id).new()


static func phone_screen(id: String) -> Control:
	return load("res://minihry/%s/phone.gd" % id).new()


static func pc_screen(id: String) -> Control:
	return load("res://minihry/%s/pc.gd" % id).new()
