class_name Moderator
## MC Bongo: vybírá hlášky k událostem. O Stopce mlčí, protože pro ni žádné hlášky nejsou.

var _last := {}


func line(key: String, player: String, opponent: String) -> String:
	var all: Dictionary = Data.read("moderator")
	if not all.has(key):
		return ""
	var list: Array = all[key]
	var i := randi() % list.size()
	if i == _last.get(key, -1):
		i = (i + 1) % list.size()
	_last[key] = i
	return list[i].format({hrac = player, souper = opponent})
