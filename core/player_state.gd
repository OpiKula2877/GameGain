class_name PlayerState

const FIELDS: Array[String] = ["name", "pawn", "pos", "money", "clubs", "puffs", "earned",
		"spent", "wins", "events", "at_top"]

var name := ""
var pawn := ""
var pos := 0
var money := 10
var clubs := 0
## Součet hozených čísel, ne skutečně vykouřených potahů.
var puffs := 0
var earned := 0
var spent := 0
var wins := 0
var events := 0
var at_top := false


func to_dict() -> Dictionary:
	var d := {}
	for f in FIELDS:
		d[f] = get(f)
	return d


static func from_dict(d: Dictionary) -> PlayerState:
	var p := PlayerState.new()
	for f in FIELDS:
		p.set(f, d[f])
	return p
