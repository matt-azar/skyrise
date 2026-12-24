class_name LullKitchenFryingPan
extends LullKitchenPan
## The small pan, for eggs, hash and fried tomatoes, one kind at a time.

const SECONDS := 16.0

## {} or {"id": "eggs", "count": 2, "done": 0.4} or {"id": "hash", "things": [...], "done": 0.4, "tossed": 1}
var holds := {}

var _node: Node3D
var _eggs: Array[MeshInstance3D] = []
var _shown := ""
var _handle: Interactable
var _sizzle: AudioStreamPlayer3D
var _smoke: CPUParticles3D


func _build() -> void:
	warms_in = 6.0
	show_mesh("frying_pan", func() -> Mesh: return PenthouseLarder.gather([
		[PenthouseLarder.turned([Vector2(0, 0), Vector2(0.095, 0), Vector2(0.105, 0.006), Vector2(0.122, 0.036), Vector2(0.125, 0.039), Vector2(0.118, 0.039), Vector2(0.1, 0.007), Vector2(0, 0.004)], LullKitchenFood.IRON, 30), Vector3.ZERO],
		[PenthouseLarder.turned([Vector2(0, 0.0045), Vector2(0.094, 0.0045)], "#3a2c18 r0.08 m0.3", 24), Vector3.ZERO],
		[PenthouseLarder.bent([Vector3(0.05, 0.032, 0.105), Vector3(0.075, 0.046, 0.16), Vector3(0.095, 0.052, 0.22)], 0.009, LullKitchenFood.IRON, 9), Vector3.ZERO]]))
	_handle = range_.handle("", Vector3(0.23, 0.08, 0.23), Vector3(0, 0.045, 0), _use, self)
	_sizzle = range_.loop("loop_sizzle", position, -12.0, 9.0)
	_smoke = LullKitchenRange.wisp(self, Vector3(0, 0.05, 0), 0.05, 7, Color(0.46, 0.43, 0.4))


func refresh(held: Held) -> void:
	if held != null and held.id == &"egg":
		_handle.prompt = "Crack the egg"
	elif held != null and held.id == &"lull_chopped":
		_handle.prompt = "Tip it in"
	elif holds.is_empty():
		_handle.prompt = "Look in the pan"
	elif float(holds.done) < 0.55:
		_handle.prompt = "Shake the pan"
	else:
		_handle.prompt = "Slide it onto the plate" if held is LullKitchenPlate else "Lift it out"


func _use(player: Player) -> void:
	var held := Hands.of(player).item
	if held != null and held.id == &"egg":
		if not holds.is_empty() and holds.id != "eggs":
			Captions.say(self, "One thing at a time. That pan is small.")
			return
		if int(holds.get("count", 0)) >= 3:
			Captions.say(self, "Three is what it holds.")
			return
		holds = {"id": "eggs", "count": int(holds.get("count", 0)) + 1, "done": float(holds.get("done", 0.0)) * 0.6}
		Hands.of(player).discard()
		noise("jazz_kitchen_egg", -8.0)
	elif held != null and held.id == &"lull_chopped":
		if not holds.is_empty():
			Captions.say(self, "It’s full. Finish what’s in it.")
			return
		var things: Array = held.data.things
		holds = {"id": "tomato" if things == ["tomato"] else "hash", "things": things, "done": 0.0}
		Hands.of(player).discard()
		noise("hotel_splash", -22.0, 1.6)
	elif holds.is_empty():
		Captions.say(self, "Clean, and black as a piano lid. An egg would do well in it.")
		return
	elif float(holds.done) < 0.55:
		if not range_.lit[LullKitchenRange.FRYING]:
			Captions.say(self, "It would help to light the ring.")
		_toss()
	else:
		var times := int(holds.get("count", 2 if holds.id == "tomato" else 1))
		for i: int in times:
			var food := {"id": holds.id, "done": holds.done, "things": holds.get("things", [])}
			if Hands.of(player).item is LullKitchenPlate or i == 0:
				if not LullKitchenFood.serve(player, food):
					break
			else: # On a fork, one at a time.
				break
			if holds.id != "hash" and i < times - 1:
				holds["count"] = times - i - 1
			else:
				holds = {}
		noise("jazz_kitchen_fork", -10.0)
	_shown = ""
	_show()
	range_.wake()


func _toss() -> void:
	noise("jazz_kitchen_iron", -18.0, 1.3)
	var hop := create_tween()
	hop.tween_property(self, "rotation:x", 0.12, 0.08)
	hop.tween_property(self, "rotation:x", -0.05, 0.08)
	hop.tween_property(self, "rotation:x", 0.0, 0.08)


func _cook(delta: float, _lit: bool) -> void:
	var cooking := not holds.is_empty() and heat > 0.4
	if cooking:
		holds.done = minf(float(holds.done) + delta * heat / SECONDS, 2.0)
		_show()
	set_loudness(_sizzle, clampf(1.2 - float(holds.done) * 0.5, 0.25, 1.0) if cooking else 0.0, -12.0)
	_smoke.emitting = cooking and float(holds.done) > 1.5


func _show() -> void:
	if holds.is_empty():
		if _node != null:
			_node.queue_free()
			_node = null
			_eggs.clear()
		return
	var step := 0.0 if holds.id == "eggs" else snappedf(float(holds.done), 0.1)
	var key := "%s %d %.1f" % [holds.id, int(holds.get("count", 0)), step]
	if key != _shown or _node == null:
		_shown = key
		if _node != null:
			_node.queue_free()
		_eggs.clear()
		_node = Node3D.new()
		_node.position.y = 0.006
		add_child(_node)
		if holds.id == "eggs":
			var many := int(holds.count)
			for i: int in many:
				var one := Node3D.new()
				one.position = Vector3(cos(i * TAU / many), 0, sin(i * TAU / many)) * (0.045 if many > 1 else 0.0) + Vector3.UP * 0.001 * i
				_node.add_child(one)
				_eggs.append_array(PenthouseLarder.egg_in_pan(one))
		elif holds.id == "tomato":
			for i: int in 3:
				LullKitchenFood.tomato(_node, step, Vector3(cos(i * 2.1), 0, sin(i * 2.1)) * 0.05)
		else:
			LullKitchenFood.hash_heap(_node, step, holds.things as Array, Vector3.ZERO, 0.065)
		Blocks.light_from_probes(_node)
	for piece: MeshInstance3D in _eggs:
		PenthouseLarder.color_egg(piece, float(holds.done))


func state() -> Dictionary:
	return holds.duplicate(true)


func set_state(was: Dictionary) -> void:
	holds = was.duplicate(true)
	_shown = ""
	_show()
