class_name DeepEcho
extends Prop
## A worn brass mouthpiece where the keeper called across the cistern. The vault
## answers from farther and farther off. In the end something answers first.

const REPLIES: Array[Vector3] = [Vector3(0, 1.2, 6), Vector3(12, 1.6, 10), Vector3(-6, 2, 20), Vector3(16, 2, 24)]

var calls := 0
var _busy := false


func _ready() -> void:
	remember()
	lathe([Vector2(0.03, 0), Vector2(0.035, 0.08), Vector2(0.06, 0.2), Vector2(0.13, 0.3), Vector2(0.125, 0.3), Vector2(0.05, 0.2), Vector2(0.02, 0.08)] as Array[Vector2], Vector3(0, 1.42, 0.05), "#8a7547 r0.36 m0.75").rotation.x = PI / 2.0
	tube([Vector3(0, 0, 0.03), Vector3(0, 1.42, 0.03), Vector3(0, 1.42, 0.1)] as Array[Vector3], 0.022, "#8a7547 r0.36 m0.75")
	box(Vector3(0.34, 0.13, 0.012), Vector3(0, 1.72, 0.01), "#2b2a27 r0.6")
	words("CALL OUT\nWAIT FOR IT", 0.045, Vector3(0, 1.72, 0.018), Color("d8c48c"), "serif_bold")
	handle("Call out", Vector3(0.4, 0.5, 0.4), Vector3(0, 1.45, 0.2), _on_used)


func _on_used(_player: Player) -> void:
	if _busy:
		return
	_busy = true
	calls += 1
	fact("deep_echo")
	DeepWaters.of(self).note("echo", calls)
	if calls % 4 == 0: # It has learned the call.
		sound("deep_call", REPLIES[3], -12.0, 0.84)
		await _wait(2.2)
		if is_inside_tree():
			Captions.say(self, "You hadn't called yet.")
	else:
		sound("deep_call", Vector3(0, 1.4, 0.4), -3.0)
		for i: int in REPLIES.size():
			await _wait(0.8 + i * 0.25)
			if not is_inside_tree():
				return
			sound("deep_call", REPLIES[i], -9.0 - i * 4.0, 1.0 - 0.012 * i)
		if calls == 3:
			await _wait(1.6)
			if is_inside_tree():
				sound("deep_call", REPLIES[3], -20.0, 1.12)
				Captions.say(self, "Four echoes. And then a fifth, a little higher.")
	await _wait(1.0)
	_busy = false


func _wait(seconds: float) -> void:
	var tween := create_tween()
	tween.tween_interval(seconds)
	await tween.finished


func capture() -> Dictionary:
	return {"calls": calls}


func restore(state: Dictionary) -> void:
	calls = int(state.calls)
