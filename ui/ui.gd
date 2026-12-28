class_name Ui
## Společný vzhled pro PC i telefon: neonový štít na nočním sídlišti.
## Barvy, nadpisy, tlačítka, panely, ikony a malé animace. Obrazovky z toho jen skládají.

const INK := Color("0e0820")
const NIGHT := Color("1b1330")
const PLUM := Color("33244f")
const CREAM := Color("f7ecd3")
const MUTED := Color("b9a9cf")
const NEON := Color("b58cff")
const LEAF := Color("93cc4a")
const EMBER := Color("ff8a3d")
const ROSE := Color("ef5d75")
const GOLD := Color("ffcf4a")
const PLAYER := [Color("ff8a3d"), Color("4fc3d9")]
## Čím se minihra ovládá, slovy pod ikonou.
const KIND_NAMES := {"duel": "Proti sobě", "coop": "Spolu", "solo": "Jen pro jednoho"}
const CONTROLS := {joystick = "Joystick", tlacitko = "Tlačítko", podrzeni = "Podrž a pusť", svih = "Švihni",
		tah = "Kresli prstem", naklon = "Nakláněj telefon", vyber = "Vyber", kolecko = "Otáčej kolečkem",
		posuvnik = "Posouvej", klepani = "Klepej"}


# --- Písmo ---

## Drží se napořád. Kreslená písmena si písmo sama nedrží a po uvolnění by z nich zbyly obdélníky.
static var _sign_font: Font


static func sign_font() -> Font:
	if _sign_font == null:
		_sign_font = load("res://ui/pisma/Bungee-Regular.ttf")
	return _sign_font


static func label(text: String, size := 24, color := CREAM) -> Label:
	return _dress(Label.new(), text, size, color)


## Popisek na jeden řádek, do řad vedle ikon.
static func label_line(text: String, size := 24, color := CREAM) -> Label:
	var l := label(text, size, color)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	return l


## Nadpis písmem z neonových štítů. Dlouhé slovo se zmenší, aby se vešlo na řádek.
static func heading(text: String, size := 40, color := GOLD) -> Label:
	var l: FitLabel = _dress(FitLabel.new(), text, size, color)
	l.text_size = size
	l.add_theme_font_override("font", sign_font())
	l.add_theme_constant_override("line_spacing", -int(size * 0.12))
	return glow(l, size)


## Číslo nebo krátký údaj písmem štítů, nikdy se neláme.
static func number(text: String, size := 28, color := CREAM) -> Label:
	var l := label(text, size, color)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.add_theme_font_override("font", sign_font())
	return glow(l, size)


## Tmavá linka kolem písmen, aby šla číst i přes 3D scénu.
static func glow(l: Label, size: int) -> Label:
	l.add_theme_constant_override("outline_size", maxi(int(size * 0.22), 5))
	l.add_theme_color_override("font_outline_color", INK)
	l.add_theme_color_override("font_shadow_color", INK)
	l.add_theme_constant_override("shadow_outline_size", maxi(int(size * 0.22), 5))
	l.add_theme_constant_override("shadow_offset_x", 0)
	l.add_theme_constant_override("shadow_offset_y", maxi(int(size * 0.07), 2))
	return l


## Vývěsní štít ze samostatných svítících písmen. Šetřit, nejvýš jeden na obrazovku.
static func sign(text: String, size := 80, color := LEAF) -> NeonSign:
	return NeonSign.create(text, size, color)


static func _dress(l: Label, text: String, size: int, color: Color) -> Label:
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if color.get_luminance() > 0.3:
		# Světlé písmo dostane tmavou linku, ať se neztratí nad rozsvícenými okny.
		l.add_theme_constant_override("outline_size", 6)
		l.add_theme_color_override("font_outline_color", INK)
	return l


## Největší písmo do dané velikosti, při kterém se nejdelší slovo vejde na šířku.
static func fitting_size(font: Font, text: String, biggest: int, room: float) -> int:
	if room < 8.0:
		return biggest
	var widest := 0.0
	for word in text.replace("\n", " ").split(" ", false):
		widest = maxf(widest, font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, biggest).x)
	return biggest if widest <= room else maxi(int(biggest * room / widest) - 1, 10)


# --- Obrázky a údaje ---

## Obrázek z ui/obrazky.
static func picture(name: String, size := 64.0) -> TextureRect:
	var t := TextureRect.new()
	var path := "res://ui/obrazky/%s.webp" % name
	if ResourceLoader.exists(path):
		t.texture = load(path)
	t.custom_minimum_size = Vector2(size, size)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


## Figurka v rozsvíceném okně. Vlastnosti lit a blind zhasnou nebo stáhnou roletu.
static func portrait(id: String, size := 96.0, frame := CREAM) -> PortraitWindow:
	return PortraitWindow.create(id, size, frame)


## Figurka podle jména hráče, prázdné, když se tak nikdo nejmenuje.
static func pawn_of(player_name: String) -> String:
	for p: Dictionary in Data.read("postavy"):
		if p.name == player_name:
			return p.id
	return ""


