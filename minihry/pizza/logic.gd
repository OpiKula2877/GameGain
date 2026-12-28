extends Minigame
## Půlnoční pizza: oba tajně objednávají 3 z 8 přísad. Pizzy se složí přes sebe a počítá se,
## co mají společné. Stačí 5 společných přísad ze 3 pizz.

const ROUNDS := 3
const PICKS := 3
## Se čtyřmi by uspěla skoro půlka dvojic i naslepo.
const NEED := 5
const SECONDS := 13.0
const SHOW_SECONDS := 6.4
## Na jedné nabídce je tolik jídla a tolik nesmyslů. Mezi pizzami se nic neopakuje.
const FOOD_COUNT := 5
const STRANGE_COUNT := 3
## Obrázky ui/obrazky/vec_<id>.webp.
const FOOD: Array[String] = ["salam", "syr", "ananas", "oliva", "vejce", "chilli", "cibule", "rajce", "okurka", "klobasa",
		"krevet", "knedlik", "houba", "kapr", "konopi"]
const STRANGE: Array[String] = ["ponozka", "zuby", "kaktus", "kachna", "bota", "petarda", "mince", "mina", "palice"]

var _choice: SecretChoice
var _food: Array[String] = []
var _strange: Array[String] = []
## Nabídka na právě dělanou pizzu.
var _offer: Array[String] = []


func info() -> Dictionary:
	return {id = "pizza", title = "Půlnoční pizza", kind = "coop", controls = ["vyber"],
			rules = "Každý tajně vybere 3 přísady. Na třech pizzách se musíte shodnout aspoň v pěti."}


func setup(ctx: Dictionary) -> void:
	super(ctx)
	_food.assign(shuffled(FOOD, rng))
	_strange.assign(shuffled(STRANGE, rng))
	_choice = SecretChoice.new(rng, ROUNDS, NEED, SECONDS, SHOW_SECONDS)
	_choice.count = PICKS
	_choice.best = PICKS
	_choice.score = func(a: Array, b: Array) -> int: return shared(a, b).size()
	_deal()


static func shared(a: Array, b: Array) -> Array:
	return a.filter(func(id: String) -> bool: return b.has(id))


func _deal() -> void:
	var i := _choice.index
	_offer.assign(shuffled(_food.slice(i * FOOD_COUNT, (i + 1) * FOOD_COUNT)
			+ _strange.slice(i * STRANGE_COUNT, (i + 1) * STRANGE_COUNT), rng))
	_choice.offer(_offer)


func handle_input(player: int, data: Dictionary) -> void:
	_choice.handle(player, data)


func tick(delta: float) -> void:
	if _choice.tick(delta) == "kolo":
		_deal()


func view_for(who: int) -> Dictionary:
	var v := _choice.view(who)
	if who == PC:
		v.offer = _offer.duplicate()
	return v


func result() -> Dictionary:
	return _choice.result()
