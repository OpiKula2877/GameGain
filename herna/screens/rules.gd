class_name RulesScreen
extends PcScreen
## Pravidla minihry nad její živou scénou. Čeká na potvrzení z obou telefonů.

var _scene: SceneScreen
var _names: Array[String] = []
var _windows: Array[Dictionary] = []
var _waiting: Label
## Aktivitu hraje jen jeden. Je to ten, na koho se čeká hned napoprvé, druhý fandí.
var _solo := false
var _playing := -1


## scene se postaví pod pravidla a po potvrzení se vezme přes release_scene().
func _init(info: Dictionary, stake: String, players: Array[PlayerState], scene: SceneScreen = null) -> void:
	super(1000.0, 0.34)
	column.get_parent().queue_free()
	_scene = scene
	_solo = info.kind == "solo"
	if scene:
		add_child(scene)
		move_child(scene, 0)
	_build_top(info, stake)
	for p in 2:
		_names.append(players[p].name)
		_build_window(p, players[p])
	_build_bottom(info)


func _ready() -> void:
	if _scene:
		_scene.hud.visible = false


## Odevzdá postavenou scénu, aby se před hrou nestavěla podruhé.
func release_scene() -> SceneScreen:
	var out := _scene
	_scene = null
	if out:
		remove_child(out)
		out.hud.visible = true
	return out


func set_waiting(names: Array) -> void:
	if _solo and _playing < 0 and not names.is_empty():
		_playing = _names.find(names[0])
	for p in 2:
		if _solo and p != _playing:
			_windows[p].state.text = "Fandí"
			_windows[p].state.add_theme_color_override("font_color", Ui.MUTED)
			continue
		var is_ready := not names.has(_names[p])
		if is_ready and not _windows[p].check.visible:
			_windows[p].check.visible = true
			Ui.pop(_windows[p].check)
		_windows[p].check.visible = is_ready
		_windows[p].state.text = "Připraveno" if is_ready else "Čeká se"
		_windows[p].state.add_theme_color_override("font_color", Ui.LEAF if is_ready else Ui.CREAM)
	_waiting.text = "Potvrďte na telefonu: " + ", ".join(names) if not names.is_empty() else "Jde se na to."


func _build_top(info: Dictionary, stake: String) -> void:
	var top := Ui.column(16)
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top.offset_top = 26
	top.offset_left = 40
	top.offset_right = -40
	add_child(top)
	top.add_child(Ui.heading(info.title, 76))
	var tags := Ui.row(26)
	tags.alignment = BoxContainer.ALIGNMENT_CENTER
	tags.add_child(Ui.kind_badge(info.kind, 26))
	tags.add_child(Ui.badge(Stake.NAMES[stake], Ui.GOLD, 26))
	top.add_child(tags)


func _build_window(player: int, who: PlayerState) -> void:
	var col := Ui.column(8)
	var window := Ui.portrait(who.pawn, 200.0, Ui.PLAYER[player])
	col.add_child(window)
	var check := Ui.picture("fajfka", 92.0)
	check.visible = false
	window.add_child(check)
	check.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	check.position = Vector2(124, 112)
	col.add_child(Ui.number(who.name, 24, Ui.PLAYER[player]))
	var state := Ui.number("", 20)
	col.add_child(state)
	col.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT if player == 0 else Control.PRESET_CENTER_RIGHT)
	col.grow_horizontal = Control.GROW_DIRECTION_END if player == 0 else Control.GROW_DIRECTION_BEGIN
	col.grow_vertical = Control.GROW_DIRECTION_BOTH
	col.offset_left = 44 if player == 0 else -44
	col.offset_right = col.offset_left
	# Nad spodním panelem s pravidly.
	col.offset_top = -62
	col.offset_bottom = -62
	add_child(col)
	_windows.append({check = check, state = state})


func _build_bottom(info: Dictionary) -> void:
	var line := Ui.row(28)
	line.add_child(Ui.controls(info.get("controls", []), 128.0))
	var words := Ui.column(8)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var rules := Ui.label(info.rules, 27)
	rules.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	words.add_child(rules)
	_waiting = Ui.label("", 21, Ui.GOLD)
	_waiting.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	words.add_child(_waiting)
	line.add_child(words)
	var panel := Ui.neon_panel(line, Ui.kind_color(info.kind), 24)
	panel.custom_minimum_size.x = 940
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	panel.offset_top = -24
	panel.offset_bottom = -24
	add_child(panel)
