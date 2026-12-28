class_name PairMemory
## Co si hra pamatuje o dvojici telefonů mezi partiemi: vylosované minihry a role.
## Údaje o hráči mají v paměti minihry klíč last_* a hodnotu 0 nebo 1.

const PATH := "user://dvojice.sav"

static var default_path := PATH


static func write(s: GameState, path := default_path) -> Error:
	var all := SaveFile.fetch(path)
	all[_key(s.tokens)] = {
		used = Array(s.used_minigames),
		memory = _seated(s.minigame_memory, _is_reversed(s.tokens)),
	}
	return SaveFile.store(path, all)


## Doplní do nové partie, na čem dvojice minule skončila.
static func recall(s: GameState, path := default_path) -> void:
	var saved: Variant = SaveFile.fetch(path).get(_key(s.tokens))
	if saved is Dictionary and saved.get("used") is Array and saved.get("memory") is Dictionary:
		s.used_minigames.assign(saved.used)
		s.minigame_memory = _seated(saved.memory, _is_reversed(s.tokens))


static func _key(tokens: Array[String]) -> String:
	return "%s %s" % ([tokens[1], tokens[0]] if _is_reversed(tokens) else tokens)


static func _is_reversed(tokens: Array[String]) -> bool:
	return tokens[0] > tokens[1]


## Kopie paměti. Při prohozených sedadlech přečísluje hráče.
static func _seated(memory: Dictionary, reversed: bool) -> Dictionary:
	var out := memory.duplicate(true)
	if reversed:
		for game: Dictionary in out.values():
			for key: String in game:
				if key.begins_with("last_"):
					game[key] = 1 - int(game[key])
	return out
