class_name SceneScreen
extends Control
## Základ miniher na PC: vlastní 3D scéna přes celou obrazovku, titulek a jmenovky.
## Potomek postaví scénu v _build() a každý pohled promítne v _update(view).
## Pohled přichází každý snímek, takže jednorázové věci (rány, oslavy) hlídá news().

## Kolik scén je právě ve stromu, při výměně chvíli dvě.
static var _open := 0

## Minihra, kterou scéna ukazuje.
var game: Minigame
var pawns: Array[Pawn] = []
## Diváci z crowd().
var fans: Array[Pawn] = []
var world: Node3D
var camera: Camera3D
var hud: SceneHud

var _cast: Array[String] = ["pepa", "bob"]
var _names: Array[String] = ["Hráč 1", "Hráč 2"]
var _random := RandomNumberGenerator.new()
var _shake := 0.0
var _eye := Transform3D.IDENTITY
var _eye_from := Vector3(0, 2, 8)
var _eye_to := Vector3.ZERO
var _camera_ride: Tween
var _age := 0.0
var _seen := {}
var _count_shown := -1
var _outcome := {}
var _signed := false
var _fan_hop := 0.5
var _cheering := 0.0


## Jestli obrazovka patří právě téhle rozehrané minihře.
static func belongs(screen: Control, to: Minigame) -> bool:
	return screen is SceneScreen and (screen as SceneScreen).game == to


## Volat před přidáním do stromu.
func set_cast(ids: Array[String], names: Array[String]) -> void:
	_cast = ids
	_names = names


func _enter_tree() -> void:
	# Kopec pod scénou není vidět, tak ať se zbytečně nepočítá.
	_open += 1
	get_tree().root.disable_3d = true


func _exit_tree() -> void:
	_open -= 1
	get_tree().root.disable_3d = _open > 0


func _ready() -> void:
	Ui.fill(self)
	_random.seed = 7
	var box := SubViewportContainer.new()
	box.stretch = true
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(Ui.fill(box))
	var view := SubViewport.new()
	view.own_world_3d = true
	view.msaa_3d = Viewport.MSAA_4X
	view.positional_shadow_atlas_size = 4096
	box.add_child(view)
	world = Node3D.new()
	view.add_child(world)
	camera = Camera3D.new()
	camera.fov = 42.0
	world.add_child(camera)
	hud = SceneHud.new()
	add_child(hud)
	_build()


func show_view(view: Dictionary) -> void:
	_update(view)


func _build() -> void:
	pass


func _update(_view: Dictionary) -> void:
	pass


func _process(delta: float) -> void:
	_age += delta
	_shake = maxf(0.0, _shake - delta * 1.6)
	var sway := Vector3(sin(_age * 0.4) * 0.06, sin(_age * 0.53) * 0.04, 0)
	var jolt := Vector3(sin(_age * 71.0), cos(_age * 83.0), 0) * _shake * _shake * 0.18
	camera.transform = _eye.translated(sway + jolt)
	_stir_fans(delta)


## Otřes kamery, power 0 až 1. Slabší otřes nepřebije silnější.
func shake(power := 1.0) -> void:
	_shake = maxf(_shake, power)


func look(from: Vector3, to: Vector3) -> void:
	_eye_from = from
	_eye_to = to
	_eye = Transform3D(Basis.IDENTITY, from).looking_at(to)
	camera.transform = _eye


## Plynulý přejezd kamery. Nový přejezd starý zruší.
func travel(from: Vector3, to: Vector3, seconds := 1.2) -> void:
	if _camera_ride:
		_camera_ride.kill()
	var start := [_eye_from, _eye_to]
	_camera_ride = create_tween()
	_camera_ride.tween_method(func(t: float) -> void: look(start[0].lerp(from, t), start[1].lerp(to, t)), 0.0, 1.0, seconds) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)


## Změnil se údaj od minulého pohledu? První pohled je vždycky ne: scéna se po výpadku staví
## uprostřed hry a staré body nesmí spustit oslavu.
func news(key: String, value: Variant) -> bool:
	var fresh: bool = _seen.has(key) and _seen[key] != value
	_seen[key] = value.duplicate(true) if value is Array or value is Dictionary else value
	return fresh


## Figurka hráče. turn = 0 kouká do kamery.
func actor(player: int, pos: Vector3, turn: float, size: float, parent: Node3D = world) -> Pawn:
	var p := Pawn.new(_cast[player], player)
	p.position = pos
	p.rotation.y = turn
	p.scale = Vector3.ONE * size
	parent.add_child(p)
	pawns.append(p)
	return p


## Figurky, které zrovna nehrají, dělají diváky.
func spectators() -> Array[String]:
	var out: Array[String] = []
	for id: String in Pawn.HEAD:
		if not _cast.has(id):
			out.append(id)
	return out


## Rozestaví zbylé figurky jako diváky. Sami občas poskočí, po cheer() skáčou všichni.
func crowd(places: Array[Vector3], turn := 0.0, size := 1.15) -> void:
	var ids := spectators()
	for i in mini(ids.size(), places.size()):
		var fan := Pawn.new(ids[i], i % 2)
		fan.position = places[i]
		fan.rotation.y = turn
		fan.scale = Vector3.ONE * size
		fan.ring.visible = false
		world.add_child(fan)
		fans.append(fan)


func cheer(seconds := 2.0) -> void:
	_cheering = seconds
	for f in fans:
		f.reach("nahoru", 0.15)


