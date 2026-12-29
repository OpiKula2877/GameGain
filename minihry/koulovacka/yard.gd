class_name KoulovackaYard
extends RefCounted
## Půdorys zasněženého dvora: příkop uprostřed, barikády z bloků a hromady sněhu. Je souměrný zleva doprava.

const HALF := Vector2(7.2, 3.8)
## Polovina příkopu, přes který se nechodí.
const GAP := 0.8

const BLOCK := Vector2(0.6, 0.7)
const BLOCKS: Array[Vector2] = [
	Vector2(-2.9, -2.75), Vector2(-2.9, -2.05), Vector2(-2.9, -1.35), Vector2(-2.9, 1.35), Vector2(-2.9, 2.05), Vector2(-2.9, 2.75),
	Vector2(-4.6, -0.7), Vector2(-4.6, 0.0), Vector2(-4.6, 0.7),
	Vector2(2.9, -2.75), Vector2(2.9, -2.05), Vector2(2.9, -1.35), Vector2(2.9, 1.35), Vector2(2.9, 2.05), Vector2(2.9, 2.75),
	Vector2(4.6, -0.7), Vector2(4.6, 0.0), Vector2(4.6, 0.7),
]
## Hromady leží mimo kryt, takže se pro sníh musí ven.
const PILES: Array[Vector2] = [
	Vector2(-1.7, 0.0), Vector2(-6.3, -2.9), Vector2(-6.3, 2.9),
	Vector2(1.7, 0.0), Vector2(6.3, -2.9), Vector2(6.3, 2.9),
]


static func rect_of(i: int) -> Rect2:
	return Rect2(BLOCKS[i] - BLOCK / 2.0, BLOCK)


## Vytlačí kruh ze stojících bloků. blocks jsou zbývající životy.
static func push_out(at: Vector2, radius: float, blocks: Array) -> Vector2:
	for n in 3:
		for i in BLOCKS.size():
			if blocks[i] <= 0:
				continue
			var r := rect_of(i)
			var edge := at.clamp(r.position, r.end)
			var gap := at.distance_to(edge)
			if gap >= radius:
				continue
			if gap > 0.0001:
				at = edge + (at - edge) / gap * radius
			else:
				# Uvnitř bloku: ven nejbližší stranou.
				var off := at - BLOCKS[i]
				if BLOCK.x / 2.0 - absf(off.x) < BLOCK.y / 2.0 - absf(off.y):
					at.x = BLOCKS[i].x + (BLOCK.x / 2.0 + radius) * (1.0 if off.x >= 0.0 else -1.0)
				else:
					at.y = BLOCKS[i].y + (BLOCK.y / 2.0 + radius) * (1.0 if off.y >= 0.0 else -1.0)
	return at


## Drží hráče na jeho půlce.
static func keep_inside(at: Vector2, radius: float, player: int) -> Vector2:
	var side := -1.0 if player == 0 else 1.0
	at.x = side * clampf(at.x * side, GAP + radius, HALF.x - radius)
	at.y = clampf(at.y, -HALF.y + radius, HALF.y - radius)
	return at


## Index bloku, do kterého v daném místě koule narazí, −1 žádný.
static func block_at(at: Vector2, radius: float, blocks: Array) -> int:
	for i in BLOCKS.size():
		if blocks[i] > 0 and rect_of(i).grow(radius).has_point(at):
			return i
	return -1
