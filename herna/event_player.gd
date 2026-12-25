class_name EventPlayer
extends Node
## Přehrává události hry jednu po druhé. Zaseknutou animaci po čase přeskočí.

signal finished

## Druh události -> funkce, na kterou se počká.
var handlers := {}
var limit := 6.0
var limits := {"finale": 60.0}
var busy := false

var _queue: Array[Dictionary] = []


func play(events: Array[Dictionary]) -> void:
	_queue.append_array(events)
	if not busy:
		busy = true
		_run()


func _run() -> void:
	while not _queue.is_empty():
		var e: Dictionary = _queue.pop_front()
		if handlers.has(e.e):
			var state := {done = false}
			_call_handler(e, state)
			var end := Time.get_ticks_msec() + int(limits.get(e.e, limit) * 1000)
			while not state.done and Time.get_ticks_msec() < end:
				await get_tree().process_frame
	busy = false
	finished.emit()


func _call_handler(e: Dictionary, state: Dictionary) -> void:
	@warning_ignore("redundant_await")
	await handlers[e.e].call(e)
	state.done = true
