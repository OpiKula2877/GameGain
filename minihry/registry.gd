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


## Minihry pro oba hráče, které se losují na mapě. S botem jen ty, které bot umí.
static func pool(map: String, with_bot := false) -> Array[String]:
	var out := pick(_infos(), map, false)
	return out.filter(MinigameBot.exists) if with_bot else out


## Hry pro políčka Aktivita na mapě.
static func activities(map: String) -> Array[String]:
	return pick(_infos(), map, true)


## infos je slovník id → info().
static func pick(infos: Dictionary, map: String, solo: bool) -> Array[String]:
	var out: Array[String] = []
	for id: String in infos:
		var info: Dictionary = infos[id]
		if (info.kind == "solo") == solo and (not info.has("maps") or map in info.maps):
			out.append(id)
	return out


static func _infos() -> Dictionary:
	var out := {}
	for id in ids():
		out[id] = create(id).info()
	return out


static func create(id: String) -> Minigame:
	return load("res://minihry/%s/logic.gd" % id).new()


static func phone_screen(id: String) -> Control:
	return load("res://minihry/%s/phone.gd" % id).new()


static func pc_screen(id: String) -> Control:
	return load("res://minihry/%s/pc.gd" % id).new()
