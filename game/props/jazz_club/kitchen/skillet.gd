class_name LullKitchenSkillet
extends LullKitchenPan
## Two inches of hot fat in black iron, and up to three pieces of chicken. The side that is
## down cooks faster. It roars while the chicken is wet and goes quiet when it is done.

const SECONDS := 15.0
const UPPER := 0.3
const SPOTS: Array[Vector3] = [Vector3(-0.058, 0, 0.03), Vector3(0.05, 0, 0.056), Vector3(0.02, 0, -0.062)]
const FAT := 0.034

## For each spot, {} or {"kind": "dark", "sides": [a, b], "over": false}.
var pieces: Array[Dictionary] = [{}, {}, {}]

var _drawn: Array[Node3D] = [null, null, null]
var _shown: Array[String] = ["", "", ""]
var _bubbles: Array[MeshInstance3D] = []
var _handles: Array[Interactable] = []
var _fat: MeshInstance3D
var _wet: AudioStreamPlayer3D
var _dry: AudioStreamPlayer3D
var _steam: CPUParticles3D
var _smoke: CPUParticles3D
var _time := 0.0
var _said_so := false


func _build() -> void:
	warms_in = 12.0
	cools_in = 70.0
	show_mesh("skillet", func() -> Mesh: return PenthouseLarder.gather([
		[PenthouseLarder.turned([Vector2(0, 0), Vector2(0.125, 0), Vector2(0.136, 0.008), Vector2(0.15, 0.062), Vector2(0.154, 0.066), Vector2(0.145, 0.066), Vector2(0.13, 0.01), Vector2(0, 0.006)], LullKitchenFood.IRON, 32), Vector3.ZERO],
		[PenthouseLarder.bent([Vector3(0.1, 0.056, 0.1), Vector3(0.135, 0.062, 0.135), Vector3(0.175, 0.066, 0.175)], 0.0105, LullKitchenFood.IRON, 9), Vector3.ZERO],
		[PenthouseLarder.orb(Vector3(0.03, 0.02, 0.03), LullKitchenFood.IRON, 12), Vector3(0.178, 0.066, 0.178)]]))
	_fat = show_mesh("fat", func() -> Mesh: return PenthouseLarder.disc(0.138, 0.002, "#c08a2c r0.03 a0.72"), Vector3(0, FAT, 0))
	for i: int in 3:
		var foam := show_mesh("foam", func() -> Mesh:
			var parts: Array = []
			for k: int in 34:
				var way := Vector3(cos(k * 2.4) * 0.056, 0, sin(k * 2.4) * 0.046) * (0.72 + 0.4 * absf(sin(k * 5.1)))
				parts.append([PenthouseLarder.orb(Vector3.ONE * (0.005 + 0.007 * absf(sin(k * 3.3))), "#f6e6b4 r0.08 a0.8", 6), way])
			return PenthouseLarder.gather(parts), SPOTS[i] + Vector3.UP * (FAT + 0.001))
		foam.hide()
		_bubbles.append(foam)
		_handles.append(range_.handle("", Vector3(0.105, 0.07, 0.105), SPOTS[i] + Vector3.UP * 0.055, _use.bind(i), self))
	show_mesh("spoon", func() -> Mesh: return PenthouseLarder.gather([
		[PenthouseLarder.bent([Vector3(-0.13, 0.072, -0.1), Vector3(-0.2, 0.088, -0.02), Vector3(-0.235, 0.1, 0.04)], 0.006, LullKitchenFood.WOOD, 8), Vector3.ZERO],
		[PenthouseLarder.orb(Vector3(0.05, 0.014, 0.038), LullKitchenFood.WOOD, 12), PenthouseLarder.tilted(Vector3(0, 0.8, -0.2), Vector3(-0.118, 0.066, -0.115))]]))
	range_.handle("Try the fat with the spoon", Vector3(0.09, 0.08, 0.13), Vector3(-0.2, 0.09, -0.02), _test, self)
	_wet = range_.loop("loop_jazz_kitchen_fry_wet", position + Vector3.UP * 0.1, -8.0, 12.0)
	_dry = range_.loop("loop_jazz_kitchen_fry_dry", position + Vector3.UP * 0.1, -6.0, 10.0)
	_steam = LullKitchenRange.wisp(self, Vector3(0, 0.08, 0), 0.09, 16)
	_smoke = LullKitchenRange.wisp(self, Vector3(0, 0.08, 0), 0.06, 8, Color(0.46, 0.43, 0.4))
	_show()


func done(i: int) -> float:
	return 0.0 if pieces[i].is_empty() else (float(pieces[i].sides[0]) + float(pieces[i].sides[1])) / 2.0


func _down(i: int) -> int:
	return 1 if pieces[i].over else 0


func refresh(held: Held) -> void:
	for i: int in 3:
		if pieces[i].is_empty():
			_handles[i].prompt = "Lay it in the fat" if held != null and held.id == &"lull_raw_chicken" else "Look in the skillet"
		else:
			_handles[i].prompt = "Lift it out" if _is_ready(i) else "Turn it over"


## Both sides have been down, or as good as.
func _is_ready(i: int) -> bool:
	return minf(float(pieces[i].sides[0]), float(pieces[i].sides[1])) >= 0.62


