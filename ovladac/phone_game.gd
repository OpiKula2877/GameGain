class_name PhoneGame
extends VBoxContainer
## Základ obrazovky minihry na telefonu. Potomek postaví prvky v _build() a obnoví je v _update(view).

## Vstup do logiky minihry, tedy data pro handle_input().
signal input(data: Dictionary)

## Číslo hráče na tomhle telefonu. Platí od prvního pohledu.
var me := 0

var _seen := {}
var _head: Label
var _sub: Label
var _score: ScoreStrip


func _init() -> void:
	add_theme_constant_override("separation", 14)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	_head = Ui.heading("", 38)
	_head.custom_minimum_size.y = 52
	_sub = Ui.label("", 20, Ui.MUTED)
	_sub.custom_minimum_size.y = 30
	_frame()
	_build()


## Rozvržení nadpisu, na výšku je prostě nahoře.
func _frame() -> void:
	add_child(_head)
	add_child(_sub)


func _build() -> void:
	pass


func _update(_view: Dictionary) -> void:
	pass


func show_view(view: Dictionary) -> void:
	me = view.get("me", 0)
	_update(view)


## Přidá pod nadpis stav zápasu. Plní ho say_rounds().
func add_score() -> void:
	_score = ScoreStrip.new()
	_sub.add_sibling(_score)


func color() -> Color:
	return Ui.PLAYER[me]


## Nadpis a řádek pod ním. Víc textu se na telefonu nečte, hráč kouká na PC.
func say(text: String, below := "", tint := Ui.GOLD) -> void:
	if _head.text != text:
		_head.text = text
	_head.add_theme_color_override("font_color", tint)
	if _sub.text != below:
		_sub.text = below


## Jednorázový vstup, třeba volba nebo klepnutí. Odpověď z PC přijde hned.
func send(data: Dictionary) -> void:
	input.emit(data)


## Průběžný vstup z joysticku, posuvníku, náklonu a tahu. Pohled počká na pravidelné odeslání.
func send_live(data: Dictionary) -> void:
	data.live = true
	input.emit(data)


## Změnil se údaj od minulého pohledu? Po návratu telefonu je první pohled vždycky beze změny.
func news(key: String, value: Variant) -> bool:
	var fresh: bool = _seen.has(key) and _seen[key] != value
	_seen[key] = value.duplicate(true) if value is Array or value is Dictionary else value
	return fresh


func show_score(view: Dictionary) -> void:
	if _score:
		_score.show_score(me, view.scores, view.need)


## Nadpis a skóre pro hry postavené na Rounds: odpočet, povel a výsledek kola z pohledu hráče.
func say_rounds(view: Dictionary, go: String, below := "") -> void:
	show_score(view)
	if view.phase == "konec" or (view.phase == "ukaz" and view.rounds == 1):
		var lead: int = signi(view.scores[me] - view.scores[1 - me])
		say(["Prohra", "Remíza", "Výhra!"][lead + 1], ["Příště to dopadne jinak. Asi.", "Nikdo nic, všichni stejně.", "Nech si to podepsat."][lead + 1],
				[Ui.ROSE, Ui.GOLD, Ui.LEAF][lead + 1])
		return
	match view.phase:
		"pripravit":
			say(str(ceili(view.ready_in)), "Připravit…", Ui.CREAM)
		"hra":
			say(go, below, color())
		_:
			if view.last == -1:
				say("Nikdo", "Bod si nechává barák.", Ui.MUTED)
			elif view.last == me:
				say("Bod!", "Soupeř to vidí jinak.", Ui.LEAF)
			else:
				say("Au.", "To se vstřebá.", Ui.ROSE)
