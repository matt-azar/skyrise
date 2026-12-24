extends PenthouseRoom
## The bathtub: a tap that fills it, a plug that empties it, bubbles, a duck, and
## room for one. The prop's seat is inside. The head end is at -Z.

## Whoever runs hot water joins this group, and the mirrors mist up.
const HOT := &"penthouse_hot_water"
const FLOOR := 0.14
const FULL := 0.5
const FILL_SECONDS := 26.0
const DRAIN_SECONDS := 13.0
const LONG := 2.05 # How much longer than wide it is.
## Inside radius at some heights.
const INSIDE: Array[Vector2] = [Vector2(0.29, 0.14), Vector2(0.35, 0.22), Vector2(0.378, 0.38), Vector2(0.392, 0.52)]
const SPOUT := Vector3(0.36, 0.86, 0.0)

var level := 0.0 # 0 to 1.
var bubbles := 0.0
var running := false
var plugged := true

var _water: MeshInstance3D
var _foam: Node3D
var _duck: Node3D
var _stream: MeshInstance3D
var _steam: CPUParticles3D
var _pour: AudioStreamPlayer3D
var _tap: Interactable
var _plug: Interactable
var _chain: Node3D
var _wheel: Node3D
var _sat := false
var _time := 0.0
var _dozing := false


func _ready() -> void:
	remember()
	var skin := "#ded8c8 r0.12"
	var stretch := Vector2(1.0, LONG)
	part(Shapes.lathe(PackedVector2Array([Vector2(0.30, 0.05), Vector2(0.365, 0.12), Vector2(0.4, 0.26), Vector2(0.418, 0.44), Vector2(0.425, 0.55), Vector2(0.45, 0.572), Vector2(0.455, 0.59), Vector2(0.445, 0.605), Vector2(0.42, 0.61), Vector2(0.4, 0.6),
			Vector2(0.392, 0.52), Vector2(0.378, 0.38), Vector2(0.35, 0.22), Vector2(0.29, 0.14), Vector2(0.0, 0.135)]), Blocks.material(skin), 48, stretch), Vector3.ZERO)
	for band: Vector2 in [Vector2(0.427, 0.5), Vector2(0.424, 0.47)]:
		part(Shapes.lathe(PackedVector2Array([Vector2(band.x - 0.01, band.y), Vector2(band.x, band.y), Vector2(band.x, band.y + 0.012), Vector2(band.x - 0.01, band.y + 0.012)]), Blocks.material("pent_brass"), 48, stretch), Vector3.ZERO)
	_water = part(Shapes.lathe(PackedVector2Array([Vector2(1.0, 0.0), Vector2(0.5, 0.0), Vector2(0.0, 0.0)]), null, 40), Vector3.ZERO)
	var wet := ShaderMaterial.new()
	wet.shader = load("res://game/props/penthouse/bedroom_water.gdshader") as Shader
	_water.material_override = wet
	_foam = pivot(Vector3.ZERO)
	var random := RandomNumberGenerator.new()
	random.seed = 4
	for i: int in 190:
		var angle := random.randf() * TAU
		var far := pow(random.randf(), 0.4) * 0.33
		var large := random.randf_range(0.03, 0.075)
		part(Shapes.sphere(Vector3(large, large * 0.6, large) * 1.6, Blocks.material("#f2f0ea r0.35"), 8), Vector3(sin(angle) * far, random.randf_range(-0.01, 0.018), cos(angle) * far * LONG), _foam)
	merge_parts(_foam)
	_duck = pivot(Vector3(0.1, FLOOR, 0.15))
	var toy := (load("res://art/models/rubber_duck_toy/rubber_duck_toy.gltf") as PackedScene).instantiate() as Node3D
	toy.scale = Vector3.ONE * 0.34
	toy.rotation.y = 2.4
	_duck.add_child(toy)
	Blocks.light_from_probes(_duck)
	handle("Squeeze the duck", Vector3(0.13, 0.13, 0.13), Vector3(0, 0.055, 0), _squeeze, _duck)
	# The tap stands on the floor beside the tub.
	_wheel = pivot(Vector3(0.68, 0.8, 0.0))
	for i: int in 4:
		var spoke := rounded(Vector3(0.1, 0.014, 0.014), 0.006, Vector3.ZERO, "pent_brass", _wheel)
		spoke.rotation.x = PI / 4.0 * i
		spoke.rotation.y = PI / 2.0
	merge_parts(_wheel)
	_tap = handle("", Vector3(0.2, 0.34, 0.2), Vector3(0.6, 0.86, 0), func(_player: Player) -> void:
		sound(S + "tap", _wheel.position, -8.0)
		create_tween().tween_property(_wheel, "rotation:x", _wheel.rotation.x + (-2.0 if running else 2.0), 0.35)
		_run(not running))
	_stream = cylinder(0.013, 1.0, Vector3.ZERO, "#d8ecf0 r0.05 a0.5")
	_pour = loop("loop_" + S + "bath", Vector3(0.3, 0.4, 0), -6.0, 14.0)
	_steam = mist(Vector3(0, 0.62, 0), Color(0.86, 0.88, 0.86, 0.13), 16, Vector3(0.28, 0.02, 0.6), 0.14, 3.6, 0.42)
	_chain = pivot(Vector3(0, 0.6, 0.86))
	ball(0.014, Vector3.ZERO, "pent_brass", _chain)
	tube([Vector3(0, 0, 0), Vector3(0, -0.03, -0.045), Vector3(0, -0.2, -0.08)], 0.003, "pent_brass", _chain)
	merge_parts(_chain)
	_plug = handle("", Vector3(0.09, 0.09, 0.09), _chain.position + Vector3(0, 0.015, 0), func(_player: Player) -> void:
		plugged = not plugged
		sound("click", _chain.position, -10.0)
		if not plugged and level > 0.05:
			sound(S + "drain", Vector3(0, 0.2, 0.5), -4.0)
		_show())
	handle("Pour in the bubble bath", Vector3(0.1, 0.17, 0.1), Vector3(-0.17, 0.72, 0.6), _add_bubbles)
	var seat := get_node_or_null(^"Seat1") as Seat
	if seat != null:
		seat.prompt = "Get in the bath"
		seat.used.connect(func(_player: Player) -> void:
			if level > 0.3:
				Captions.say(self, "Exactly warm enough." if not _sat else "The water makes room.")
				_sat = true
				_time = 0.0
			else:
				Captions.say(self, "Dry, and surprisingly comfortable."))
	_show()