## Samolepka s krátkým textem, nalepená trochu nakřivo.
static func badge(text: String, color := ROSE, size := 20) -> Sticker:
	var l := label(text, size, INK if color.get_luminance() > 0.42 else CREAM)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.add_theme_font_override("font", sign_font())
	return Sticker.create(l, color)


## Štítek, jestli se hraje proti sobě, nebo spolu.
static func kind_badge(kind: String, size := 20) -> Sticker:
	return badge(KIND_NAMES[kind], kind_color(kind), size)


static func kind_color(kind: String) -> Color:
	return {"duel": ROSE, "coop": LEAF, "solo": NEON}[kind]


static func money(n: int, size := 34.0) -> Counter:
	return Counter.create("mince", n, size)


static func clubs(n: int, size := 34.0) -> Counter:
	return Counter.create("palice", n, size)


static func puffs(n: int, size := 34.0) -> Counter:
	return Counter.create("brko", n, size)


## Dohořívající čas, plní se přes show_time(zbývá, celkem).
static func timer(height := 40.0) -> BurnTimer:
	return BurnTimer.create(height)


## Body jako rozsvícená okna, plní se přes show_score(body, potřeba).
static func pips(color := GOLD, size := 26.0) -> Pips:
	return Pips.create(color, size)


## Ikony ovládání vedle sebe, pod každou krátký popis.
static func controls(names: Array, size := 120.0) -> HBoxContainer:
	var out := row(int(size * 0.16))
	out.alignment = BoxContainer.ALIGNMENT_CENTER
	out.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for name: String in names:
		var one := column(2)
		one.add_child(picture("ovladani_" + name, size))
		var caption := label(CONTROLS.get(name, ""), clampi(int(size * 0.15), 16, 24))
		caption.custom_minimum_size.x = size
		one.add_child(caption)
		out.add_child(one)
	return out


# --- Plochy a tlačítka ---

static func box(color: Color, radius := 18, pad := 16) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(pad)
	return s


## Rám z neonové trubice.
static func neon(color := NEON, fill := NIGHT, pad := 20, lit := true) -> NeonBox:
	return NeonBox.create(color, fill, 18, pad, lit)


static func button(text: String, color := LEAF, height := 88) -> Button:
	var b := ChunkyButton.new()
	b.text = text
	b.custom_minimum_size.y = height
	b.paint(color)
	b.text_size = 26 if height < 100 else 32
	return b


## Dlaždice s obrázkem z ui/obrazky přes celou plochu.
static func tile(id: String, color := PLUM) -> ChunkyButton:
	var b: ChunkyButton = button("", color, 60)
	b.size_flags_vertical = Control.SIZE_EXPAND_FILL
	b.show_picture(id)
	return b


## Přebarví hotové tlačítko z Ui.button.
static func tint(b: Button, color: Color) -> void:
	(b as ChunkyButton).paint(color)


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
	var s := box(color, 14, pad)
	s.border_width_top = 3
	s.border_color = Color(color.lerp(Color.WHITE, 0.18), color.a)
	s.shadow_color = Color(INK, 0.75 * color.a)
	s.shadow_size = 4
	s.shadow_offset = Vector2(0, 5)
	p.add_theme_stylebox_override("panel", s)
	p.add_child(content)
	return p


static func neon_panel(content: Control, color := NEON, pad := 20, lit := true) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", neon(color, Color(NIGHT, 0.94), pad, lit))
	p.add_child(content)
	return p


static func fill(c: Control) -> Control:
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return c


static func center(c: Control) -> Control:
	c.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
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


## Motiv pro to, co obrazovky neskládají samy: psací pole, posuvníky a zaostření.
static func theme() -> Theme:
	var t := Theme.new()
	t.default_font_size = 24
	t.set_stylebox("normal", "LineEdit", neon(NEON, INK, 14, false))
	t.set_stylebox("focus", "LineEdit", neon(GOLD, INK, 14))
	t.set_color("font_color", "LineEdit", CREAM)
	t.set_color("font_placeholder_color", "LineEdit", Color(MUTED, 0.6))
	t.set_color("caret_color", "LineEdit", GOLD)
	t.set_color("selection_color", "LineEdit", Color(NEON, 0.5))
	t.set_constant("caret_width", "LineEdit", 3)
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_stylebox("scroll", "VScrollBar", box(INK, 6, 4))
	t.set_stylebox("grabber", "VScrollBar", box(NEON, 6, 4))
	t.set_stylebox("panel", "PanelContainer", StyleBoxEmpty.new())
	return t


# --- Pohyb. Nic z toho neblokuje vstup a všechno skončí do 0,3 s. ---

## Prvek poskočí z menší velikosti do své.
static func pop(c: Control, from := 0.6) -> void:
	if not c.is_inside_tree():
		return
	c.pivot_offset = c.size / 2.0
	c.scale = Vector2.ONE * from
	c.create_tween().tween_property(c, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Obrazovka naskočí jako zářivka: blik, tma, světlo.
static func flicker_in(c: CanvasItem) -> void:
	if not c.is_inside_tree():
		return
	c.modulate.a = 0.25
	var t := c.create_tween()
	t.tween_property(c, "modulate:a", 0.8, 0.05)
	t.tween_property(c, "modulate:a", 0.4, 0.05)
	t.tween_property(c, "modulate:a", 1.0, 0.12)
