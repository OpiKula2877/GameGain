extends TestCase

# Každý proces má svoje porty, takže se zkoušky puštěné zároveň neperou.
var PORT := 49200 + OS.get_process_id() % 4000 * 2
var SEARCH_PORT := PORT + 1

var log: Array = []


func _node(name: String) -> Net:
	var branch := Node.new()
	branch.name = name
	tree.root.add_child(branch)
	tree.set_multiplayer(MultiplayerAPI.create_default_interface(), branch.get_path())
	var net := Net.new()
	net.name = "Net"
	branch.add_child(net)
	net.player_joined.connect(func(p): log.append(["joined", p]))
	net.player_left.connect(func(p): log.append(["left", p]))
	net.action_received.connect(func(p, a): log.append(["action", p, a]))
	net.view_received.connect(func(v): log.append([name, v]))
	net.refused.connect(func(r): log.append([name, "refused", r]))
	return net


func _wait(entry: Array, seconds := 4.0) -> void:
	var end := Time.get_ticks_msec() + int(seconds * 1000)
	while Time.get_ticks_msec() < end:
		if log.has(entry):
			return
		await tree.process_frame
	ok(false, "nepřišlo %s, log: %s" % [entry, log])


func _clean(nets: Array) -> void:
	for n: Net in nets:
		n.close()
		var branch := n.get_parent()
		tree.set_multiplayer(null, branch.get_path())
		branch.queue_free()
	await tree.process_frame


func test_roundtrip() -> void:
	var h := _node("H")
	var a := _node("A")
	var b := _node("B")
	eq(h.host(PORT), OK)
	a.join("127.0.0.1", "a", PORT)
	await _wait(["joined", 0])
	b.join("127.0.0.1", "b", PORT)
	await _wait(["joined", 1])
	a.send_action({a = "x"})
	await _wait(["action", 0, {a = "x"}])
	h.send_view(1, {screen = "y"})
	await _wait(["B", {screen = "y"}])
	ok(not log.has(["A", {screen = "y"}]), "cizí pohled")
	await _clean([a, b, h])


func test_third_refused() -> void:
	var h := _node("H")
	var a := _node("A")
	var b := _node("B")
	var c := _node("C")
	h.host(PORT)
	a.join("127.0.0.1", "a", PORT)
	await _wait(["joined", 0])
	b.join("127.0.0.1", "b", PORT)
	await _wait(["joined", 1])
	c.join("127.0.0.1", "c", PORT)
	await _wait(["C", "refused", "plno"])
	b.send_action({a = "z"})
	await _wait(["action", 1, {a = "z"}])
	await _clean([a, b, c, h])


func test_wrong_proto_refused() -> void:
	var h := _node("H")
	var a := _node("A")
	h.host(PORT)
	a.join("127.0.0.1", "a", PORT, 0)
	await _wait(["A", "refused", "verze"])
	await _clean([a, h])


func test_rejoin_same_seat() -> void:
	var h := _node("H")
	var a := _node("A")
	h.host(PORT)
	a.join("127.0.0.1", "a", PORT)
	await _wait(["joined", 0])
	a.close()
	await _wait(["left", 0], 6.0)
	log.clear()
	a.join("127.0.0.1", "a", PORT)
	await _wait(["joined", 0])
	await _clean([a, h])


func test_phone_retries_until_host_appears() -> void:
	var a := _node("A")
	a.join("127.0.0.1", "a", PORT)
	await tree.create_timer(0.3).timeout
	var h := _node("H")
	h.host(PORT)
	await _wait(["joined", 0], 8.0)
	await _clean([a, h])


## Na zatíženém PC trvá stavba mapy i přes deset vteřin a Herna mezitím síť neobsluhuje.
func test_phone_survives_a_busy_host() -> void:
	var h := _node("H")
	var a := _node("A")
	a.disconnected.connect(func(): log.append("ztraceno"))
	h.host(PORT)
	a.join("127.0.0.1", "a", PORT)
	await _wait(["joined", 0])
	await tree.create_timer(0.5).timeout
	h.expect_freeze()
	tree.multiplayer_poll = false
	var end := Time.get_ticks_msec() + 13500
	while Time.get_ticks_msec() < end:
		a.multiplayer.poll()
		await tree.process_frame
	tree.multiplayer_poll = true
	h.freeze_over()
	await tree.create_timer(1.0).timeout
	ok(not log.has("ztraceno"), "telefon na Hernu počkal")
	ok(not log.has(["left", 0]), "Herna telefon nevyhodila")
	h.send_view(0, {po = "stavbě"})
	await _wait(["A", {po = "stavbě"}])
	await _clean([a, h])


func test_discovery_loopback() -> void:
	var host := Discovery.new()
	var phone := Discovery.new()
	tree.root.add_child(host)
	tree.root.add_child(phone)
	host.start_host(PORT, SEARCH_PORT)
	phone.found.connect(func(address, _name): log.append(["found", address != ""]))
	phone.start_search(SEARCH_PORT)
	await _wait(["found", true], 3.0)
	host.stop()
	phone.stop()
	host.queue_free()
	phone.queue_free()


func test_repeated_join_settles() -> void:
	var h := _node("H")
	var a := _node("A")
	h.host(PORT)
	a.disconnected.connect(func(): log.append(["lost"]))
	for i in 6:
		a.join("127.0.0.1", "a", PORT)
		await tree.create_timer(0.1 + i * 0.12).timeout
	await _wait(["joined", 0])
	log.clear()
	await tree.create_timer(2.5).timeout
	eq(log, [], "po ustálení klid")
	ok(a.is_online())
	await _clean([a, h])
