class_name Herna
extends Node
## PC: drží hru, přijímá akce telefonů a kreslí společnou obrazovku.

var net: Net

var _discovery: Discovery
var _connect: ConnectScreen


func _ready() -> void:
	_connect = ConnectScreen.new()
	add_child(_connect)
	_connect.set_addresses(Addresses.usable(IP.get_local_addresses()))
	net.player_joined.connect(_on_joined)
	net.player_left.connect(_on_left)
	if net.host() != OK:
		_connect.set_error("Port %d je obsazený. Neběží už jedna Huliva?" % Net.GAME_PORT)
		return
	_discovery = Discovery.new()
	add_child(_discovery)
	_discovery.start_host(Net.GAME_PORT)


func _on_joined(player: int) -> void:
	print("připojen ", player)
	_refresh()


func _on_left(player: int) -> void:
	print("odpojen ", player)
	_refresh()


func _refresh() -> void:
	var taken := [net.seats.peer_of(0) != 0, net.seats.peer_of(1) != 0]
	_connect.set_seats(taken)
	for p in 2:
		net.send_view(p, {screen = "lobby", step = 0, player = p,
				text = "Oba sedíte." if net.seats.all_connected() else "Čekáme na druhého."})
