extends SceneScreen
## Pokladna v samoobsluze. Zboží projede po pásu, pak se ťuká zpaměti a na účtenkách
## přibývají fajfky. Vítěz odjíždí ve vozíku.

const Logic := preload("res://minihry/kosik/logic.gd")
const EYE := Vector3(0, 4.3, 10.3)
const AIM := Vector3(0, 2.1, 0)
const STAND := Vector3(2.15, 0.62, -1.55)
const SIZE := 1.8
## Střecha tunelu, odkud se dívají diváci.
const HOOD := 2.4
const RECEIPT := Vector3(5.45, 4.0, -0.3)
const CART := Vector3(0, 0, 2.9)
const CART_SIZE := 1.25
## Dno vozíku, na kterém vítěz stojí.
const CART_FLOOR := 0.44

var _belt: KosikBelt
var _receipts: Array[KosikReceipt] = []
var _shop: KosikShop
var _cart: Node3D
var _view := {}
var _ride := 0.0
var _winner := -1
var _over := false


func _build() -> void:
	look(EYE, AIM)
	_shop = KosikShop.new()
	world.add_child(_shop)
	_belt = KosikBelt.new()
	world.add_child(_belt)
	for p in 2:
		var side := _side(p)
		var step := MeshInstance3D.new()
		step.mesh = Shapes.box(Vector3(1.7, STAND.y, 1.3))
		step.material_override = Look.world_surface("drevo", 0.8, Color(0.86, 0.62, 0.36))
		step.position = Vector3(side * STAND.x, STAND.y / 2.0, STAND.z)
		world.add_child(step)
		actor(p, STAND * Vector3(side, 1, 1), 0.0, SIZE)
		var receipt := KosikReceipt.new(p)
		receipt.position = RECEIPT * Vector3(side, 1, 1)
		receipt.rotation.y = -side * 0.2
		world.add_child(receipt)
		_receipts.append(receipt)
	_cart = Look.add(world, "voziky_vozik", CART, 0.0, CART_SIZE)
	_cart.visible = false
	crowd([Vector3(-3.85, HOOD, 0), Vector3(3.85, HOOD, 0)] as Array[Vector3], 0.0, 1.25)
	hud.sign(_names, "Nákupní košík")


static func _side(p: int) -> float:
	return -1.0 if p == 0 else 1.0


func _update(view: Dictionary) -> void:
	var first := _view.is_empty()
	_view = view
	title("Kolo %d ze %d, věcí: %d" % [view.round + 1, Logic.LENGTHS.size(), view.length], Ui.CREAM)
	clock(view.left if view.phase == "vstup" else -1.0, Logic.limit(view.length))
	_belt.show_state(view)
	_shop.show_item(view.shown)
	var printed: bool = view.phase in ["vysledek", "konec"]
	for p in 2:
		_receipts[p].show_state(view.length, view.right[p], view.state[p] == "chyba", view.row if printed else [])
		_tell_player(view, p)
	if view.phase == "konec":
		_finish(view, first)
	else:
		_tell(view)


func _tell(view: Dictionary) -> void:
	match view.phase:
		"ukazka":
			note("Koukat na pás a pamatovat si pořadí.")
			verdict("")
		"vstup":
			note("Naťukat zpaměti ve stejném pořadí. Nenapovídat.")
			var fresh: bool = view.left > Logic.limit(view.length) - 0.7
			verdict("ŤUKEJ!" if fresh else "", Ui.LEAF)
		"vysledek":
			verdict("")
			note("Oba správně, řada se prodlouží." if not view.state.has("chyba") and view.round < Logic.LENGTHS.size() - 1 else "")


func _tell_player(view: Dictionary, p: int) -> void:
	corner(p, {pise = "vzpomíná", hotovo = "sedí", chyba = "vedle"}[view.state[p]] if view.phase != "ukazka" \
			else ("celkem %s s" % ("%.1f" % view.spent[p]).replace(".", ",") if view.round > 0 else ""))
	var above := pawns[p].position + Vector3(0, 2.35, 0.4)
	if news("right%d" % p, [view.round, view.right[p]]) and view.right[p] > 0 and view.state[p] == "pise":
		pawns[p].squash(0.2)
		pop(above + Vector3(0, -0.2, 0), "PÍP", Ui.PLAYER[p], 0.34)
	if not news("state%d" % p, [view.round, view.state[p]]):
		return
	match view.state[p]:
		"chyba":
			pop(above, "ŠPATNĚ!", Ui.ROSE, 0.6)
			pawns[p].slump()
			shake(0.4)
		"hotovo":
			pop(above, "SEDÍ!", Ui.LEAF, 0.6)
			pawns[p].hop()
			pawns[p].reach("nahoru")
		"pise":
			pawns[p].slump(false)


func _finish(view: Dictionary, first: bool) -> void:
	if not _over:
		_over = true
		_winner = view.winner
		_ride = 1.0 if first else 0.0
		_cart.visible = _winner >= 0
		if _winner >= 0:
			Look.paint(_cart, Ui.PLAYER[_winner], 0.15)
			pawns[_winner].ring.visible = false
	note("")
	present({winner = _winner})


func _process(delta: float) -> void:
	super(delta)
	if _view.is_empty():
		return
	for p in 2:
		var turn := 0.0
		if _view.phase == "ukazka":
			# Oči jedou za zbožím ke čtečce.
			turn = -_side(p) * 0.45 + sin(_age * 2.4) * 0.12
			pawns[p].reach("klid", 0.3)
		elif _view.phase == "vstup" and _view.state[p] == "pise":
			turn = sin(_age * 3.1 + p * 2.0) * 0.18
			pawns[p].reach("vpred", 0.2)
		pawns[p].rotation.y = Smooth.angle(pawns[p].rotation.y, turn, 6.0, delta)
	if not _over or _winner < 0:
		return
	_ride = minf(1.0, _ride + delta / 1.1)
	var t := 1.0 - pow(1.0 - _ride, 3.0)
	_cart.position = CART + Vector3(_side(_winner) * 8.0 * (1.0 - t), 0, 0)
	_cart.rotation.y = _side(_winner) * 0.9 * (1.0 - t)
	# Vítěz skočí přes pult rovnou do košíku.
	var jump := clampf(_ride * 1.3, 0.0, 1.0)
	pawns[_winner].position = (STAND * Vector3(_side(_winner), 1, 1)).lerp(_cart.position + Vector3(0, CART_FLOOR * CART_SIZE, 0.4), jump) \
			+ Vector3(0, sin(jump * PI) * 2.2, 0)