func more() -> Variant:
	return [level, bubbles, plugged]


func restore_more(state: Variant) -> void:
	var saved := state as Array
	level = float(saved[0])
	bubbles = float(saved[1])
	plugged = bool(saved[2])
	_show()


func _run(now: bool) -> void:
	running = now
	if now:
		add_to_group(HOT)
		_pour.play()
	else:
		remove_from_group(HOT)
		_pour.stop()
	_show()


func _process(delta: float) -> void:
	var before := level
	if running:
		level = minf(level + delta / FILL_SECONDS, 1.0)
		_pour.pitch_scale = 0.8 + level * 0.45
	if not plugged:
		level = maxf(level - delta / DRAIN_SECONDS, 0.0)
	if level <= 0.0:
		bubbles = 0.0
	if running and plugged and level >= 1.0: # An old house with good manners.
		sound(S + "tap", _wheel.position, -10.0, 0.9)
		_run(false)
		Captions.say(self, "The tap turns itself off at the line.")
	if before != level:
		_show()
	_time += delta
	if level > 0.02 and near(9.0):
		var bob := sin(_time * 1.7) * 0.006
		_duck.position = Vector3(0.12 + sin(_time * 0.23) * 0.07, _surface() - 0.012 + bob, 0.12 + cos(_time * 0.17) * 0.14)
		_duck.rotation = Vector3(sin(_time * 1.3) * 0.06, _time * 0.09, cos(_time * 1.6) * 0.07)
	if not running and (plugged or level <= 0.0) and not near(9.0):
		set_process(false)
		_steam.emitting = false
		_wake_later()


## Looks in now and then while nobody is here, instead of every frame.
func _wake_later() -> void:
	if _dozing:
		return
	_dozing = true
	while await pause(0.5):
		if near(9.0):
			_dozing = false
			set_process(true)
			_show()
			return


func _surface() -> float:
	return lerpf(FLOOR, FULL, level)


func _show() -> void:
	if level > 0.0 or running:
		set_process(true)
	_tap.prompt = "Turn off the tap" if running else "Run a hot bath"
	_plug.prompt = "Pull the plug" if plugged else "Put in the plug"
	_chain.rotation.x = 0.0 if plugged else -0.7
	var at := _surface()
	var wide := INSIDE[-1].x
	for i: int in INSIDE.size() - 1:
		if at <= INSIDE[i + 1].y:
			wide = remap(at, INSIDE[i].y, INSIDE[i + 1].y, INSIDE[i].x, INSIDE[i + 1].x)
			break
	_water.visible = level > 0.005
	_water.position.y = at
	_water.scale = Vector3(wide, 1.0, wide * LONG)
	(_water.material_override as ShaderMaterial).set_shader_parameter(&"stir", 3.0 if running or not plugged else 1.0)
	_foam.visible = bubbles > 0.01 and level > 0.05
	_foam.position.y = at
	_foam.scale = Vector3(1, 0.4 + bubbles, 1) * Vector3(wide / 0.392, 1, wide / 0.392)
	_steam.emitting = level > 0.15
	_steam.position.y = at + 0.12
	_stream.visible = running
	if running:
		var low := maxf(at, FLOOR)
		_stream.position = Vector3(SPOUT.x - 0.05, (SPOUT.y + low) / 2.0, 0)
		_stream.scale.y = SPOUT.y - low
	if level <= 0.02:
		_duck.position = Vector3(0.1, FLOOR, 0.15)
		_duck.rotation = Vector3(0, 0, 0)


func _add_bubbles(_player: Player) -> void:
	if level < 0.08:
		Captions.say(self, "It could use some water first.")
		return
	sound("slurp", Vector3(-0.2, 0.6, 0.4), -14.0, 0.7)
	if bubbles >= 1.0:
		Captions.say(self, "That is as many bubbles as there are.")
		return
	var from := bubbles
	create_tween().tween_method(func(now: float) -> void:
		bubbles = now
		_show(), from, minf(from + 0.5, 1.0), 2.5)


func _squeeze(_player: Player) -> void:
	sound(S + "duck", _duck.position, -8.0, randf_range(0.94, 1.08))
	var toy := _duck.get_child(0) as Node3D
	var tween := create_tween()
	tween.tween_property(toy, "scale", Vector3(0.38, 0.25, 0.38), 0.08)
	tween.tween_property(toy, "scale", Vector3.ONE * 0.34, 0.25).set_trans(Tween.TRANS_BACK)
