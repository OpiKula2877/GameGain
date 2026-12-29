extends MinigameBot
## Bot ve výtahu: pustí tlačítko, když dojezd vychází na cílové patro. Začátečník se splete až o půl patra.

var _error := 0.0
var _holds := false
var _done := false


func _init(player := 0, skill := 0.6, seed := 0) -> void:
	super(player, skill, seed)
	_error = _rng.randfn() * _between(0.24, 0.06)


func pace() -> float:
	return 0.03


func act(phone: Dictionary, _pc: Dictionary) -> Array:
	if _done or phone.phase != "hra" or not _thought("start", 0.4, 1.2):
		return []
	var hold: bool = phone.height + phone.slide < phone.target + _error
	if hold == _holds:
		return []
	_holds = hold
	_done = not hold
	return [{hold = hold}]
