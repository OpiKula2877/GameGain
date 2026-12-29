extends PhoneGame
## Paseka se stejným rozložením jako na PC. Klepá se rovnou na houby.

const Logic := preload("res://minihry/houby/logic.gd")

var _patches: Array[MushroomPatch] = []


func _build() -> void:
	var grid := GridContainer.new()
	grid.columns = 4
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	add_child(grid)
	for cell in Logic.CELLS:
		var patch := MushroomPatch.new()
		patch.picked.connect(func() -> void: send({cell = cell}))
		grid.add_child(patch)
		_patches.append(patch)


func _update(view: Dictionary) -> void:
	var here := {}
	for m: Dictionary in view.mushrooms:
		here[m.cell] = m
	for cell in Logic.CELLS:
		var patch := _patches[cell]
		patch.enabled = view.phase == "hra"
		var m: Dictionary = here.get(cell, {})
		patch.kind = "" if m.is_empty() else ("hrib" if m.good else "muchomurka")
		patch.up = 0.0 if m.is_empty() else clampf(minf(m.age / 0.12, (1.0 - m.age) / 0.14), 0.0, 1.0)
	if news("picked", [view.picked, view.basket]) and not view.picked.is_empty() and not view.picked.good:
		TouchControl.buzz(320)
	match view.phase:
		"priprava":
			say("Připravit…", "Hnědé brát, červené nechat.", Ui.CREAM)
		"hra":
			say("V košíku %d" % view.basket, "Hnědé brát, červené nechat.", color())
		_:
			say(["Nic", "1 hvězda", "2 hvězdy", "3 hvězdy!"][view.points], "V košíku zbylo: %d" % view.basket, Ui.LEAF if view.points > 0 else Ui.ROSE)
