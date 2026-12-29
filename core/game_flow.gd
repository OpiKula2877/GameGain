class_name GameFlow
## Průběh partie. Přijímá akce hráčů, mění stav a vrací události pro animace na PC.
## Prázdné pole událostí znamená, že se akce zahodila.

## Na těchhle mapách vyhrává celou partii ten, kdo je první na vrcholu. Palice se nesčítají.
const RACE_MAPS := ["valhala"]
const TOLL := 3
const PAYDAY := 3
const FINE := 3
## Prachy za aktivitu podle bodů.
const ACTIVITY_PAY: Array[int] = [0, 2, 4, 6]

var state: GameState
var phase := "figurky"
## Zvýší se při každé změně obrazovky. Akce ze staré obrazovky se podle něj pozná.
var step := 1
var paused := false
## Předepsané hody pro testy.
var debug_rolls: Array[int] = []
var minigame: Minigame
var stake := ""
var finale := {}

var _connected: Array[bool] = [true, true]
var _order: Array[int] = [0, 0]
var _left := 0
var _stand := -1
var _pending: Array[int] = []
var _after_huliva := ""
var _huliva := {}
var _factory: Callable
var _ids: Array[String] = []
var _activities: Array[String] = []
## Kdo hraje aktivitu sám, jinak -1.
var _solo := -1
var _confirmed: Array[bool] = [false, false]


func _init(s: GameState, minigame_factory := Callable(), minigame_ids: Array[String] = [],
		activity_ids: Array[String] = []) -> void:
	state = s
	_factory = minigame_factory
	_ids = minigame_ids
	_activities = activity_ids
	if s.round > 0:
		phase = "hod"


func act(player: int, action: Dictionary) -> Array[Dictionary]:
	var none: Array[Dictionary] = []
	var kind: Variant = action.get("a")
	if player < 0 or player > 1 or not kind is String:
		return none
	if kind == "pauza":
		if missing_player() >= 0 or phase == "statistiky":
			return none
		paused = not paused
		return [{e = "pauza", on = paused}]
	if is_halted() or not action.get("step") is int or action.step != step:
		return none
	match [phase, kind]:
		["figurky", "figurka"]:
			return _choose_pawn(player, action.get("id"))
		["poradi", "hod"]:
			return _roll_order(player)
		["hod", "hod"]:
			if player == state.current:
				return _roll_move()
		["stanek", "koupit"]:
			if player == state.current:
				return _answer_stand(action.get("ano") == true)
		["huliva", "huliva_hod"]:
			if player == _pending[0] and _huliva.is_empty():
				return _roll_huliva()
		["huliva", "huliva_konec"]:
			# Stopka i vykouřeno jsou pro hru totéž.
			if player == _pending[0] and not _huliva.is_empty():
				return _finish_huliva()
		["pravidla", "pripraven"]:
			return _confirm(player)
		["minihra", "vstup"]:
			if action.get("data") is Dictionary and _solo in [-1, player]:
				minigame.handle_input(player, action.data)
				var out: Array[Dictionary] = [{e = "vstup", player = player}]
				return out + _check_result()
		["finale", "dalsi"]:
			return _open_showdown() if finale.winner == -1 else _crown()
		["statistiky", "odveta"], ["statistiky", "konec"]:
			step += 1
			return [{e = kind}]
	return none


func tick(delta: float) -> Array[Dictionary]:
	if phase != "minihra" or is_halted():
		return []
	minigame.tick(delta)
	return _check_result()


func set_connected(player: int, connected: bool) -> void:
	_connected[player] = connected


func missing_player() -> int:
	return _connected.find(false)


func is_halted() -> bool:
	# Závěrečné statistiky zůstanou na očích, i když už někdo odešel.
	return phase != "statistiky" and (paused or missing_player() >= 0)


func view_for(who: int) -> Dictionary:
	if is_halted():
		var missing := missing_player()
		return {screen = "pauza", step = step, can_pause = false,
				waiting_for = "" if missing < 0 else player_name(missing)}
	var view := _phase_view(who)
	view.step = step
	view.player = who
	view.can_pause = phase != "statistiky"
	return view


