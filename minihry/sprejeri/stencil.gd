class_name SprayStencil
extends RefCounted
## Šablony na zeď. Obrázek je přes obě půlky, levou stříká první a pravou druhý. Kreslí je telefon i PC,
## proto jsou spočítané a ne namalované.

## Mřížka jedné půlky.
const W := 20
const H := 25
const KINDS: Array[String] = ["srdce", "hvezda", "ryba", "duch", "kocka", "koruna"]


## Je bod v šabloně? x je −1,6 až 1,6 přes celou zeď, y −1 dole až 1 nahoře.
static func inside(kind: String, x: float, y: float) -> bool:
	var p := Vector2(x, y)
	match kind:
		"srdce":
			var a := x / 1.05
			var b := y / 0.78 + 0.08
			return pow(a * a + b * b - 1.0, 3.0) - a * a * b * b * b < 0.0
		"hvezda":
			var turn := fposmod(atan2(x, y + 0.06) + PI / 5.0, TAU / 5.0) - PI / 5.0
			var r := Vector2(x, y + 0.06).length()
			# Hrana mezi hrotem a zářezem je rovná.
			var tip := Vector2(0.0, 0.96)
			var dent := Vector2(sin(PI / 5.0), cos(PI / 5.0)) * 0.5
			var q := Vector2(absf(sin(turn)), cos(turn)) * r
			return (dent - tip).cross(q - tip) <= 0.0
		"ryba":
			var body := Vector2((x + 0.25) / 1.05, y / 0.68).length() < 1.0
			var tail := x > 0.55 and x < 1.4 and absf(y) < (x - 0.45) * 0.8
			return (body or tail) and p.distance_to(Vector2(-0.75, 0.16)) > 0.15
		"duch":
			var head := Vector2(x / 0.85, (y - 0.1) / 0.78).length() < 1.0 and y > 0.1
			var skirt := absf(x) < 0.85 and y <= 0.1 and y > -0.72 + 0.16 * cos(x * 11.0)
			return (head or skirt) and minf(p.distance_to(Vector2(-0.33, 0.25)), p.distance_to(Vector2(0.33, 0.25))) > 0.16
		"kocka":
			var face := Vector2(x / 0.98, (y + 0.18) / 0.7).length() < 1.0
			var ear := absf(x) > 0.2 and absf(x) < 0.9 and y > 0.0 and y < 0.92 - absf(absf(x) - 0.68) * 1.9
			return (face or ear) and minf(p.distance_to(Vector2(-0.4, -0.05)), p.distance_to(Vector2(0.4, -0.05))) > 0.15
		_:
			var base := absf(x) < 1.1 and y > -0.72 and y <= -0.2
			var teeth := absf(x) < 1.1 and y > -0.21 and y < 0.75 - 1.75 * absf(fposmod(x + 0.367, 0.733) - 0.367)
			return base or teeth


## Pole mřížky na souřadnice šablony. Počítá se střed políčka, y v mřížce roste dolů.
static func spot(half: int, cell: Vector2) -> Vector2:
	return Vector2((cell.x + half * W) / W * 1.6 - 1.6, 1.0 - cell.y / H * 2.0)


## Políčka jedné půlky: 1 patří do obrázku, 2 je hned vedle a odpouští se, 0 je mimo.
static func cells(kind: String, half: int) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(W * H)
	for i in W * H:
		var at := spot(half, Vector2(i % W, i / W) + Vector2(0.5, 0.5))
		out[i] = int(inside(kind, at.x, at.y))
	for i in W * H:
		if out[i] == 0 and _beside(out, i % W, i / W):
			out[i] = 2
	return out


static func _beside(cells_: PackedByteArray, x: int, y: int) -> bool:
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			var a := x + dx
			var b := y + dy
			if a >= 0 and a < W and b >= 0 and b < H and cells_[b * W + a] == 1:
				return true
	return false
