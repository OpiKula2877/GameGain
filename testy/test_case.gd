class_name TestCase
extends RefCounted
## Základ testů. Každá metoda test_* běží na nové instanci.

var failures: Array[String] = []
var tree: SceneTree


func eq(actual: Variant, expected: Variant, note := "") -> void:
	if typeof(actual) != typeof(expected) or actual != expected:
		failures.append("%s čekáno %s, je %s" % [note, var_to_str(expected), var_to_str(actual)])


func ok(cond: bool, note := "") -> void:
	if not cond:
		failures.append("neplatí: %s" % note)
