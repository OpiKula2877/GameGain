class_name Ui
## Společný vzhled: barvy, popisky, tlačítka a panely.

const NIGHT := Color("1b1330")
const PLUM := Color("33244f")
const CREAM := Color("f7ecd3")
const MUTED := Color("b9a9cf")
const LEAF := Color("93cc4a")
const EMBER := Color("ff8a3d")
const ROSE := Color("ef5d75")
const GOLD := Color("ffcf4a")
const PLAYER := [Color("ff8a3d"), Color("4fc3d9")]


static func label(text: String, size := 24, color := CREAM) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


## Nadpis písmem z neonových štítů.
static func heading(text: String, size := 40, color := GOLD) -> Label:
	var l := label(text, size, color)
	l.add_theme_font_override("font", load("res://ui/pisma/Bungee-Regular.ttf"))
	return l


## Obrázek z ui/obrazky.
static func picture(name: String, size := 64.0) -> TextureRect:
	var t := TextureRect.new()
	var path := "res://ui/obrazky/%s.webp" % name
	if ResourceLoader.exists(path):
		t.texture = load(path)
	t.custom_minimum_size = Vector2(size, size)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


static func box(color: Color, radius := 18, pad := 16) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(pad)
	return s


static func button(text: String, color := LEAF, height := 88) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size.y = height
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 26)
	for state in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(state, NIGHT)
	b.add_theme_color_override("font_disabled_color", Color(CREAM, 0.45))
	b.add_theme_stylebox_override("normal", box(color))
	b.add_theme_stylebox_override("hover", box(color.lightened(0.08)))
	b.add_theme_stylebox_override("pressed", box(color.darkened(0.2)))
	b.add_theme_stylebox_override("disabled", box(PLUM))
	return b


static func column(separation := 16) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", separation)
	return v


static func row(separation := 16) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", separation)
	return h


static func panel(content: Control, color := PLUM, pad := 20) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", box(color, 22, pad))
	p.add_child(content)
	return p


static func fill(c: Control) -> Control:
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return c


static func spacer() -> Control:
	var c := Control.new()
	c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


static func clear(parent: Node) -> void:
	for c in parent.get_children():
		parent.remove_child(c)
		c.queue_free()
