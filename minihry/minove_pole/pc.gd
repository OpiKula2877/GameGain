extends PcScreen

var _title: Label
var _boards: Array[Control] = []
var _scores: Array[Label] = []
var _view := {}


func _init() -> void:
	super(1100.0, 0.75)
	_title = Ui.label("", 40, Ui.GOLD)
	column.add_child(_title)
	var row := Ui.row(80)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_child(row)
	for p in 2:
		var col := Ui.column(10)
		var score := Ui.label("", 34, Ui.PLAYER[p])
		col.add_child(score)
		_scores.append(score)
		var board := Control.new()
		board.custom_minimum_size = Vector2(400, 400)
		board.draw.connect(_draw_board.bind(board, p))
		col.add_child(board)
		_boards.append(board)
		row.add_child(col)


func show_view(view: Dictionary) -> void:
	_view = view
	match view.phase:
		"kladeni":
			_title.text = "Schovávají se miny… %d" % ceili(view.left)
		"hledani":
			_title.text = "Kdo má víc bodů, než má strachu? %d" % ceili(view.left)
		_:
			_title.text = "Tady byly zakopané"
	for p in 2:
		if view.phase == "kladeni":
			_scores[p].text = "miny %d/3" % view.placed[p]
		else:
			_scores[p].text = "BUM! 0" if view.hit[p] >= 0 else "%d bodů%s" % [view.scores[p],
					" (stačí)" if view.done[p] and view.phase == "hledani" else ""]
		_boards[p].queue_redraw()


## Na desce hráče je vidět, co odkryl v soupeřově poli.
func _draw_board(board: Control, p: int) -> void:
	if _view.is_empty():
		return
	var opened: Array = _view.get("opened_%d" % p, [])
	var mines: Array = _view.get("mines_%d" % (1 - p), [])
	for i in 16:
		var rect := Rect2(i % 4 * 100 + 5, i / 4 * 100 + 5, 90, 90)
		var color := Ui.PLUM.lightened(0.1)
		if opened.has(i):
			color = Ui.LEAF
		if _view.hit[p] == i:
			color = Ui.ROSE
		board.draw_style_box(Ui.box(color, 14), rect)
		if mines.has(i):
			board.draw_circle(rect.get_center(), 24, Ui.NIGHT)
			board.draw_line(rect.get_center(), rect.get_center() + Vector2(22, -28), Ui.EMBER, 6.0)
