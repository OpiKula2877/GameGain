extends Minigame
## Cesta na záchod: jeden má na telefonu plán bytu, druhý jde potmě jen s malým kruhem světla.
## Třetí rána vzbudí mámu. Hračky na zemi plán neukazuje, ty musí vidět ten, kdo jde.
##
## Vstup chodce: {x, y} páka. Navigátor nic neposílá, mluví.
## Telefon chodce dostane jen čas a rány. Navigátor navíc plán, polohu a kocoura.
## PC vidí jen to, co leží v kruhu světla, celý byt až po konci.

const READY := 5.0
const SECONDS := 60.0
const SHOW_SECONDS := 4.5
const STEP := 1.0 / 60.0
const MOST_BUMPS := 3
const LIGHT := 2.3
const RADIUS := 0.32
const SPEED := 2.2
const ACCEL := 11.0
## Pomalejší dotek není slyšet. Plížit se tak celou cestu se do minuty nestihne.
const QUIET := 0.55
## Po ráně chvíli další nepočítá, máma si musí zase lehnout.
const GRACE := 1.5
## Jak blízko k míse stačí dojít.
const REACH := 0.86

## "pripravit", "hra", "konec"
var phase := "pripravit"
var flat: ZachodFlat
var cat: ZachodCat
var walker := 0
var pos := Vector2.ZERO
var bumps := 0

var _wait := READY
var _left := SECONDS
var _rest := 0.0
var _way := Vector2.ZERO
var _vel := Vector2.ZERO
var _heading := Vector2.DOWN
var _grace := 0.0
## Poslední rána: co to bylo, kde a kolikátá.
var _bump := {kind = "", at = Vector2.ZERO}
## Jak to dopadlo: "zachod", "mama", nebo "pozde".
var _why := ""


func info() -> Dictionary:
	return {id = "zachod", title = "Cesta na záchod", kind = "coop", controls = ["joystick"], landscape = true, talk = true,
			rules = "Jeden má plán bytu a radí, druhý jde potmě. Hračky na plánu nejsou. Třetí rána vzbudí mámu."}


func setup(ctx: Dictionary) -> void:
	super(ctx)
	var last: Variant = memory.get("last_walker")
	walker = 1 - last if last is int and last in [0, 1] else rng.randi() % 2
	memory.last_walker = walker
	flat = ZachodBuilder.make(rng)
	cat = ZachodCat.make(flat)
	pos = flat.start


func handle_input(player: int, data: Dictionary) -> void:
	if player == walker and (data.has("x") or data.has("y")):
		_way = direction(data)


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
				phase = "hra"
		"hra":
			_left = maxf(0.0, _left - STEP)
			_grace = maxf(0.0, _grace - STEP)
			cat.tick(STEP, pos)
			_move()
			_step_on_things()
			if bumps >= MOST_BUMPS:
				_finish("mama")
			elif flat.at_toilet(pos, REACH):
				_finish("zachod")
			elif _left <= 0.0:
				_finish("pozde")
		"konec":
			_wait -= STEP


func _finish(why: String) -> void:
	_why = why
	phase = "konec"
	_wait = SHOW_SECONDS
	_vel = Vector2.ZERO


## Krok je vždycky mnohem kratší než zeď, takže skrz ni nejde projít. Rychlost do zdi se ztratí,
## zbytek po ní klouže, a proto opírání ani spáry mezi zdmi další ránu nedají.
func _move() -> void:
	_vel = _vel.move_toward(_way * SPEED, ACCEL * STEP)
	if _vel.length() > 0.15:
		_heading = _vel.normalized()
	var before := pos
	pos += _vel * STEP
	for i in 5:
		var hit := _deepest()
		if hit.is_empty():
			return
		if i == 4:
			# Škvíra užší než postava: zůstane se tam, kde se stálo.
			pos = before
			_vel = Vector2.ZERO
			return
		pos += hit.out * hit.depth
		var into: float = -_vel.dot(hit.out)
		if into > 0.0:
			_vel += hit.out * into
		if into > QUIET:
			_strike(hit.kind, pos - hit.out * RADIUS)


func _deepest() -> Dictionary:
	var hit := {}
	var most := 0.001
	for w in flat.walls:
		var depth := RADIUS - ZachodFlat.gap(w, pos)
		if depth > most:
			most = depth
			hit = {kind = "zed", rect = w}
	for i in flat.items:
		var depth := RADIUS - ZachodFlat.gap(i.rect, pos)
		if depth > most:
			most = depth
			hit = {kind = i.kind, rect = i.rect}
	if hit.is_empty():
		return hit
	var r: Rect2 = hit.rect
	var off := pos - pos.clamp(r.position, r.end)
	hit.out = off.normalized() if off.length() > 0.0001 else (pos - r.get_center()).normalized()
	hit.depth = most
	return hit


func _step_on_things() -> void:
	for toy in flat.toys:
		if toy.pos.distance_to(pos) < RADIUS + ZachodFlat.TOY_RADIUS:
			_strike(toy.kind, toy.pos)
			flat.toys.erase(toy)
			break
	if not cat.gone and cat.pos.distance_to(pos) < RADIUS + ZachodCat.RADIUS:
		_strike("kocour", cat.pos)
		cat.gone = true


func _strike(kind: String, at: Vector2) -> void:
	if _grace > 0.0:
		return
	_grace = GRACE
	bumps += 1
	_bump = {kind = kind, at = at}


func view_for(who: int) -> Dictionary:
	var v := {phase = phase, ready_in = maxf(0.0, _wait) if phase == "pripravit" else 0.0, left = _left, total = SECONDS,
			bumps = bumps, why = _why, bump = _bump}
	if who == walker:
		v.walking = true
		v.erase("bump")
		return v
	v.merge({pos = pos, heading = _heading, cat = _cat_view()})
	if who != PC:
		v.walking = false
		v.plan = flat.plan()
		return v
	v.merge({walker = walker, speed = _vel.length(), plan = flat.plan() if phase == "konec" else null})
	v.merge(flat.lit(pos, LIGHT))
	if v.cat != null and phase != "konec" and cat.pos.distance_to(pos) > LIGHT:
		v.cat = null
	if phase == "konec":
		v.toys = flat.toys.duplicate(true)
	return v


func _cat_view() -> Variant:
	return null if cat.gone else {pos = cat.pos, facing = cat.facing, walking = cat.walking}


func result() -> Dictionary:
	return {success = _why == "zachod"} if phase == "konec" and _wait <= 0.0 else {}
