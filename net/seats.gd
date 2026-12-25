class_name Seats
## Dvě sedadla. Sedadlo patří tokenu telefonu i po odpojení.

var _tokens: Array[String] = ["", ""]
var _peers: Array[int] = [0, 0]


func claim(token: String, peer: int) -> int:
	var seat := _tokens.find(token)
	if seat < 0:
		seat = _tokens.find("")
	if seat < 0 or token == "":
		return -1
	_tokens[seat] = token
	_peers[seat] = peer
	return seat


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
	return token != "" and _tokens[player] == token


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


## Uvolní sedadla odpojených telefonů, aby si je mohl vzít jiný telefon.
func forget_disconnected() -> void:
	for i in 2:
		if _peers[i] == 0:
			_tokens[i] = ""
