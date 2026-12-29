class_name PojistkyBox
extends TouchControl
## Skříň na telefonu elektrikáře: štítek a dráty, štítek a jističe, nebo čtyři tlačítka.
## Tah platí až zvednutím prstu na stejném místě, ujetý prst nic nepřestřihne.

signal acted(data: Dictionary)

const WIRES := {"cervena": Color("f0382f"), "modra": Color("2f7df5"), "zluta": Color("ffd022"), "zelena": Color("3fbf45"), "bila": Color("f8f5ee")}
const METAL := Color("4a5170")
const BACK := Color("2b3050")
const SHELL := Color("f0a02a")

var _box := {}
var _locked := false
var _burnt := false
var _done := false
var _switches: Array = [false, false, false, false]
var _cut := ""
var _under := -1
## Obrázky drží prvek sám. Bez odkazu by se uvolnily dřív, než se vykreslí.
var _textures := {}


func show_box(box: Dictionary, locked: bool, burnt: bool, done: bool) -> void:
	var fresh: bool = _box.is_empty() or _box.kind != box.kind
	if not fresh and box == _box and locked == _locked and burnt == _burnt and done == _done:
		return
	if fresh:
		_under = -1
		_cut = ""
		if box.has("switches"):
			_switches = box.switches.duplicate()
	if _burnt and not burnt:
		_cut = ""
	_box = box.duplicate(true)
	_locked = locked
	_burnt = burnt
	_done = done
	queue_redraw()


# --- Rozvržení ---

func _inner() -> Rect2:
	return Rect2(Vector2.ZERO, size).grow(-16.0)


func _sign_side() -> float:
	return minf(_inner().size.y * 0.3, 150.0)


## Dotykové plochy podle druhu modulu. U jističů je poslední potvrzení.
func spots() -> Array[Rect2]:
	var out: Array[Rect2] = []
	if _box.is_empty():
		return out
	var r := _inner()
	if _box.kind == "tlacitka":
		var side := minf((r.size.x - 30.0) / 2.0, (r.size.y - 30.0) / 2.0)
		var from := r.get_center() - Vector2.ONE * (side + 7.0)
		for i in 4:
			out.append(Rect2(from + Vector2(i % 2, i / 2) * (side + 14.0), Vector2.ONE * side))
		return out
	var top := r.position.y + _sign_side() + 18.0
	var confirm := 84.0 if _box.kind == "jistice" else 0.0
	var wide := r.size.x / 4.0
	for i in 4:
		out.append(Rect2(r.position.x + i * wide, top, wide, r.end.y - top - confirm))
	if confirm > 0.0:
		out.append(Rect2(r.position.x + 12.0, r.end.y - confirm + 10.0, r.size.x - 24.0, confirm - 18.0))
	return out


func _hit(at: Vector2) -> int:
	var all := spots()
	for i in all.size():
		if all[i].has_point(at):
			return i
	return -1


# --- Prst ---

func _began(at: Vector2) -> void:
	_under = -1 if _locked else _hit(at)


func _moved(at: Vector2) -> void:
	if _under >= 0 and _hit(at) != _under:
		_under = -1


func _ended(at: Vector2, lost: bool) -> void:
	var i := _under
	_under = -1
	if lost or _locked or i < 0 or _hit(at) != i:
		return
	buzz(25)
	match _box.kind:
		"draty":
			_cut = _box.wires[i]
			acted.emit({cut = _cut})
		"jistice":
			if i < 4:
				_switches[i] = not _switches[i]
			else:
				acted.emit({set = _switches.duplicate()})
		"tlacitka":
			acted.emit({press = _box.buttons[i]})


# --- Kreslení ---