func _phase_view(who: int) -> Dictionary:
	var me := state.players[maxi(who, 0)]
	match phase:
		"figurky":
			return {screen = "figurky", mine = me.pawn,
					taken = state.players[1 - maxi(who, 0)].pawn}
		"poradi":
			if _order[maxi(who, 0)] == 0:
				return {screen = "hod", title = "Kdo začne?", text = "Vyšší číslo jde první."}
			return _wait("Padlo ti %d" % _order[maxi(who, 0)], "Čekáme na soupeře.")
		"hod":
			if who == state.current:
				return {screen = "hod", title = "Jsi na tahu", text = _summary(me)}
			return _wait("Na tahu je %s" % player_name(state.current), _summary(me))
		"stanek":
			if who == state.current:
				return {screen = "stanek", price = Economy.stand_price(state, _stand),
						money = me.money, missing = Economy.missing(state, who, _stand)}
			return _wait("Koukej na PC", "%s smlouvá u stánku." % player_name(state.current))
		"huliva":
			if who == _pending[0]:
				return {screen = "huliva", rolled = not _huliva.is_empty(),
						value = _huliva.get("value", 0), take = _huliva.get("take", 0),
						text = _huliva.get("text", "")}
			return _wait("Huliva", "Hází %s. Tvař se soucitně." % player_name(_pending[0]))
		"pravidla", "minihra" when _solo == 1 - who:
			return _wait("Koukej na PC", "%s má aktivitu. Přej štěstí, nebo aspoň dělej, že jo." % player_name(_solo))
		"pravidla":
			var info := minigame.info()
			return {screen = "pravidla", title = info.title, rules = info.rules, kind = info.kind,
					stake = Stake.NAMES[stake], ready = _confirmed[maxi(who, 0)],
					controls = info.get("controls", []), landscape = info.get("landscape", false), tip = _tip(who, info.id)}
		"minihra":
			return {screen = "minihra", id = minigame.info().id, game = minigame.view_for(who),
					landscape = minigame.info().get("landscape", false)}
		"finale":
			return {screen = "finale", tie = finale.winner == -1, won = finale.winner == who,
					text = _summary(me)}
		"statistiky":
			return {screen = "statistiky", won = finale.winner == who, puffs = me.puffs,
					wins = me.wins, earned = me.earned, spent = me.spent}
	return _wait("Koukej na PC", "")


## Proti botovi: podle čeho se s ním sehrát.
func _tip(who: int, id: String) -> String:
	if state.tokens[1 - maxi(who, 0)] != Seats.BOT or _solo >= 0 or not MinigameBot.exists(id):
		return ""
	return MinigameBot.of(id, 0, 1.0, 0).tip()


func _wait(title: String, text: String) -> Dictionary:
	return {screen = "cekej", title = title, text = text}


func _summary(p: PlayerState) -> String:
	return "%d prachů, %s" % [p.money, clubs_text(p.clubs)]


static func clubs_text(n: int) -> String:
	if n == 1:
		return "1 Palice"
	return "%d Palice" % n if n >= 2 and n <= 4 else "%d Palic" % n


func player_name(player: int) -> String:
	var n := state.players[player].name
	return n if n != "" else "Hráč %d" % (player + 1)


func huliva_player() -> int:
	return _pending[0]


func huliva_rolled() -> bool:
	return not _huliva.is_empty()


## Nadpis u stánku. Kdo na Palici nemá, uvidí, kolik mu chybí.
func stand_text() -> String:
	var missing := Economy.missing(state, state.current, _stand)
	var who := player_name(state.current)
	return "%s u stánku" % who if missing == 0 else "%s u stánku: do Palice chybí %d" % [who, missing]


## Kolik má hráč na řadě potáhnout, nebo jaký má suchý trest.
func huliva_text() -> String:
	if _huliva.has("text"):
		return _huliva.text
	var n: int = _huliva.take
	return "%s: %s" % [player_name(_pending[0]), "1 potah" if n == 1 else "%d potahy" % n]


func waiting_names() -> Array:
	return [0, 1].filter(func(p): return not _confirmed[p]).map(player_name)


func _enter(next: String) -> void:
	phase = next
	step += 1


func _d6() -> int:
	return debug_rolls.pop_front() if not debug_rolls.is_empty() else state.rng.randi_range(1, 6)


