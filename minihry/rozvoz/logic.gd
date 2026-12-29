extends Minigame
## Rozvoz: jeden drží řídítka a klakson, druhý plyn a brzdu. V půlce je špatná adresa a role se
## vymění. Dojet se musí do minuty a aspoň s jedním dílkem pizzy.
##
## Vstup řidiče: {x} páka, {horn = true}. Vstup spolujezdce: {gas, brake = true | false}.
## Telefon dostane jen role, čas, počet dílků a počítadla. PC navíc trasu, skútr a překážky.

const SECONDS := 60.0
const READY := 3.0
const SWAP_SECONDS := 3.8
const SHOW_SECONDS := 4.0
const SLICES := 8
const STEP := 1.0 / 60.0
const HORN_REST := 1.4
const HORN_REACH := 17.0
## Po ztrátě dílku chvíli další neuletí, ať jeden karambol nestojí půl pizzy.
const MERCY := 1.0

## "pripravit", "jizda", "stridani", "konec"
var phase := "pripravit"
var route: RozvozRoute
var street: RozvozStreet
var scooter := RozvozScooter.new()
var slices := SLICES
var driver := 0

var _wait := READY
var _left := SECONDS
var _rest := 0.0
var _wheel := 0.0
var _gas := false
var _brake := false
var _mercy := 0.0
var _horn_rest := 0.0
var _swapped := false
## Jak to dopadlo: "dovezeno", "pozde" nebo "prazdno".
var _why := ""
var _horns := 0
var _crashes := 0
var _scrapes := 0
## Poslední ztráta: co ji způsobilo a kolikátá je.
var _cause := ""


func info() -> Dictionary:
	return {id = "rozvoz", title = "Rozvoz", kind = "coop", controls = ["joystick", "podrzeni"], landscape = true,
			rules = "Jeden řídí a troubí, druhý má plyn a brzdu. V půlce se mění. Dojeďte do minuty a dovezte aspoň dílek."}


func setup(ctx: Dictionary) -> void:
	super(ctx)
	var last: Variant = memory.get("last_driver")
	driver = 1 - last if last is int and last in [0, 1] else rng.randi() % 2
	memory.last_driver = driver
	route = RozvozRoute.make(rng)
	street = RozvozStreet.make(route, rng)


func handle_input(player: int, data: Dictionary) -> void:
	if phase == "konec":
		return
	# Držet se smí už při odpočtu a střídání, jen se ještě nejede.
	if player == driver:
		_wheel = clampf(number(data, "x", _wheel), -1.0, 1.0)
		var horn: Variant = data.get("horn")
		if horn is bool and horn and _horn_rest <= 0.0 and phase == "jizda":
			_horn_rest = HORN_REST
			_horns += 1
			street.honk(scooter.along, HORN_REACH)
		return
	var gas: Variant = data.get("gas")
	if gas is bool:
		_gas = gas
	var brake: Variant = data.get("brake")
	if brake is bool:
		_brake = brake


func tick(delta: float) -> void:
	_rest += delta
	while _rest >= STEP:
		_rest -= STEP
		_advance()


func _advance() -> void:
	match phase:
		"pripravit":
			_wait -= STEP
			if _wait <= 0.0:
				phase = "jizda"
		"jizda":
			_ride()
		"stridani":
			_wait -= STEP
			scooter.park(STEP)
			if _wait <= 0.0:
				phase = "jizda"
		"konec":
			_wait -= STEP
			scooter.park(STEP)


func _ride() -> void:
	_left = maxf(0.0, _left - STEP)
	_mercy -= STEP
	_horn_rest = maxf(0.0, _horn_rest - STEP)
	street.tick(STEP)
	for event in scooter.tick(STEP, _wheel, _gas, _brake, route, street):
		if event == "skrabnuti":
			_scrapes += 1
			continue
		if event != "klouzla":
			_crashes += 1
		if _mercy <= 0.0:
			_cause = event
			lose_slice()
	if slices <= 0:
		_finish("prazdno")
	elif scooter.along >= route.length:
		_finish("dovezeno")
	elif _left <= 0.0:
		_finish("pozde")
	elif not _swapped and scooter.along >= route.half:
		_swap()


func lose_slice() -> void:
	slices = maxi(0, slices - 1)
	_mercy = MERCY


func _swap() -> void:
	_swapped = true
	phase = "stridani"
	_wait = SWAP_SECONDS
	driver = 1 - driver
	_release()


## Držené ovládání patří staré roli.
func _release() -> void:
	_wheel = 0.0
	_gas = false
	_brake = false
	_horn_rest = 0.0


func _finish(why: String) -> void:
	_why = why
	phase = "konec"
	_wait = SHOW_SECONDS
	_release()


func view_for(who: int) -> Dictionary:
	var v := {phase = phase, ready_in = maxf(0.0, _wait) if phase == "pripravit" else 0.0, left = _left, total = SECONDS,
			slices = slices, lost = SLICES - slices, progress = clampf(scooter.along / route.length, 0.0, 1.0), why = _why,
			crashes = _crashes, second = _swapped}
	if who != PC:
		v.driving = who == driver
		v.horn = 1.0 - _horn_rest / HORN_REST
		return v
	var turned := route.angle(scooter.along)
	v.merge({driver = driver, along = scooter.along, side = scooter.side, pos = route.at(scooter.along, scooter.side),
			angle = turned + scooter.lean, speed = scooter.speed, steer = scooter.steer, gas = _gas, brake = _brake,
			slip = scooter.slip, slide_way = scooter.slide_way, horns = _horns, scrapes = _scrapes, cause = _cause,
			stop = scooter.parking(), route = route, cars = street.cars, holes = street.holes,
			walkers = street.walkers.duplicate(true)})
	return v


func result() -> Dictionary:
	return {success = _why == "dovezeno"} if phase == "konec" and _wait <= 0.0 else {}
