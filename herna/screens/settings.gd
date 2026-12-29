class_name SettingsScreen
extends PcScreen
## Nastavení partie myší na PC. Volby drží zamáčknuté jako na starém rádiu.

signal start(settings: Dictionary)
signal resume

## Nabídka map. Nová mapa je jen další řádek a obrázek 640×360 v ui/obrazky.
const MAPS: Array[Dictionary] = [
	{id = "sidliste", name = "Sídliště po půlnoci", image = "mapa_sidliste", rule = "Kdo má na konci víc Palic, vyhrává"},
	{id = "kopec", name = "Kopec", image = "mapa_kopec", rule = "Totéž, jen na čerstvém vzduchu"},
	{id = "valhala", name = "Schody do Valhaly", image = "mapa_valhala", rule = "První nahoře vyhrává celou partii"},
]
const CARD_HEIGHT := 222.0

## Tlačítka map podle klíče.
var maps := {}

var _values: Dictionary = {map = "sidliste"}.merged(GameState.DEFAULTS, true)


func _init(can_resume: bool, choices: Array = MAPS, with_bot := false) -> void:
	# Pravý dolní roh patří tlačítku celé obrazovky.
	super(1110.0, 1.0)
	column.add_child(Ui.heading("Jak moc to dneska přeženeme?", 42))
	_build_maps(choices)
	var options := GridContainer.new()
	options.columns = 2
	options.add_theme_constant_override("h_separation", 36)
	options.add_theme_constant_override("v_separation", 10)
	column.add_child(options)
	_choice(options, "Délka cesty", "length", [30, 45, 60], ["Krátká", "Střední", "Dlouhá"])
	_choice(options, "Rvačka po kolika kolech", "interval", [1, 2, 3], ["1", "2", "3"])
	_choice(options, "Strop potahů na hráče", "cap", [5, 8, 10, 15], ["5", "8", "10", "15"])
	if with_bot:
		_choice(options, "Jak dobrý je bot", "bot", ["lehky", "stredni", "tezky"], ["Lehký", "Střední", "Těžký"])
	else:
		_choice(options, "Pomoc pro prohrávajícího", "handicap", [true, false], ["Ano", "Ne"])
	var row := Ui.row(20)
	column.add_child(row)
	if can_resume:
		var r := Ui.button("Pokračovat v rozehrané", Ui.GOLD, 100)
		r.pressed.connect(func(): resume.emit())
		row.add_child(r)
	var b := Ui.button("Nová hra", Ui.LEAF, 100)
	b.pressed.connect(begin)
	row.add_child(b)


func begin() -> void:
	start.emit(_values.duplicate())


## Mapa se vybírá obrázkem. Když chybí, zůstane na kartě jen jméno a pravidlo.
func _build_maps(choices: Array) -> void:
	var row := Ui.row(18)
	column.add_child(row)
	var group := ButtonGroup.new()
	for map: Dictionary in choices:
		var b := _radio("", group)
		b.custom_minimum_size.y = CARD_HEIGHT
		b.button_pressed = map.id == _values.map
		b.toggled.connect(func(on: bool):
			if on:
				_values.map = map.id)
		b.show_picture(map.image, 11.0)
		b.picture_node().stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		b.picture_node().clip_contents = true
		b.picture_node().add_child(_caption(map))
		row.add_child(b)
		maps[map.id] = b


func _caption(map: Dictionary) -> Control:
	var lines := Ui.column(-6)
	lines.add_child(Ui.heading(map.name, 23, Ui.CREAM))
	var rule := Ui.label(map.rule, 17)
	lines.add_child(rule)
	var strip := Ui.panel(lines, Color(Ui.INK, 0.8), 0)
	(strip.get_theme_stylebox("panel") as StyleBoxFlat).set_content_margin_all(4)
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strip.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	strip.grow_vertical = Control.GROW_DIRECTION_BEGIN
	return strip


func _choice(parent: Control, title: String, key: String, values: Array, names: Array) -> void:
	var col := Ui.column(6)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(col)
	var l := Ui.label(title, 22)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	col.add_child(l)
	var row := Ui.row(10)
	var group := ButtonGroup.new()
	for i in values.size():
		var b := _radio(names[i], group)
		b.custom_minimum_size.y = 66
		b.text_size = 24
		b.button_pressed = values[i] == _values[key]
		b.toggled.connect(func(on: bool):
			if on:
				_values[key] = values[i])
		row.add_child(b)
	col.add_child(row)


## Přepínač: vybraný zůstane zamáčknutý a rozsvícený.
func _radio(text: String, group: ButtonGroup) -> ChunkyButton:
	var b: ChunkyButton = Ui.button(text, Ui.PLUM.lightened(0.1), 60)
	b.add_theme_stylebox_override("pressed", ChunkyBox.create(Ui.EMBER, true))
	b.add_theme_stylebox_override("hover_pressed", ChunkyBox.create(Ui.EMBER.lightened(0.06), true))
	for state in ["font_pressed_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(state, Ui.INK)
	b.toggle_mode = true
	b.button_group = group
	return b
