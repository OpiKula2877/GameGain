extends SceneScreen
## Nedělní kuchyň. Vlevo a vpravo krájí hráči, uprostřed rostou dvě věže z řízků a ta vyšší vede.

const Logic := preload("res://minihry/rizky/logic.gd")
const EYE := Vector3(0, 3.7, 10.3)
const AIM := Vector3(0, 2.75, 0)
const SIZE := 1.85
const COOK := Vector3(3.55, 0, -0.95)
const TOWER := Vector3(0.82, RizkyKitchen.COUNTER, 0.95)
const FOOD := Vector3(3.55, 0, 0.35)
## Vítěz vyskočí na pult.
const STAGE := Vector3(2.75, RizkyKitchen.COUNTER, 0.85)
const KNIFE := Vector3(0.4, 0.62, 0.24)
const BRAVO: Array[String] = ["TROJBOJ!", "SEKANÁ!", "NAJEDNOU!"]

var _view := {}
var _foods: Array[RizkyFood] = []
var _towers: Array[RizkyTower] = []
var _knives: Array[Node3D] = []
var _swing: Array[float] = [0.0, 0.0]
var _stage: Array[float] = [0.0, 0.0]
var _winner := -2
## Řezy, které už scéna ukázala.
var _shown := {}


func _build() -> void:
	look(EYE, AIM)
	world.add_child(RizkyKitchen.new())
	for p in 2:
		var side := -1.0 if p == 0 else 1.0
		actor(p, COOK * Vector3(side, 1, 1), -side * 0.12, SIZE)
		_towers.append(RizkyTower.new(p))
		_towers[p].position = TOWER * Vector3(side, 1, 1)
		world.add_child(_towers[p])
		_foods.append(RizkyFood.new())
		_foods[p].position = FOOD * Vector3(side, 1, 1)
		world.add_child(_foods[p])
		Look.paint(Look.add(world, "rizky_prkenko", Vector3(side * 3.4, RizkyKitchen.COUNTER, 1.05), 0.0 if p else PI, 1.2), Ui.PLAYER[p])
		var knife := Node3D.new()
		knife.position = KNIFE
		Look.add(knife, "rizky_nuz", Vector3.ZERO, 0.0, 0.62)
		pawns[p].add_child(knife)
		pawns[p].hold(knife)
		_knives.append(knife)
	crowd([Vector3(-6.3, 0, -1.6), Vector3(6.3, 0, -1.6), Vector3(-2.0, 0, -1.8), Vector3(2.0, 0, -1.8)] as Array[Vector3], 0.0, 1.55)
	fans[0].rotation.y = 0.5
	fans[1].rotation.y = -0.5
	hud.sign(_names, "Řízky ve vzduchu")


func _update(view: Dictionary) -> void:
	var first := _view.is_empty()
	countdown(view.ready_in, "KRÁJEJ!")
	clock(-1.0 if view.over or view.ready_in > 0.0 else view.left, Logic.SECONDS)
	note("Jídlo krájej tahem na telefonu. Budík nech zvonit." if view.ready_in > 0.0 else "")
	for p in 2:
		score(p, view.scores[p])
		_foods[p].show_pieces([] if view.over else view.flying[p])
	var combo := [false, false]
	for c: Dictionary in view.cuts:
		if not _shown.has([c.owner, c.id]):
			_shown[[c.owner, c.id]] = true
			if not first:
				_cut(c)
				combo[c.owner] = combo[c.owner] or c.combo
	for p in 2:
		if combo[p]:
			pop(_foods[p].position + Vector3(0, 3.5, 0.7), BRAVO[_random.randi() % BRAVO.size()], Ui.PLAYER[p], 0.7)
			shake(0.35)
			cheer(0.8)
	for p in 2:
		_towers[p].set_count(view.scores[p], view.scores.max(), first)
		var stunned: bool = view.stun[p] > 0.0
		if news("stun%d" % p, stunned) and not view.over:
			pawns[p].slump(stunned)
		if stunned and not view.over:
			pawns[p].reach("stranou", 0.08)
	_view = view
	if view.over:
		_finish(view, first)


func _cut(c: Dictionary) -> void:
	var p: int = c.owner
	var food := _foods[p]
	food.slice(c, _towers[p].top() - food.position)
	_swing[p] = 1.0
	var at := food.position + RizkyFood.spot(c.at) + Vector3(0, 0.3, 0.6)
	if c.kind == "budik":
		pop(at, "CRRRR! −3", Ui.ROSE, 0.75)
		shake(0.7)
		pawns[p].squash()
		return
	pawns[p].squash(0.18)
	if c.kind == "buchta":
		pop(at, "+3", Ui.GOLD, 0.7)


func _finish(view: Dictionary, first: bool) -> void:
	if _winner == -2:
		_winner = -1 if view.scores[0] == view.scores[1] else int(view.scores[1] > view.scores[0])
		travel(Vector3(0, 4.3, 10.6), Vector3(0, 3.75, 0), 0.01 if first else 0.9)
		if first and _winner >= 0:
			_stage[_winner] = 1.0
		for k in _knives:
			k.visible = false
	present({winner = _winner})


func _process(delta: float) -> void:
	super(delta)
	if _view.is_empty():
		return
	for p in 2:
		var side := -1.0 if p == 0 else 1.0
		_swing[p] = maxf(0.0, _swing[p] - delta * 5.0)
		var chop := sin(_swing[p] * PI)
		_knives[p].rotation = Vector3(-0.7 + 1.5 * chop, 0.5 * chop, 0)
		if not _view.over and _view.stun[p] <= 0.0:
			pawns[p].reach("vpred", 0.15)
		if p == _winner:
			_stage[p] = minf(1.0, _stage[p] + delta / 0.6)
		var t := _stage[p]
		pawns[p].position = (COOK * Vector3(side, 1, 1)).lerp(STAGE * Vector3(side, 1, 1), t) + Vector3(0, sin(t * PI) * 1.2, 0)
		if _view.stun[p] > 0.0 and not _view.over:
			pawns[p].position.x += sin(_age * 55.0) * 0.05
