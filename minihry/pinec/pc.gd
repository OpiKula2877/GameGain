extends SceneScreen
## Betonový stůl na dvoře. Celý stůl je pořád vidět z boku, takže oba hráči mají stejný pohled.

const Logic := preload("res://minihry/pinec/logic.gd")
const EYE := Vector3(0, 6.0, 8.0)
const AIM := Vector3(0, 1.35, -1.0)
## Kam si hráči stoupnou na vyhlášení, před stůl.
const STAGE := Vector3(1.5, 0, 2.75)
const MISSED: Array[String] = ["VEDLE!", "DO KŘOVÍ!", "VZDUCH!", "POZDĚ!"]

var _view := {}
var _players: Array[PinecPlayer] = []
var _ball: PinecBall
## Kolik výtrysků patří ke dvoru samotnému, pro testy.
var _quiet_particles := 0
var _staged := false


func _build() -> void:
	look(EYE, AIM)
	world.add_child(PinecYard.new())
	Look.add(world, "pinec_stul")
	for p in 2:
		var figure := actor(p, Vector3.ZERO, 0.0, PinecPlayer.SIZE)
		world.remove_child(figure)
		_players.append(PinecPlayer.new(p, figure))
		_players[p].position.x = Logic.side(p) * Logic.LINE
		world.add_child(_players[p])
	_ball = PinecBall.new()
	world.add_child(_ball)
	crowd(PinecYard.FANS, 0.0, 1.35)
	hud.sign(_names, "Betonový pinec")


func _update(view: Dictionary) -> void:
	var first := _view.is_empty()
	countdown(view.ready_in, "PINKEJ!")
	clock(view.left if view.phase in ["podani", "vymena", "bod"] else -1.0, Logic.SECONDS)
	if view.rally < 6:
		news("long", 0)
	for p in 2:
		score(p, view.scores[p], view.need)
		if first:
			_players[p].position.z = view.paddles[p]
		if news("hits%d" % p, view.hits[p]):
			_hit(p, view)
	_say(view)
	if news("scores", view.scores) and view.last >= 0:
		_point(view)
	if news("phase", view.phase) and view.phase == "podani":
		_serve()
	if news("bounced", view.phase == "vymena" and view.ball.t > PinecBall.BOUNCE) and view.ball.t < 1.0:
		Look.burst(world, _ball.position, [Color("fff3d6"), Color("d9cbb4")] as Array[Color], 7, 1.4, 0.05, false, 0.35)
	_view = view
	_ball.show_ball(view.ball, view.phase in ["pripravit", "podani"], Ui.PLAYER[view.ball.owner])
	_ball.visible = view.phase != "pripravit" and not view.over
	if view.over:
		_finish(view, first)


func _say(view: Dictionary) -> void:
	if view.phase == "pripravit":
		note("Švih pálkou při úderu stočí míček.")
	elif view.deciding and not view.over:
		note("Nerozhodně. Rozhodne poslední míček.", Ui.GOLD)
	elif view.phase == "podani" and view.scores.max() == view.need - 1:
		note("Mečbol. Sousedi zadržují dech i cigára.", Ui.GOLD)
	else:
		note("")


func _hit(p: int, view: Dictionary) -> void:
	_players[p].hit(view.ball.bend)
	var fast: bool = view.ball.flight < 0.75
	Look.burst(world, PinecBall.spot(view.ball), [Color.WHITE, Ui.PLAYER[p].lightened(0.4)] as Array[Color], 20 if fast else 9, 2.6, 0.07, fast, 0.4)
	if fast:
		shake(0.25)
	if news("long", view.rally / 6) and view.rally >= 6:
		pop(Vector3(Logic.side(p) * 2.4, 2.3, -2.2), "%d ÚDERŮ!" % view.rally, Ui.GOLD, 0.5)
		cheer(1.2)


func _point(view: Dictionary) -> void:
	var winner: int = view.last
	var loser := 1 - winner
	pop(Vector3(Logic.side(loser) * 4.1, 2.7, view.ball.at.y * 0.5), MISSED[_random.randi() % MISSED.size()], Ui.CREAM, 0.55)
	pop(Vector3(0, 1.9, 0.3), "%d : %d" % [view.scores[0], view.scores[1]], Ui.PLAYER[winner], 1.0)
	pawns[winner].reach("nahoru", 0.15)
	pawns[winner].celebrate()
	pawns[loser].slump()
	cheer(1.0)
	shake(0.3)


func _serve() -> void:
	for p in pawns:
		p.slump(false)
		p.reach("vpred", 0.2)


## Hráči vyjdou před stůl, ať je vítěz vidět celý.
func _finish(view: Dictionary, first: bool) -> void:
	if not _staged:
		_staged = true
		travel(Vector3(0, 3.9, 9.4), Vector3(0, 1.85, 0.4), 0.01 if first else 0.9)
		for p in 2:
			_players[p].rest(true)
			if first:
				_players[p].position = Vector3(Logic.side(p) * STAGE.x, 0, STAGE.z)
	present({winner = -1 if view.scores[0] == view.scores[1] else int(view.scores[1] > view.scores[0])})


func _process(delta: float) -> void:
	super(delta)
	if _view.is_empty():
		return
	for p in 2:
		if _view.over:
			_walk_to_stage(p, delta)
			continue
		_players[p].move(_view.paddles[p], delta)
		if _view.phase in ["podani", "vymena"]:
			pawns[p].reach("vpred", 0.15)
	# Diváci sledují míček jako na tenise.
	for f in fans:
		var to := _ball.position - f.position
		f.rotation.y = Smooth.angle(f.rotation.y, clampf(atan2(to.x, to.z), -0.95, 0.95) if _ball.visible else 0.0, 9.0, delta)


func _walk_to_stage(p: int, delta: float) -> void:
	var player := _players[p]
	var goal := Vector3(Logic.side(p) * STAGE.x, 0, STAGE.z)
	var before := player.position
	player.position = Smooth.vec(before, goal, 4.0, delta)
	pawns[p].position = Smooth.vec(pawns[p].position, Vector3.ZERO, 4.0, delta)
	pawns[p].rotation.y = Smooth.angle(pawns[p].rotation.y, 0.0, 6.0, delta)
	pawns[p].stride(before.distance_to(player.position) / maxf(delta, 0.001) * 0.6, delta)
