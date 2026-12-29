class_name BagShelf
extends TouchControl
## Tři tašky vedle sebe, ve stejném pořadí jako na PC. Klepnutí ohlásí číslo tašky.

signal tapped(bag: int)

const KINDS: Array[String] = ["kufr", "batoh", "taska"]
const SPACE := 10.0

## Čí tašky to jsou, podle toho mají cedulku.
var owner_id := 0: set = _set_owner
## Obrázek zboží a taška, ve které leží, −1 nikde.
var goods_picture := "": set = _set_goods_picture
var goods := -1: set = _set_goods
## Na kterou tašku ukazuje ruka.
var hand := -1: set = _set_hand
## Zvolená taška a barva jejího rámečku.
var picked := -1: set = _set_picked
var picked_color := Ui.GOLD: set = _set_picked_color

var _bags: Array[Texture2D] = []
var _finger_picture: Texture2D
var _goods_texture: Texture2D
var _under := -1


func _init() -> void:
	super()
	custom_minimum_size = Vector2(300, 150)
	_load_bags()


func cell(bag: int) -> Rect2:
	var wide := (size.x - SPACE * 2.0) / 3.0
	return Rect2(bag * (wide + SPACE), 0, wide, size.y)


func _began(at: Vector2) -> void:
	for i in 3:
		if cell(i).grow(SPACE / 2.0).has_point(at):
			_under = i
			buzz(20)
			tapped.emit(i)
			return


func _ended(_at: Vector2, _lost: bool) -> void:
	_under = -1


func _draw() -> void:
	for i in 3:
		var r := cell(i)
		if i == _under:
			r = r.grow(-4.0)
		var chosen := i == picked
		var edge := picked_color if chosen else Color(Ui.PLAYER[owner_id], 0.75 if enabled else 0.3)
		_plate(r, Ui.PLUM.lerp(edge, 0.28 if chosen else 0.08), edge, 20, 6 if chosen else 3)
		var side := minf(r.size.x - 12.0, r.size.y * 0.62)
		var middle := Vector2(r.get_center().x, r.end.y - side / 2.0 - maxf(10.0, (r.size.y - side) * 0.2))
		var dim := enabled or chosen or i == goods or i == hand
		_picture(_bags[i], middle, side, 1.0 if dim else 0.45)
		if i == goods:
			_picture(_goods_texture, middle + Vector2(0, side * 0.12), side * 0.78, 1.0)
		if i == hand:
			_picture(_finger_picture, Vector2(middle.x, maxf(r.position.y + side * 0.3, middle.y - side * 0.68)), side * 0.66, 1.0)


func _picture(texture: Texture2D, middle: Vector2, side: float, alpha: float) -> void:
	if texture:
		draw_texture_rect(texture, Rect2(middle - Vector2.ONE * side / 2.0, Vector2.ONE * side), false, Color(1, 1, 1, alpha))


func _load_bags() -> void:
	_bags.assign(KINDS.map(func(kind: String) -> Texture2D: return picture_of("vec_pas_%s_%d" % [kind, owner_id])))
	_finger_picture = picture_of("vec_pas_ruka_%d" % owner_id)
	queue_redraw()


func _set_owner(value: int) -> void:
	if owner_id != value:
		owner_id = value
		_load_bags()


func _set_goods_picture(value: String) -> void:
	if goods_picture != value:
		goods_picture = value
		_goods_texture = picture_of(value)
		queue_redraw()


func _set_goods(value: int) -> void:
	if goods != value:
		goods = value
		queue_redraw()


func _set_hand(value: int) -> void:
	if hand != value:
		hand = value
		queue_redraw()


func _set_picked(value: int) -> void:
	if picked != value:
		picked = value
		queue_redraw()


func _set_picked_color(value: Color) -> void:
	if picked_color != value:
		picked_color = value
		queue_redraw()
