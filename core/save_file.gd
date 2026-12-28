class_name SaveFile
## Uložená partie: hlavička, otisk a data. Poškozený soubor se pozná dřív, než se čte.

const PATH := "user://hra.sav"
const MAGIC := "HULIVA"

## Zkoušky přes testy/play.gd ukládají jinam, aby nepřepsaly rozehranou partii.
static var default_path := PATH


static func write(s: GameState, path := default_path) -> Error:
	return store(path, s.to_dict())


static func store(path: String, d: Dictionary) -> Error:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return FileAccess.get_open_error()
	var data := var_to_bytes(d)
	f.store_buffer(MAGIC.to_ascii_buffer())
	f.store_buffer(_hash(data))
	f.store_buffer(data)
	return OK


## Vrátí null, když partie chybí, je poškozená nebo z jiné verze.
static func read(path := default_path) -> GameState:
	var d := fetch(path)
	return null if d.is_empty() else GameState.from_dict(d)


## Uložený slovník, nebo prázdný, když soubor chybí či je poškozený.
static func fetch(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var all := FileAccess.get_file_as_bytes(path)
	var head := MAGIC.length()
	if all.size() <= head + 32 or all.slice(0, head) != MAGIC.to_ascii_buffer():
		return {}
	var data := all.slice(head + 32)
	if _hash(data) != all.slice(head, head + 32):
		return {}
	var d: Variant = bytes_to_var(data)
	return d if d is Dictionary else {}


static func clear(path := default_path) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)


static func _hash(data: PackedByteArray) -> PackedByteArray:
	var h := HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	h.update(data)
	return h.finish()
