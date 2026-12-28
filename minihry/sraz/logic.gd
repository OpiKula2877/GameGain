extends Minigame
## Kde se sejdem?: oba tajně píchnou do mapy náměstí. Stejné místo je setkání za 2 body, sousední za 1,
## protože se v mlze aspoň uslyší. Na úspěch stačí 3 body ze 3 srazů.
##
## Proti dohodě předem: místa stojí pravidelně dokola, takže žádné není „to uprostřed“ ani „to u silnice“.
## Každý telefon má mapu natočenou náhodně a nezávisle na druhém, takže každá domluva na směru vyjde
## přesně jako naslepo. PC mapu před odhalením vůbec nezná.

const ROUNDS := 3
const NEED := 3
const MEETING := 2
const HEARD := 1
const SECONDS := 10.0
const SHOW_SECONDS := 6.0
## Za jak dlouho po odhalení figurky doběhnou na místo. Do té doby telefon nic neprozradí.
const ARRIVE := 2.9
## Kolik míst je dokola náměstí.
const COUNT := 8
## Obrázky na mapě, soubory ui/obrazky/vec_<id>.webp.
const PLACES: Array[String] = ["lavicka", "houpacka", "piskoviste", "klepadlo", "kontejner", "stanek", "vecerka", "garaz", "trafacka",
		"zastavka", "prolezacka", "budka", "automat", "michacka", "chata", "bar", "hodiny", "pomnik"]

var _choice: SecretChoice
## Místa popořadě po obvodu, poslední sousedí s prvním.
var _places: Array[String] = []
## O kolik míst je mapa na kterém telefonu pootočená.
var _turns: Array[float] = [0.0, 0.0]
## Kde už někdo čekal, tam se příště nechodí.
var _used: Array = []


func info() -> Dictionary:
	return {id = "sraz", title = "Kde se sejdem?", kind = "coop", controls = ["vyber"],
			rules = "Oba tajně vyberte na mapě stejné místo. Setkání je za 2 body, sousední místo za 1. Stačí 3 body ze 3 srazů."}


func setup(ctx: Dictionary) -> void:
	super(ctx)
	_choice = SecretChoice.new(rng, ROUNDS, NEED, SECONDS, SHOW_SECONDS)
	_choice.best = MEETING
	# Funkce drží jen seznam míst. Kdyby držela hru, nikdy by se neuvolnila.
	var ring := _places
	_choice.score = func(a: Array, b: Array) -> int:
		var apart := posmod(ring.find(a[0]) - ring.find(b[0]), COUNT)
		return MEETING if apart == 0 else (HEARD if apart == 1 or apart == COUNT - 1 else 0)
	_new_map()


func _new_map() -> void:
	var free := PLACES.filter(func(id: String) -> bool: return not _used.has(id))
	_places.assign(shuffled(free, rng).slice(0, COUNT))
	for p in 2:
		_turns[p] = rng.randf() * COUNT
	_choice.offer(_places)


func handle_input(player: int, data: Dictionary) -> void:
	_choice.handle(player, data)


func tick(delta: float) -> void:
	var picked: Array = _choice.choices[0] + _choice.choices[1]
	if _choice.tick(delta) == "kolo":
		_used += picked
		_new_map()


func view_for(who: int) -> Dictionary:
	var v := _choice.view(who)
	v.erase("order")
	if who != PC:
		v.turn = _turns[who]
	if who != PC or v.phase != "volba":
		v.places = _places.duplicate()
	return v


func result() -> Dictionary:
	return _choice.result()
