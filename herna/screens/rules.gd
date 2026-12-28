class_name RulesScreen
extends PcScreen
## Pravidla minihry a sázka. Čeká na potvrzení z obou telefonů.

var _ready_row: Label


func _init(info: Dictionary, stake: String) -> void:
	super(960.0, 0.88)
	column.add_child(Ui.label({rozstrel = "ROZSTŘEL", aktivita = "AKTIVITA"}.get(stake, "RVAČKA"), 24, Ui.MUTED))
	column.add_child(Ui.label(info.title, 64, Ui.LEAF))
	column.add_child(Ui.label({duel = "Proti sobě", coop = "Spolu", solo = "Jen pro jednoho"}[info.kind], 24,
			Ui.ROSE if info.kind == "duel" else Ui.PLAYER[1]))
	column.add_child(Ui.panel(Ui.label(info.rules, 28)))
	column.add_child(Ui.label("Hraje se: " + Stake.NAMES[stake], 32, Ui.GOLD))
	_ready_row = Ui.label("", 24, Ui.MUTED)
	column.add_child(_ready_row)


func set_waiting(names: Array) -> void:
	_ready_row.text = "Potvrďte na telefonu: " + ", ".join(names)