func _draw() -> void:
	if _box.is_empty():
		return
	var edge := Ui.ROSE if _burnt else (Ui.LEAF if _done else SHELL)
	_plate(Rect2(Vector2(0, 5), size - Vector2(0, 5)), Color(0, 0, 0, 0.4), Color.TRANSPARENT, 24, 0)
	_plate(Rect2(Vector2.ZERO, size - Vector2(0, 5)), BACK.lerp(edge, 0.22 if _burnt or _done else 0.0), edge, 24, 9)
	for corner: Vector2 in [Vector2(22, 22), Vector2(size.x - 22, 22), Vector2(22, size.y - 27), Vector2(size.x - 22, size.y - 27)]:
		draw_circle(corner, 6.0, METAL.lightened(0.35), true, -1.0, true)
	var all := spots()
	if _box.kind == "tlacitka":
		for i in 4:
			_draw_button(all[i], _box.buttons[i], i == _under)
		return
	_draw_sign()
	for i in 4:
		if _box.kind == "draty":
			_draw_wire(all[i], _box.wires[i], i, i == _under)
		else:
			PojistkyBox.breaker(self, all[i].grow_individual(-10, -4, -10, -4), _switches[i])
	if _box.kind == "jistice":
		var r := all[4]
		var tint := Ui.LEAF if not _locked else Ui.MUTED.darkened(0.35)
		_plate(Rect2(r.position + Vector2(0, 5), r.size), tint.darkened(0.5), Color.TRANSPARENT, 20, 0)
		var down := Vector2(0, 4) if _under == 4 else Vector2.ZERO
		_plate(Rect2(r.position + down, r.size), tint, tint.lightened(0.25), 20, 3)
		_text(r.get_center() + down, "ZAPNOUT", 28, Ui.NIGHT)


func _draw_sign() -> void:
	var side := _sign_side()
	var r := Rect2(Vector2((size.x - side) / 2.0, 16.0), Vector2.ONE * side)
	_plate(r, Ui.CREAM, Color("d9c28e"), 16, 5)
	draw_texture_rect(_picture_of(_box.sign), r.grow(-side * 0.09), false)


func _draw_wire(r: Rect2, name: String, index: int, held: bool) -> void:
	var x := r.get_center().x
	var top := r.position.y + 16.0
	var bottom := r.end.y - 14.0
	var bend := (12.0 if index % 2 == 0 else -12.0)
	var line := PackedVector2Array()
	for k in 25:
		var t := k / 24.0
		line.append(Vector2(x + sin(t * TAU) * bend, lerpf(top, bottom, t)))
	var parts: Array[PackedVector2Array] = [line]
	if _cut == name:
		parts = [line.slice(0, 11), line.slice(14)]
	var thick := 26.0 if held else 20.0
	for part in parts:
		draw_polyline(part, Color(0, 0, 0, 0.45), thick + 8.0, true)
		draw_polyline(part, WIRES[name], thick, true)
		draw_polyline(part * Transform2D(0, Vector2(thick * 0.2, 0)), Color(1, 1, 1, 0.35), thick * 0.18, true)
	if parts.size() == 2:
		for end: Vector2 in [line[10], line[14]]:
			draw_circle(end, thick * 0.32, Color("e8a860"), true, -1.0, true)
	for y: float in [top, bottom]:
		_plate(Rect2(x - 25, y - 14, 50, 28), METAL.lightened(0.2), METAL.lightened(0.5), 8, 2)
		draw_circle(Vector2(x, y), 7.0, Color("ffcf6a"), true, -1.0, true)


func _draw_button(r: Rect2, name: String, held: bool) -> void:
	var on: bool = _box.pressed.has(name)
	var tint := Ui.LEAF if on else Ui.CREAM
	_plate(Rect2(r.position + Vector2(0, 7), r.size), tint.darkened(0.55), Color.TRANSPARENT, 24, 0)
	var top := Rect2(r.position + (Vector2(0, 6) if held or on else Vector2.ZERO), r.size)
	_plate(top, tint, tint.lightened(0.3), 24, 4)
	draw_texture_rect(_picture_of(name), top.grow(-r.size.x * 0.12), false)


func _picture_of(name: String) -> Texture2D:
	if not _textures.has(name):
		_textures[name] = TouchControl.picture_of(name)
	return _textures[name]


## Jistič: páčka nahoře svítí zeleně, dole je tmavá. Stejně ho kreslí i návod.
static func breaker(on: Control, r: Rect2, up: bool) -> void:
	var radius := int(minf(r.size.x, r.size.y) * 0.2)
	on.draw_style_box(Ui.box(Color("14122a"), radius, 0), r)
	var pad := r.size.x * 0.13
	var half := Rect2(r.position + Vector2(pad, pad), Vector2(r.size.x - pad * 2.0, r.size.y * 0.5 - pad))
	if not up:
		half.position.y = r.position.y + r.size.y * 0.5
	on.draw_style_box(Ui.box(Ui.LEAF if up else Color("8b86a8"), radius, 0), half)
	var middle := half.get_center()
	var w := half.size.x * 0.24
	var way := -1.0 if up else 1.0
	on.draw_colored_polygon(PackedVector2Array([middle + Vector2(0, w * way), middle + Vector2(w, -w * 0.7 * way), middle + Vector2(-w, -w * 0.7 * way)]), Color("14122a"))