func _choose_pawn(player: int, id: Variant) -> Array[Dictionary]:
	if not id is String or state.players[1 - player].pawn == id:
		return []
	var pawn := Data.pawn(id)
	if pawn.is_empty():
		return []
	state.players[player].pawn = id
	state.players[player].name = pawn.name
	if state.players[1 - player].pawn != "":
		_enter("poradi")
	return [{e = "figurka", player = player, id = id}]


func _roll_order(player: int) -> Array[Dictionary]:
	if _order[player] != 0:
		return []
	_order[player] = _d6()
	var out: Array[Dictionary] = [{e = "poradi", player = player, value = _order[player]}]
	if _order.has(0):
		return out
	if _order[0] == _order[1]:
		_order = [0, 0]
		step += 1
		out.append({e = "poradi_remiza"})
		return out
	state.starter = 0 if _order[0] > _order[1] else 1
	out.append({e = "zacina", player = state.starter})
	return out + _next_round()


func _next_round() -> Array[Dictionary]:
	state.round += 1
	state.current = state.starter
	_enter("hod")
	return [{e = "kolo", round = state.round}]


func _roll_move() -> Array[Dictionary]:
	_left = _d6()
	var out: Array[Dictionary] = [{e = "hod", player = state.current, value = _left}]
	return out + _move()


func _move() -> Array[Dictionary]:
	var me := state.current
	var p := state.players[me]
	var from := p.pos
	var to := mini(from + _left, state.board.top())
	for stand in state.board.stands_between(from, to):
		# U stánku se zastaví každý, i když na Palici nemá.
		if state.stand_bought[stand].has(me):
			continue
		p.pos = state.board.stands[stand]
		_left -= p.pos - from
		_stand = stand
		_enter("stanek")
		return [{e = "posun", player = me, from = from, to = p.pos},
				{e = "stanek", player = me, stand = stand}]
	p.pos = to
	var out: Array[Dictionary] = []
	if from != to:
		out.append({e = "posun", player = me, from = from, to = to})
	return out + _land()


func _answer_stand(yes: bool) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if yes and Economy.buy(state, state.current, _stand):
		out.append({e = "nakup", player = state.current, stand = _stand})
	else:
		out.append({e = "bez_nakupu", player = state.current,
				missing = Economy.missing(state, state.current, _stand)})
	_stand = -1
	return out + _move()


func _land() -> Array[Dictionary]:
	var me := state.current
	var p := state.players[me]
	var other := state.players[1 - me]
	var out: Array[Dictionary] = []
	if p.pos == state.board.top():
		p.at_top = true
		if not other.at_top:
			p.clubs += 1
		out.append({e = "vrchol", player = me, first = not other.at_top})
		if state.settings.get("map") in RACE_MAPS:
			finale = Finale.race(state, me)
			return out + _crown()
		return out + _end_turn()
	if other.pos == p.pos:
		var toll := Economy.lose(other, TOLL)
		if toll > 0:
			Economy.gain(p, toll)
			out.append({e = "mytne", player = me, amount = toll})
	var field := state.board.fields[p.pos]
	if field == "aktivita":
		if not _activities.is_empty():
			return out + _land_on_activity()
		field = "vyplata"
	var amount := 0
	match field:
		"vyplata":
			amount = PAYDAY
			Economy.gain(p, PAYDAY)
		"pokuta":
			amount = -Economy.lose(p, FINE)
	out.append({e = "pole", player = me, field = field, amount = amount})
	if field == "huliva":
		_start_huliva([me], "tah")
		return out
	return out + _end_turn()


func _end_turn() -> Array[Dictionary]:
	if state.current == state.starter:
		state.current = 1 - state.current
		_enter("hod")
		return []
	return _end_round()


func _end_round() -> Array[Dictionary]:
	if state.players[0].at_top or state.players[1].at_top:
		finale = Finale.compute(state)
		_enter("finale")
		return [{e = "finale", data = finale}]
	if not _ids.is_empty() and state.round % int(state.settings.interval) == 0:
		stake = Stake.draw(state.rng, state.settings.interval)
		return _open_minigame(MinigameDeck.next(state, _ids))
	return _next_round()


