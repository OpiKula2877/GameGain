class_name TestCase
extends RefCounted
## Základ testů. Každá metoda test_* běží na nové instanci.

var failures: Array[String] = []
var tree: SceneTree


## Minihry pro tento běh. testy/vse.sh je dělí na díly přepínačem --dil=1/4.
static func games() -> Array[String]:
	var part := Main.option(OS.get_cmdline_user_args(), "dil", "0/1").split("/")
	var out: Array[String] = []
	var ids := MinigameRegistry.ids()
	for i in ids.size():
		if i % int(part[1]) == int(part[0]):
			out.append(ids[i])
	return out


func eq(actual: Variant, expected: Variant, note := "") -> void:
	if typeof(actual) != typeof(expected) or actual != expected:
		failures.append("%s čekáno %s, je %s" % [note, var_to_str(expected), var_to_str(actual)])


func ok(cond: bool, note := "") -> void:
	if not cond:
		failures.append("neplatí: %s" % note)
