class_name BlanketMeter
extends Control
## Malý obrázek deky na telefonu: kdo kde stojí a jestli je deka napnutá.

const Logic := preload("res://minihry/deka/logic.gd")

var _players := [-1.4, 1.4]
var _me := 0
var _taut := true


func _init() -> void:
	custom_minimum_size.y = 150
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func show_blanket(players: Array, me: int, taut: bool) -> void:
	if _players == players and _me == me and _taut == taut:
		return
	_players = players.duplicate()
	_me = me
	_taut = taut
	queue_redraw()


func _draw() -> void:
	var ground := size.y / 2.0 + 44.0
	draw_line(Vector2(0, ground + 18), Vector2(size.x, ground + 18), Color(Ui.MUTED, 0.3), 3.0, true)
	var hands: Array[Vector2] = []
	for x: float in _players:
		hands.append(Vector2(remap(x, -6.0, 6.0, 34.0, size.x - 34.0), ground - 44.0))
	var gap: float = _players[1] - _players[0]
	var deep := Logic.sag(gap) * 46.0
	var line := PackedVector2Array()
	for i in 21:
		var t := i / 20.0
		line.append(hands[0].lerp(hands[1], t) + Vector2(0, deep * 4.0 * t * (1.0 - t)))
	draw_polyline(line, Ui.LEAF if _taut else Ui.ROSE, 9.0, true)
	for p in 2:
		var r := 19.0 if p == _me else 13.0
		draw_line(hands[p], hands[p] + Vector2(0, 58), Color(Ui.PLAYER[p], 0.7), 8.0, true)
		draw_circle(hands[p], r + 4.0, Ui.NIGHT, true, -1.0, true)
		draw_circle(hands[p], r, Ui.PLAYER[p], true, -1.0, true)
