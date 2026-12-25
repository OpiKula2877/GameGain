class_name HulivaDice
## Vážený čtyřstěn: 1 = 40 %, 2 = 30 %, 3 = 20 %, 4 = 10 %.

const WEIGHTS: Array[int] = [40, 30, 20, 10]


static func from_percent(p: int) -> int:
	var sum := 0
	for i in WEIGHTS.size():
		sum += WEIGHTS[i]
		if p < sum:
			return i + 1
	return WEIGHTS.size()


static func roll(rng: RandomNumberGenerator) -> int:
	return from_percent(rng.randi_range(0, 99))
