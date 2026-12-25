class_name Data
## Čtení textů a seznamů ze složky data.

static var _cache := {}


static func read(name: String) -> Variant:
	if not _cache.has(name):
		_cache[name] = JSON.parse_string(FileAccess.get_file_as_string("res://data/%s.json" % name))
	return _cache[name]


static func pawn(id: String) -> Dictionary:
	for p: Dictionary in read("postavy"):
		if p.id == id:
			return p
	return {}
