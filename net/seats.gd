class_name Seats
## Dvě sedadla. Sedadlo patří tokenu telefonu i po odpojení. Na jednom může sedět bot.

## Token a číslo spojení, pod kterými sedí bot. Žádný telefon takové mít nemůže.
const BOT := "bot"
const BOT_PEER := -1

## Před hrou bot uvolní místo druhému telefonu, uprostřed partie už ne.
var bot_yields := true

var _tokens: Array[String] = ["", ""]
var _peers: Array[int] = [0, 0]


func claim(token: String, peer: int) -> int:
	if token in ["", BOT]:
		return -1
	var seat := _tokens.find(token)
	if seat < 0:
		seat = _tokens.find("")
	if seat < 0 and bot_yields:
		seat = bot_seat()
	if seat < 0:
		return -1
	_tokens[seat] = token
	_peers[seat] = peer
	return seat


## Posadí bota na volné místo.
func seat_bot() -> void:
	var seat := _tokens.find("")
	if seat >= 0 and bot_seat() < 0:
		_tokens[seat] = BOT
		_peers[seat] = BOT_PEER


## Kde sedí bot, nebo -1.
func bot_seat() -> int:
	return _tokens.find(BOT)


func release(peer: int) -> int:
	var seat := player_of(peer)
	if seat >= 0:
		_peers[seat] = 0
	return seat


func peer_of(player: int) -> int:
	return _peers[player]


func player_of(peer: int) -> int:
	return _peers.find(peer) if peer != 0 else -1


func owns(player: int, token: String) -> bool:
	return token not in ["", BOT] and _tokens[player] == token


func tokens() -> Array[String]:
	return _tokens.duplicate()


## Usadí telefony tak, jak seděly v uložené partii, bez ohledu na pořadí připojení.
func arrange(saved: Array[String]) -> void:
	for i in 2:
		if saved[i] != "" and _tokens[1 - i] == saved[i]:
			_tokens.reverse()
			_peers.reverse()
			return


func all_connected() -> bool:
	return not _peers.has(0)


## Uvolní sedadla odpojených telefonů, aby si je mohl vzít jiný telefon. Bot sám nezůstane.
func forget_disconnected() -> void:
	for i in 2:
		if _peers[i] == 0:
			_tokens[i] = ""
	var bot := bot_seat()
	if bot >= 0 and _peers[1 - bot] == 0:
		_tokens[bot] = ""
		_peers[bot] = 0
