class_name Net
extends Node
## Spojení PC (host) a telefonů. Na obou stranách musí být na stejné cestě, tedy Main/Net.

signal player_joined(player: int)
signal player_left(player: int)
signal action_received(player: int, action: Dictionary)
signal view_received(view: Dictionary)
signal refused(reason: String)
signal connected
signal disconnected

const GAME_PORT := 47810
const PROTO := 2
const RETRY_SECONDS := 1.0

## Port, na kterém se hraje. Zkoušky přes testy/play.gd si ho mění, aby jich běželo víc naráz.
static var game_port := GAME_PORT

var seats := Seats.new()

var _hosting := false
var _joining := false
var _address := ""
var _token := ""
var _port := game_port
var _proto := PROTO
var _retry_in := -1.0
## Herna ohlásila, že bude chvíli mlčet.
var _patient := false
## Pořadí poslední dlouhé práce, konec té předchozí už nic neruší.
var _freeze := 0


func _ready() -> void:
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected)
	multiplayer.connection_failed.connect(_on_lost)
	multiplayer.server_disconnected.connect(_on_lost)


func _process(delta: float) -> void:
	if _retry_in > 0.0:
		_retry_in -= delta
		if _retry_in <= 0.0:
			_connect_now()


func host(port := game_port) -> Error:
	close()
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_server(port, 8)
	if err != OK:
		return err
	_hosting = true
	(multiplayer as SceneMultiplayer).server_relay = false
	multiplayer.multiplayer_peer = peer
	return OK


func join(address: String, token: String, port := game_port, proto := PROTO) -> Error:
	close()
	_address = address
	_token = token
	_port = port
	_proto = proto
	_joining = true
	return _connect_now()


func close() -> void:
	_joining = false
	_hosting = false
	_retry_in = -1.0
	_drop_peer()


func send_view(player: int, view: Dictionary) -> void:
	var peer := seats.peer_of(player)
	if _hosting and peer != 0:
		s2c.rpc_id(peer, {t = "pohled", view = view})


func send_action(action: Dictionary) -> void:
	if is_online():
		c2s.rpc_id(1, {t = "akce", action = action})


func is_joining() -> bool:
	return _joining


func is_online() -> bool:
	return _joining and multiplayer.multiplayer_peer != null \
			and multiplayer.multiplayer_peer.get_connection_status() \
			== MultiplayerPeer.CONNECTION_CONNECTED


@rpc("any_peer", "call_remote", "reliable")
func c2s(msg: Dictionary) -> void:
	if not _hosting:
		return
	var sender := multiplayer.get_remote_sender_id()
	match msg.get("t"):
		"ahoj":
			_greet(sender, msg)
		"akce":
			var player := seats.player_of(sender)
			if player >= 0 and msg.get("action") is Dictionary:
				action_received.emit(player, msg.action)


@rpc("authority", "call_remote", "reliable")
func s2c(msg: Dictionary) -> void:
	match msg.get("t"):
		"strpeni":
			_patient = true
			_set_patience(1, 20000, 30000)
		"pohled":
			if _patient:
				_patient = false
				_set_patience(1, 6000, 9000)
			view_received.emit(msg.view)
		"odmitnuto":
			close.call_deferred()
			refused.emit(msg.reason)


func _greet(sender: int, msg: Dictionary) -> void:
	if msg.get("proto") != PROTO:
		_refuse(sender, "verze")
		return
	var token := str(msg.get("token", ""))
	var old := 0
	for p in 2:
		if seats.owns(p, token):
			old = seats.peer_of(p)
	var player := seats.claim(token, sender)
	if player < 0:
		_refuse(sender, "plno")
		return
	if old != 0 and old != sender:
		multiplayer.multiplayer_peer.disconnect_peer(old)
	player_joined.emit(player)


func _refuse(peer: int, reason: String) -> void:
	s2c.rpc_id(peer, {t = "odmitnuto", reason = reason})
	# Zpráva musí stihnout odejít, teprve potom spojení zavřít.
	await get_tree().create_timer(1.0).timeout
	if _hosting and multiplayer.get_peers().has(peer):
		multiplayer.multiplayer_peer.disconnect_peer(peer)


func _connect_now() -> Error:
	_retry_in = -1.0
	_drop_peer()
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_client(_address, _port)
	if err != OK:
		_retry_in = RETRY_SECONDS
		return err
	multiplayer.multiplayer_peer = peer
	return OK


func _drop_peer() -> void:
	var peer := multiplayer.multiplayer_peer
	if peer is ENetMultiplayerPeer:
		peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()


func _on_peer_connected(id: int) -> void:
	# Ztracený telefon pozná Herna do 5 sekund. Telefon na Hernu čeká déle, občas staví scénu.
	_patient = false
	if _hosting:
		_set_patience(id, 2000, 4500)
	elif id == 1:
		_set_patience(id, 6000, 9000)


func _set_patience(id: int, shortest: int, longest: int) -> void:
	var peer := multiplayer.multiplayer_peer as ENetMultiplayerPeer
	if peer and multiplayer.get_peers().has(id):
		peer.get_peer(id).set_timeout(32, shortest, longest)


## Herna se chystá na dlouhou práci bez obsluhy sítě. Telefony kvůli tomu neodpojí a předem jim to řekne.
func expect_freeze() -> void:
	var peer := multiplayer.multiplayer_peer as ENetMultiplayerPeer
	if not _hosting or peer == null:
		return
	_freeze += 1
	for id in multiplayer.get_peers():
		_set_patience(id, 20000, 30000)
		s2c.rpc_id(id, {t = "strpeni"})
	# Zpráva musí odejít ještě před zamrznutím.
	peer.host.flush()


## Dlouhá práce skončila, za chvíli zase platí běžná trpělivost.
func freeze_over() -> void:
	var mine := _freeze
	# Dlouhý snímek by časovač přeskočil, proto se odpočítává až po něm.
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().create_timer(3.0, true, false, true).timeout
	if mine != _freeze:
		return
	for id in multiplayer.get_peers():
		_set_patience(id, 2000, 4500)


func _on_peer_disconnected(id: int) -> void:
	if _hosting:
		var player := seats.release(id)
		if player >= 0:
			player_left.emit(player)


func _on_connected() -> void:
	c2s.rpc_id(1, {t = "ahoj", token = _token, proto = _proto})
	connected.emit()


func _on_lost() -> void:
	# Opožděný signál od předchozího spojení nesmí shodit to nové.
	var alive := multiplayer.multiplayer_peer is ENetMultiplayerPeer \
			and multiplayer.multiplayer_peer.get_connection_status() \
			!= MultiplayerPeer.CONNECTION_DISCONNECTED
	if _joining and not alive:
		_retry_in = RETRY_SECONDS
		disconnected.emit()
