class_name DrawScreen
extends PcScreen
## Los minihry: názvy se protočí jako na automatu, zastaví na vylosované a přilepí se sázka.

const SPIN := 1.35
const HOLD := 1.05
const LINE := 96.0

var _names: Array[String] = []
var _reel: Control
var _at := 0.0
var _stake: String


## names jsou všechny minihry, title ta vylosovaná.
func _init(names: Array[String], title: String, stake: String) -> void:
	super(900.0, 0.5)
	_stake = stake
	if stake == "rozstrel":
		column.add_child(Ui.sign("POSLEDNÍ ŠLUK", 104, Ui.ROSE))
		column.add_child(Ui.label("Jedno kolo Šerifa. Rozhodne o všem, co jste dnes promarnili.", 30))
		return
	column.add_child(Ui.sign("RVAČKA", 150, Ui.ROSE))
	var others := names.filter(func(n: String) -> bool: return n != title)
	others.shuffle()
	for i in 14:
		_names.append(others[i % others.size()] if not others.is_empty() else title)
	_names.append(title)
	_reel = Control.new()
	_reel.custom_minimum_size.y = LINE * 1.9
	_reel.clip_contents = true
	_reel.draw.connect(_draw_reel)
	column.add_child(Ui.neon_panel(_reel, Ui.GOLD, 14))


## Celé trvá nejvýš 2,5 s.
func run() -> void:
	if _stake != "rozstrel":
		var spin := create_tween()
		spin.tween_method(_turn, 0.0, float(_names.size() - 1), SPIN).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
		await spin.finished
		var tag := Ui.badge(Stake.NAMES[_stake], Ui.GOLD, 40)
		column.add_child(tag)
		await get_tree().process_frame
		Ui.pop(tag, 1.7)
	else:
		await get_tree().create_timer(SPIN).timeout
	await get_tree().create_timer(HOLD).timeout


func _turn(at: float) -> void:
	_at = at
	_reel.queue_redraw()


func _draw_reel() -> void:
	var font := Ui.sign_font()
	var middle := _reel.size.y / 2.0
	for i in _names.size():
		var y := middle + (i - _at) * LINE
		if absf(y - middle) > LINE * 1.6:
			continue
		var close := 1.0 - minf(absf(y - middle) / LINE, 1.0)
		var size := Ui.fitting_size(font, _names[i].replace(" ", "\u00a0"), 62, _reel.size.x - 40.0)
		var wide := font.get_string_size(_names[i], HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		var at := Vector2((_reel.size.x - wide) / 2.0, y + size * 0.36)
		_reel.draw_string(font, at, _names[i], HORIZONTAL_ALIGNMENT_LEFT, -1, size, Ui.PLUM.lightened(0.15).lerp(Ui.GOLD, close))
