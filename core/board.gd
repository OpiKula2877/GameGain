class_name Board
## Cesta na kopec. Index 0 je start, poslední je vrchol.

## Dočasné podíly: zbylé druhy políček přijdou v etapě 4.
const WEIGHTS := {"vyplata": 58, "pokuta": 20, "klid": 15, "huliva": 7}
const STANDS := {30: 3, 45: 4, 60: 6}

var fields: Array[String] = []
var stands: Array[int] = []


static func generate(length: int, rng: RandomNumberGenerator) -> Board:
	var b := Board.new()
	b.fields.append("start")
	for i in length - 1:
		b.fields.append(_pick(rng))
	b.fields.append("vrchol")
	var count: int = STANDS.get(length, maxi(1, length / 10))
	for i in range(1, count + 1):
		b.stands.append(roundi(i * length / float(count + 1)))
	return b


func top() -> int:
	return fields.size() - 1


## Stánky, kterými hráč projde nebo na nich skončí: from < pozice <= to.
func stands_between(from: int, to: int) -> Array[int]:
	var out: Array[int] = []
	for i in stands.size():
		if from < stands[i] and stands[i] <= to:
			out.append(i)
	return out


static func _pick(rng: RandomNumberGenerator) -> String:
	var r := rng.randi_range(0, 99)
	for kind: String in WEIGHTS:
		r -= WEIGHTS[kind]
		if r < 0:
			return kind
	return "vyplata"
