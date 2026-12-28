class_name Discovery
extends Node
## Hledání PC v místní síti přes UDP broadcast.

signal found(address: String, name: String)

const PORT := 47811
const QUERY := "HULIVA?1"

static var default_port := PORT

var _udp: PacketPeerUDP
var _searching := false
var _game_port := 0
var _search_port := default_port
var _next_query := 0.0


func start_host(game_port: int, search_port := default_port) -> Error:
	stop()
	_game_port = game_port
	_udp = PacketPeerUDP.new()
	var err := _udp.bind(search_port)
	if err != OK:
		_udp = null
	return err


func start_search(search_port := default_port) -> void:
	stop()
	_search_port = search_port
	_searching = true
	_next_query = 0.0
	_udp = PacketPeerUDP.new()
	_udp.bind(0)
	_udp.set_broadcast_enabled(true)


func stop() -> void:
	if _udp:
		_udp.close()
	_udp = null
	_searching = false


func _process(delta: float) -> void:
	if _udp == null:
		return
	if _searching:
		_next_query -= delta
		if _next_query <= 0.0:
			_next_query = 1.0
			_ask()
	while _udp != null and _udp.get_available_packet_count() > 0:
		var text := _udp.get_packet().get_string_from_utf8()
		var ip := _udp.get_packet_ip()
		if _searching:
			_read_answer(text, ip)
		elif text == QUERY:
			_udp.set_dest_address(ip, _udp.get_packet_port())
			_udp.put_packet(JSON.stringify({app = "huliva", proto = Net.PROTO,
					name = OS.get_environment("COMPUTERNAME"), port = _game_port}).to_utf8_buffer())


func _ask() -> void:
	var targets: Array[String] = ["255.255.255.255"]
	for a in Addresses.usable(IP.get_local_addresses()):
		targets.append(a.get_basename() + ".255")
	if not OS.has_feature("mobile"):
		targets.append("127.0.0.1")
	for t in targets:
		_udp.set_dest_address(t, _search_port)
		_udp.put_packet(QUERY.to_utf8_buffer())


func _read_answer(text: String, ip: String) -> void:
	var json := JSON.new()
	if json.parse(text) != OK or not json.data is Dictionary:
		return
	if json.data.get("app") == "huliva":
		found.emit(ip, str(json.data.get("name", "")))
