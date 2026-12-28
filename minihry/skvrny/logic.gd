extends Minigame
## Skvrny: na papíře je skvrna zkřížená ze dvou obrázků ze šesti. Oba tajně řeknou, co v ní vidí.
## Důležitá je shoda, ne pravda. Stačí 3 shody z 5.

const ROUNDS := 5
const NEED := 3
const SECONDS := 7.8
const SHOW_SECONDS := 4.2
const COUNT := 6
## O kolik smí silnější obrázek převládat. Při polovině by se volilo mincí, výš by to bylo jasné hned.
const MIX_MIN := 0.53
const MIX_MAX := 0.6
## Obrázky ui/obrazky/vec_<id>.webp, které mají i po zrcadlení poznatelný obrys.
const PICTURES: Array[String] = ["kaktus", "houba", "mina", "lucerna", "strom", "konopi", "trpaslik", "raketa", "ananas", "zuby",
		"kapr", "zachod", "kachna", "krava", "vejce", "netopyr", "krab", "chobotnice", "lebka", "motyl", "pavouk"]

var _choice: SecretChoice
var _pictures: Array[String] = []
## {a, b, mix, seed}: a je silnější obrázek, mix jeho podíl, seed kaňky okolo.
var _blot := {}


func info() -> Dictionary:
	return {id = "skvrny", title = "Skvrny", kind = "coop", controls = ["vyber"],
			rules = "Co je na skvrně? Oba tajně vyberte stejný obrázek. Stačí 3 shody z 5, pravda doktora nezajímá."}


func setup(ctx: Dictionary) -> void:
	super(ctx)
	_pictures.assign(shuffled(PICTURES, rng))
	_choice = SecretChoice.new(rng, ROUNDS, NEED, SECONDS, SHOW_SECONDS)
	_deal()


## Rodiče skvrn se za hru neopakují, zbytek nabídky je z ostatních obrázků.
func _deal() -> void:
	var i := _choice.index * 2
	var ids: Array[String] = _pictures.slice(i, i + 2)
	ids.append_array(shuffled(_pictures.slice(0, i) + _pictures.slice(i + 2), rng).slice(0, COUNT - 2))
	_blot = {a = ids[0], b = ids[1], mix = rng.randf_range(MIX_MIN, MIX_MAX), seed = rng.randf_range(0.0, 50.0)}
	_choice.offer(ids)


func handle_input(player: int, data: Dictionary) -> void:
	_choice.handle(player, data)


func tick(delta: float) -> void:
	if _choice.tick(delta) == "kolo":
		_deal()


func view_for(who: int) -> Dictionary:
	var v := _choice.view(who)
	if who == PC:
		v.blot = _blot.duplicate()
	return v


func result() -> Dictionary:
	return _choice.result()
