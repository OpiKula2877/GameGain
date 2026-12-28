class_name Moderator
## MC Bongo: vybírá hlášky k událostem. O Stopce mlčí, protože pro ni žádné hlášky nejsou.

var _last := {}


## Když má událost na dané mapě vlastní hlášky (klíč „vrchol_valhala“), vezmou se ty.
func line(key: String, player: String, opponent: String, map := "") -> String:
	var all: Dictionary = Data.read("moderator")
	if all.has("%s_%s" % [key, map]):
		key = "%s_%s" % [key, map]
	if not all.has(key):
		return ""
	var list: Array = all[key]
	var i := randi() % list.size()
	if i == _last.get(key, -1):
		i = (i + 1) % list.size()
	_last[key] = i
	return list[i].format({hrac = player, souper = opponent})
