extends Minigame
## Garáže: oba tajně otevírají jednu z osmi garáží podle obrázku na vratech. Otevřené se pak zavřou
## napořád, takže výběr ubývá. Stačí 2 shody ze 4 pokusů.

## Při pěti pokusech by osm garáží došlo a poslední volba by byla vynucená shoda.
const ROUNDS := 4
const NEED := 2
const SECONDS := 9.0
const SHOW_SECONDS := 4.6
const COUNT := 8
## Obrázky na vratech, soubory ui/obrazky/vec_<id>.webp.
const PICTURES: Array[String] = ["kaktus", "houba", "palice", "kapr", "mina", "revolver", "lucerna", "strom", "gauc", "kachna",
		"sud", "cednik", "paleta", "konopi", "mince", "trpaslik", "krava", "pracka", "raketa", "zachod"]

var _choice: SecretChoice
## [{id, closed}] zleva doprava, nejdřív dolní řada.
var _garages: Array = []


func info() -> Dictionary:
	return {id = "garaze", title = "Garáže", kind = "coop", controls = ["vyber"],
			rules = "Oba tajně otevřete stejnou garáž. Stačí 2 shody ze 4. Mluvit se nesmí, funět ano."}


func setup(ctx: Dictionary) -> void:
	super(ctx)
	for id: String in shuffled(PICTURES, rng).slice(0, COUNT):
		_garages.append({id = id, closed = false})
	_choice = SecretChoice.new(rng, ROUNDS, NEED, SECONDS, SHOW_SECONDS)
	_choice.offer(_open())


func _open() -> Array[String]:
	var out: Array[String] = []
	for g: Dictionary in _garages:
		if not g.closed:
			out.append(g.id)
	return out


func handle_input(player: int, data: Dictionary) -> void:
	_choice.handle(player, data)


func tick(delta: float) -> void:
	var picked: Array = _choice.choices[0] + _choice.choices[1]
	if _choice.tick(delta) == "kolo":
		for g: Dictionary in _garages:
			g.closed = g.closed or picked.has(g.id)
		_choice.offer(_open())


func view_for(who: int) -> Dictionary:
	var v := _choice.view(who)
	if who == PC:
		v.garages = _garages.duplicate(true)
	return v


func result() -> Dictionary:
	return _choice.result()