## Kdo na políčko stoupl, zahraje si sám krátkou hru o prachy.
func _land_on_activity() -> Array[Dictionary]:
	stake = "aktivita"
	minigame = _factory.call(MinigameDeck.draw(state.used_activities, _activities, state.rng))
	_solo = state.current
	_confirmed = [true, true]
	_confirmed[_solo] = false
	_enter("pravidla")
	return [{e = "aktivita", player = _solo, info = minigame.info()}]


func _finish_activity(points: int) -> Array[Dictionary]:
	var me := _solo
	var amount := ACTIVITY_PAY[clampi(points, 0, 3)]
	Economy.gain(state.players[me], amount)
	var out: Array[Dictionary] = [{e = "aktivita_konec", player = me, info = minigame.info(),
			points = clampi(points, 0, 3), amount = amount}]
	minigame = null
	_solo = -1
	return out + _end_turn()


## Poslední šluk: jedno kolo Šerifa, dokud se nerozhodne.
func _open_showdown() -> Array[Dictionary]:
	stake = "rozstrel"
	return _open_minigame("serif")


func _crown() -> Array[Dictionary]:
	_start_huliva([1 - int(finale.winner)], "finale")
	return [{e = "vitez", player = finale.winner}]


func _open_minigame(id: String) -> Array[Dictionary]:
	minigame = _factory.call(id)
	_confirmed = [false, false]
	_enter("pravidla")
	return [{e = "rvacka", stake = stake, info = minigame.info()}]


func _confirm(player: int) -> Array[Dictionary]:
	if _confirmed[player]:
		return []
	_confirmed[player] = true
	if _confirmed.has(false):
		return [{e = "pripraven", player = player}]
	var id: String = minigame.info().id
	var data: Dictionary = {rounds = 1} if stake == "rozstrel" \
			else state.minigame_memory.get_or_add(id, {})
	minigame.setup({rng = state.rng, handicap = Handicap.factors(state), data = data, player = maxi(_solo, 0)})
	_enter("minihra")
	return [{e = "minihra", id = id}]


func _check_result() -> Array[Dictionary]:
	var result := minigame.result()
	if result.is_empty():
		return []
	if _solo >= 0:
		return _finish_activity(result.points)
	if stake == "rozstrel":
		finale.winner = result.winner
		return _open_showdown() if result.winner == -1 else _crown()
	var info := minigame.info()
	var before := [state.players[0].money, state.players[1].money]
	var rollers := Stake.settle(state, stake, info.kind, result)
	var out: Array[Dictionary] = [{e = "vysledek", info = info, stake = stake, result = result,
			gains = [state.players[0].money - before[0], state.players[1].money - before[1]],
			clubs = result.get("clubs", [0, 0])}]
	minigame = null
	if rollers.is_empty():
		return out + _next_round()
	_start_huliva(rollers, "rvacka")
	return out


func _start_huliva(players: Array[int], after: String) -> void:
	_pending = players
	_after_huliva = after
	_huliva = {}
	_enter("huliva")


func _roll_huliva() -> Array[Dictionary]:
	var me := _pending[0]
	var p := state.players[me]
	var cap: int = state.settings.cap
	if p.puffs >= cap:
		var list: Array = Data.read("suche_tresty")
		_huliva = {text = list[state.rng.randi() % list.size()]}
		step += 1
		return [{e = "suchy_trest", player = me, text = _huliva.text}]
	var value: int = debug_rolls.pop_front() if not debug_rolls.is_empty() \
			else HulivaDice.roll(state.rng)
	var take := mini(value, cap - p.puffs)
	p.puffs += value
	_huliva = {value = value, take = take}
	step += 1
	return [{e = "huliva", player = me, value = value, take = take}]


func _finish_huliva() -> Array[Dictionary]:
	var out: Array[Dictionary] = [{e = "huliva_konec", player = _pending[0]}]
	_pending.remove_at(0)
	if not _pending.is_empty():
		_start_huliva(_pending, _after_huliva)
		return out
	match _after_huliva:
		"tah":
			return out + _end_turn()
		"rvacka":
			return out + _next_round()
		"finale":
			_enter("statistiky")
	return out