func _use(player: Player, i: int) -> void:
	var hands := Hands.of(player)
	if pieces[i].is_empty():
		if Hands.has(self, "lull_raw_chicken"):
			if float(hands.item.data.get("coat", 0.0)) < 0.9:
				Captions.say(self, "The chicken needs flour on both sides first. The tray is on the table.")
			elif heat < 0.6:
				Captions.say(self, "The fat is not hot enough yet.")
			else:
				pieces[i] = {"kind": hands.item.data.kind, "sides": [0.02, 0.02], "over": false}
				hands.discard()
				noise("hotel_splash", -20.0, 1.5)
				_said_so = false
				_show()
		else:
			Captions.say(self, "The fat is two inches deep. %s" % ("It is hot." if heat > 0.6 else "It is cold." if heat < 0.1 else "It is getting warm."))
	elif _is_ready(i):
		var over: bool = pieces[i].over
		var food := {"id": "chicken", "kind": pieces[i].kind, "done": done(i), "top": pieces[i].sides[0 if over else 1], "under": pieces[i].sides[1 if over else 0]}
		if LullKitchenFood.serve(player, food):
			pieces[i] = {}
			noise("jazz_kitchen_fork", -8.0)
			_show()
			if float(food.done) > 1.65:
				Captions.say(self, "The chicken is burnt.")
			elif float(food.done) > 0.7:
				Captions.say(self, "The chicken is golden and has stopped sizzling.")
	elif float(pieces[i].sides[_down(i)]) < 0.45:
		Captions.say(self, "The chicken sticks to the pan. It needs longer.")
	else:
		_flip(i)
	range_.wake()


func _flip(i: int) -> void:
	pieces[i].over = not pieces[i].over
	noise("hotel_splash", -22.0, 1.8)
	var node := _drawn[i]
	node.set_meta(&"busy", true)
	var hop := create_tween()
	hop.tween_property(node, "position:y", 0.09, 0.14).set_ease(Tween.EASE_OUT)
	hop.parallel().tween_property(node, "rotation:z", node.rotation.z + PI, 0.28)
	hop.tween_property(node, "position:y", 0.022, 0.14).set_ease(Tween.EASE_IN)
	hop.tween_callback(func() -> void:
		if is_instance_valid(node):
			node.remove_meta(&"busy")
		_show())


func _test(_player: Player) -> void:
	noise("jazz_kitchen_fork", -16.0, 0.6)
	if heat > 0.6:
		noise("hotel_splash", -26.0, 2.0)
		Captions.say(self, "Bubbles run up the spoon. The fat is ready.")
	else:
		Captions.say(self, "There are a few bubbles. The fat needs another minute." if heat > 0.25 else "Nothing happens. The fat is cold.")


func _cook(delta: float, lit: bool) -> void:
	_time += delta
	var wet := 0.0
	var dry := 0.0
	var worst := 0.0
	for i: int in 3:
		var foam := 0.0
		if not pieces[i].is_empty() and heat > 0.45:
			var down := _down(i)
			var sides: Array = pieces[i].sides
			sides[down] = minf(float(sides[down]) + delta * heat / SECONDS, 2.0)
			sides[1 - down] = minf(float(sides[1 - down]) + delta * heat / SECONDS * UPPER, 2.0)
			foam = clampf(1.15 - done(i), 0.12, 1.0)
			wet += foam * foam * 0.6
			dry = maxf(dry, clampf(done(i) * 1.2 - 0.3, 0.0, 1.0))
			worst = maxf(worst, done(i))
			if done(i) > 0.92 and not _said_so:
				_said_so = true
				Captions.say(self, "The sizzling has died down.")
			_draw(i)
		_bubbles[i].visible = foam > 0.0
		if foam > 0.0:
			_bubbles[i].scale = Vector3.ONE * (0.55 + 0.5 * foam) * Vector3(1, 1.0 + 0.5 * sin(_time * 31.0 + i), 1)
			_bubbles[i].rotation.y = 0.12 * sin(_time * 17.0 + i * 2.0)
	if heat > 0.5 and pieces.all(func(piece: Dictionary) -> bool: return piece.is_empty()):
		dry = 0.12
	_fat.position.y = FAT + 0.0006 * sin(_time * 9.0) * heat
	set_loudness(_wet, minf(wet, 1.0), -8.0)
	set_loudness(_dry, dry, -6.0)
	_steam.emitting = wet > 0.1 and lit
	_steam.color.a = clampf(0.3 + wet, 0.0, 1.0)
	_smoke.emitting = worst > 1.5 and heat > 0.5


func _draw(i: int) -> void:
	var top: float = pieces[i].sides[0 if pieces[i].over else 1]
	var key := "%s %.1f" % [pieces[i].kind, snappedf(maxf(top, 0.06), 0.1)]
	if key == _shown[i] or (_drawn[i] != null and _drawn[i].has_meta(&"busy")):
		return
	_shown[i] = key
	if _drawn[i] != null:
		_drawn[i].queue_free()
	_drawn[i] = LullKitchenFood.chicken(self, pieces[i].kind, maxf(top, 0.06), 1.0, SPOTS[i] + Vector3.UP * 0.022)
	_drawn[i].rotation.y = 0.5 + i * 2.1
	Blocks.light_from_probes(_drawn[i])


func _show() -> void:
	for i: int in 3:
		if pieces[i].is_empty():
			if _drawn[i] != null:
				_drawn[i].queue_free()
				_drawn[i] = null
			_shown[i] = ""
			_bubbles[i].hide()
		else:
			_shown[i] = ""
			_draw(i)


func state() -> Dictionary:
	return {"pieces": pieces.duplicate(true)}


func set_state(was: Dictionary) -> void:
	var list: Array = was.get("pieces", [])
	for i: int in mini(list.size(), 3):
		pieces[i] = (list[i] as Dictionary).duplicate(true)
	_show()