func _stir_fans(delta: float) -> void:
	if fans.is_empty():
		return
	if _cheering > 0.0:
		_cheering -= delta
		if _cheering <= 0.0:
			for f in fans:
				f.reach("klid", 0.4)
	_fan_hop -= delta
	if _fan_hop <= 0.0:
		_fan_hop = 0.1 if _cheering > 0.0 else _random.randf_range(0.7, 1.8)
		(fans[_random.randi() % fans.size()] as Pawn).hop()


## Nápis, který v místě dění vyskočí a zmizí: „+1“, „PRÁSK!“.
func pop(pos: Vector3, text: String, color := Ui.GOLD, size := 0.6) -> void:
	var l := text3d(world, pos, size, color)
	l.font = load("res://ui/pisma/Bungee-Regular.ttf")
	l.text = text
	l.outline_size = 36
	l.outline_modulate = Ui.NIGHT
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.scale = Vector3.ONE * 0.2
	var t := create_tween()
	t.tween_property(l, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(l, "position:y", pos.y + size * 1.2, 0.9).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.tween_property(l, "modulate:a", 0.0, 0.25)
	t.parallel().tween_property(l, "outline_modulate:a", 0.0, 0.25)
	t.tween_callback(l.queue_free)


func confetti(pos: Vector3) -> void:
	Look.burst(world, pos, [Ui.LEAF, Ui.GOLD, Ui.ROSE, Ui.PLAYER[0], Ui.PLAYER[1]] as Array[Color], 130, 6.5, 0.09, false, 2.4)


func text3d(parent: Node3D, pos: Vector3, size: float, color := Ui.NIGHT, width := 0.0) -> Label3D:
	var l := Label3D.new()
	l.font_size = 128
	l.pixel_size = size / 128.0
	l.modulate = color
	l.outline_size = 0
	l.position = pos
	if width > 0.0:
		l.width = width / l.pixel_size
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.line_spacing = -24.0
	parent.add_child(l)
	return l


func lamp(pos: Vector3, color: Color, energy: float, reach: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = color
	l.light_energy = energy
	l.omni_range = reach
	l.light_specular = 0.3
	world.add_child(l)
	return l


func spot(from: Vector3, to: Vector3, color: Color, energy: float, angle := 32.0, shadow := true) -> SpotLight3D:
	var l := SpotLight3D.new()
	l.light_color = color
	l.light_energy = energy
	l.spot_range = from.distance_to(to) * 1.8
	l.spot_angle = angle
	l.spot_attenuation = 0.6
	l.shadow_enabled = shadow
	l.shadow_blur = 1.5
	l.look_at_from_position(from, to)
	world.add_child(l)
	return l


# --- Popisky ---

func title(text: String, color := Ui.GOLD) -> void:
	hud.title(text, color)


func note(text: String, color := Ui.CREAM) -> void:
	hud.note(text, color)


## Jmenovka v rohu, pod jménem stav hráče.
func corner(player: int, text: String) -> void:
	hud.corner(player, _names[player], text)


func clock(left: float, total: float) -> void:
	hud.clock(left, total)


func score(player: int, points: int, need := 0) -> void:
	hud.score(player, points, need)


func verdict(text: String, color := Ui.GOLD) -> void:
	hud.verdict(text, color)


## Odpočet před startem: 3, 2, 1 a povel. Volá se s každým pohledem, nula znamená, že se hraje.
func countdown(ready_in: float, go := "TEĎ!") -> void:
	var n := ceili(ready_in)
	if n == _count_shown:
		return
	var before := _count_shown
	_count_shown = n
	if n > 0:
		verdict(str(n), Ui.CREAM)
	elif before > 0:
		verdict(go, Ui.LEAF)
		get_tree().create_timer(0.7).timeout.connect(func() -> void:
			if _count_shown == 0 and _outcome.is_empty():
				verdict(""))


## Body, čas a odpočet pro hry postavené na Rounds. Stačí předat pohled z Rounds.view().
func show_rounds(view: Dictionary) -> void:
	if not _signed:
		_signed = true
		hud.sign(_names, game.info().title if game else "")
	for p in 2:
		score(p, view.scores[p], view.need)
	clock(view.left if view.phase == "hra" else -1.0, view.total)
	countdown(view.ready_in)


## Vyhlášení: nápis, konfety, vítěz slaví a poražený svěsí hlavu. result = {winner}, {success} nebo {points}.
## Smí se volat s každým pohledem, proběhne jednou. Prázdný slovník vyhlášení uklidí před dalším kolem.
func present(result: Dictionary, text := "") -> void:
	if result == _outcome:
		return
	_outcome = result.duplicate()
	if result.is_empty():
		verdict("")
		for p in pawns:
			p.slump(false)
		return
	var together: bool = result.get("success", result.get("points", 0) > 0)
	var winner: int = result.get("winner", -1)
	if result.has("winner"):
		verdict(text if text != "" else ("Vítěz: %s" % _names[winner] if winner >= 0 else "Remíza!"),
				Ui.PLAYER[winner] if winner >= 0 else Ui.GOLD)
	else:
		verdict(text if text != "" else ("Povedlo se!" if together else "Tak nic."), Ui.LEAF if together else Ui.ROSE)
	for p in pawns.size():
		if together or p == winner:
			pawns[p].reach("nahoru")
			pawns[p].celebrate()
			confetti(pawns[p].global_position + Vector3(0, 1.6 * pawns[p].scale.y, 0.3))
		elif not pawns[p].down:
			pawns[p].slump()
	if together or winner >= 0:
		cheer()
