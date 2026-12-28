class_name PaddlePad
extends TouchControl
## Plocha na pálku. Prst ji posouvá, kdekoli leží, a dotek jinde ji nepřehodí, protože hráč kouká na PC.
## Vedle místa hlásí i rychlost prstu, z té je faleš.

## place 0 je nahoře, speed je v šířkách stolu za sekundu.
signal moved(place: float, speed: float)
signal rested

## Přes celý stůl je to tenhle díl výšky plochy.
const TRAVEL := 0.6
## Z jak dlouhé chvíle se počítá rychlost.
const WINDOW_MS := 90

var value := 0.5
## Číslo hráče. Hráč 0 stojí vlevo, stůl má tedy napravo.
var player := 0:
	set(number):
		if player != number:
			player = number
			queue_redraw()

var _anchor := 0.0
var _anchor_value := 0.5
## Dráha prstu jako [poloha v šířkách stolu, čas].
var _trail: Array = []
var _moving := false
var _hit := 0.0
## Kreslení si obrázek samo nedrží, bez odkazu by z něj zbyl bílý obdélník.
var _pictures: Array[Texture2D] = [picture_of("vec_palka_0"), picture_of("vec_palka_1")]


func _init() -> void:
	super()
	custom_minimum_size = Vector2(200, 260)


func _rest() -> void:
	rested.emit()


func flash() -> void:
	_hit = 1.0


func _began(at: Vector2) -> void:
	_anchor = at.y
	_anchor_value = value
	_trail = [[_finger_way(at), Time.get_ticks_msec()]]
	buzz(12)


func _finger_way(at: Vector2) -> float:
	return at.y / maxf(1.0, size.y * TRAVEL)


func _moved(at: Vector2) -> void:
	var wanted := _anchor_value + (at.y - _anchor) / maxf(1.0, size.y * TRAVEL)
	value = clampf(wanted, 0.0, 1.0)
	if wanted != value:
		# Za krajem se kotva veze s prstem, zpátky to jde hned.
		_anchor = at.y
		_anchor_value = value
	_trail.append([_finger_way(at), Time.get_ticks_msec()])
	_moving = true
	_offer([value, _speed()])


func _ended(_at: Vector2, lost: bool) -> void:
	if _moving and not lost:
		_send_now([value, _speed()])


func _speed() -> float:
	var now := Time.get_ticks_msec()
	while _trail.size() > 2 and now - _trail[0][1] > WINDOW_MS:
		_trail.pop_front()
	return (_trail[-1][0] - _trail[0][0]) / maxf(0.016, (now - _trail[0][1]) / 1000.0)


func _send(v: Variant) -> void:
	moved.emit(v[0], v[1])


func _process(delta: float) -> void:
	super(delta)
	if _moving and _since >= GAP and (not is_held() or Time.get_ticks_msec() - _trail[-1][1] > WINDOW_MS):
		_moving = false
		_send_now([value, 0.0])
	if _hit > 0.0:
		_hit = maxf(0.0, _hit - delta * 3.5)
		queue_redraw()


## Konec stolu shora, stejně jako na PC, a pálka na jeho hraně.
func _draw() -> void:
	var tint := _tint()
	_plate(Rect2(Vector2.ZERO, size), Color("3b2a3a"), Color(tint, 0.35 + 0.65 * _press))
	var right := player == 0
	var margin := 14.0
	var side := minf(size.x * 0.5, size.y * 0.36)
	var table := Rect2(size.x * 0.46 if right else margin, margin, size.x * 0.54 - margin, size.y - margin * 2.0)
	_plate(table, Color("1f7a66") if enabled else Color("2c4a48"), Color("cdbfae"), 10, 7)
	var line := Color(Ui.CREAM, 0.75 if enabled else 0.3)
	draw_line(Vector2(table.position.x, size.y / 2.0), Vector2(table.end.x, size.y / 2.0), line, 4.0)
	draw_rect(table.grow(-20), line, false, 4.0)
	var top := margin + side * 0.42
	var x := table.position.x if right else table.end.x
	var at := Vector2(x + (-side * 0.12 if right else side * 0.12), lerpf(top, size.y - top, value))
	for way: float in [-1.0, 1.0]:
		var room := (at.y - top) if way < 0.0 else (size.y - top - at.y)
		if room > side * 0.2:
			_arrow(at + Vector2(0, way * side * 0.72), way * PI / 2.0, side * 0.11, Color(tint, 0.85))
	if is_held() or _hit > 0.0:
		_glow(at, side * 0.44, tint.lightened(0.4 * _hit), 0.6 * _press + 1.4 * _hit)
	var tall := side * (1.0 + 0.12 * _hit)
	draw_set_transform(at, PI / 2.0 if right else -PI / 2.0)
	draw_texture_rect(_pictures[player], Rect2(-Vector2(0.5, 0.42) * tall, Vector2.ONE * tall), false, Color.WHITE if enabled else Color(0.6, 0.6, 0.6))
	draw_set_transform(Vector2.ZERO)
