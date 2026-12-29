class_name BotTaste
## Stálý vkus bota ve hrách, kde mají oba tajně vybrat totéž. Člověk se ho může naučit.

## Skupiny od nejoblíbenější. Uvnitř skupiny rozhoduje pořadí.
const THINGS: Array = [
	["konopi", "houba", "kaktus", "strom"],
	["ananas", "vejce", "knedlik", "klobasa"],
	["kapr", "krava", "kachna", "chobotnice", "krab", "motyl", "netopyr", "pavouk"],
	["babka", "trpaslik", "palice", "sud", "gauc", "revolver", "mince", "mina", "zachod", "lucerna", "chata", "raketa"],
]
const THINGS_TIP := "Bot bere nejdřív rostliny, pak jídlo, pak zvířata. Věci až nakonec."

const FOOD: Array = [
	["salam", "klobasa", "krevet", "kapr"],
	["syr", "vejce", "knedlik"],
	["houba", "cibule", "rajce", "chilli", "okurka", "oliva", "ananas", "konopi"],
]
const FOOD_TIP := "Bot chce nejdřív maso a ryby, pak sýr, vejce a knedlík, pak zeleninu. Boty nejí."

const PLACES: Array = [
	["vecerka", "stanek", "bar", "automat"],
	["lavicka", "zastavka", "chata"],
	["houpacka", "prolezacka", "piskoviste"],
]
const PLACES_TIP := "Bot jde nejdřív tam, kde se něco koupí, pak kde se dá sednout, pak na hřiště."


## Seřadí nabídku podle vkusu. Co ve skupinách není, je na konci podle abecedy.
static func ranked(options: Array, groups: Array) -> Array:
	var out := []
	for group: Array in groups:
		out.append_array(group.filter(func(id: String) -> bool: return options.has(id)))
	var rest := options.filter(func(id: String) -> bool: return not out.has(id))
	rest.sort()
	return out + rest


## Vybere nejlepší, slabší bot občas sáhne vedle.
static func pick(options: Array, groups: Array, skill: float, rng: RandomNumberGenerator) -> String:
	var list := ranked(options, groups)
	while list.size() > 1 and rng.randf() > lerpf(0.8, 1.0, skill):
		list.pop_front()
	return list[0]
