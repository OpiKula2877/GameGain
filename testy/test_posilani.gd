extends TestCase
## Kolikrát za sekundu Herna posílá telefonům pohled.


## Spojení, které nic neposílá, jen počítá.
class FakeNet extends Net:
	var sent := 0

	func host(_port := 0) -> Error:
		return ERR_UNAVAILABLE

	func send_view(player: int, _view: Dictionary) -> void:
		if player == 0:
			sent += 1


class FakeScreen extends Control:
	func show_view(_view: Dictionary) -> void:
		pass


var net: FakeNet
var herna: Herna


func _start() -> void:
	net = FakeNet.new()
	tree.root.add_child(net)
	herna = Herna.new()
	herna.net = net
	tree.root.add_child(herna)
	herna.set_process(false)
	var state := GameState.create({}, 1)
	state.round = 1
	herna.flow = GameFlow.new(state, func(_id: String) -> Minigame: return FakeMinigame.new(), ["falesna"] as Array[String])
	herna.flow._open_minigame("falesna")
	for p in 2:
		herna.flow.act(p, {a = "pripraven", step = herna.flow.step})
	herna._show(FakeScreen.new())
	net.sent = 0


func _end() -> void:
	herna.queue_free()
	net.queue_free()
	await tree.process_frame


func _second(live: bool, per_second: int) -> int:
	net.sent = 0
	var given := 0
	for frame in 60:
		while given < (frame + 1) * per_second / 60:
			given += 1
			var data := {x = 0.5}
			if live:
				data.live = true
			herna._on_action(given % 2, {a = "vstup", data = data, step = herna.flow.step})
		herna._process(1.0 / 60.0)
	return net.sent


func test_live_inputs_wait_for_the_regular_view() -> void:
	_start()
	var sent := _second(true, 40)
	ok(sent <= 16, "odesláno %d" % sent)
	ok(sent >= 13, "pravidelné pohledy jdou dál: %d" % sent)
	eq((herna.flow.minigame as FakeMinigame).inputs.size(), 40, "do hry dorazí všechny vstupy")
	await _end()


func test_ordinary_input_answers_at_once() -> void:
	_start()
	herna._process(0.001)
	net.sent = 0
	herna._on_action(0, {a = "vstup", data = {side = "L"}, step = herna.flow.step})
	eq(net.sent, 1)
	herna._on_action(0, {a = "vstup", data = {side = "L", live = 1}, step = herna.flow.step})
	eq(net.sent, 2, "živý je jen vstup s live = true")
	await _end()
