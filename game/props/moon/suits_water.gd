class_name MoonSuitsWater
extends MoonSuitsWorks
## Three columns of water on its way round again, and a tap where it is clean.

const COLUMNS: Array[Array] = [[-0.66, "YESTERDAY", "#8a6f38 r0.1 a0.72"], [-0.26, "TODAY", "#b9b07a r0.1 a0.6"], [0.14, "TOMORROW", "#dfeae2 r0.05 a0.42"]]
const SPOUT := Vector3(0.62, 1.28, 0.27)
const FALL := 0.47
const BUBBLES := 5

var running := false

var _bubbles: MultiMeshInstance3D
var _stream: MeshInstance3D
var _knob: Node3D
var _tap: Interactable
var _hiss: AudioStreamPlayer3D
var _drip: AudioStreamPlayer3D
var _time := 0.0
var _moving := 1.0


func _ready() -> void:
	for column: Array in COLUMNS:
		cylinder(0.108, 0.94, Vector3(column[0], 1.33, 0.24), column[2])
		tape(column[1], 0.024, Vector3(column[0], 0.80, 0.393))
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = Shapes.sphere(Vector3.ONE, Blocks.material("#f4f8f2 r0.05 a0.55"), 10)
	many.instance_count = BUBBLES * 3
	_bubbles = MultiMeshInstance3D.new()
	_bubbles.multimesh = many
	_bubbles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_bubbles.visibility_range_end = 10.0
	add_child(_bubbles)
	tube([Vector3(0.62, 1.30, 0.12), Vector3(0.62, 1.33, 0.18), Vector3(0.62, 1.33, 0.25), Vector3(0.62, 1.28, 0.27)], 0.013, "chrome")
	_knob = pivot(Vector3(0.62, 1.37, 0.16))
	cylinder(0.008, 0.05, Vector3(0, 0.0, 0), STEEL, _knob)
	rounded(Vector3(0.09, 0.018, 0.02), 0.006, Vector3(0, 0.028, 0), ORANGE, _knob)
	_stream = cylinder(0.006, FALL, SPOUT + Vector3(0, -FALL / 2.0, 0), "#e2efea r0.05 a0.55")
	_stream.hide()
	_tap = handle("Turn on the tap", Vector3(0.2, 0.3, 0.24), Vector3(0.62, 1.34, 0.22), _use)
	for i: int in 3:
		_paper_cup(self, Vector3(0.84, 1.14 + 0.02 * i, 0.12))
	handle("Take a cup", Vector3(0.14, 0.5, 0.16), Vector3(0.85, 1.32, 0.13), func(player: Player) -> void: _take(player))
	for i: int in 3: # The cabinet's drawers
		handle("Open the drawer", Vector3(0.5, 0.5, 0.06), Vector3(-0.58 + 0.58 * i, 0.38, 0.53), func(_player: Player) -> void:
			sound("drawer_open", Vector3(-0.58 + 0.58 * i, 0.4, 0.5), -10.0)
			Captions.say(self, ["Filters. New.", "Filters. Not new.", "A very small sailboat."][i]))
	_hiss = loop("loop_moon_suits_tap", SPOUT, -12.0, 9.0)
	_drip = loop("loop_moon_suits_drip", Vector3(-0.2, 1.3, 0.3), -20.0, 7.0)
	join()


static func _paper_cup(parent: Node3D, at: Vector3) -> void:
	var node := MeshInstance3D.new()
	node.mesh = Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.024, 0), Vector2(0.036, 0.088), Vector2(0.038, 0.09), Vector2(0.034, 0.088), Vector2(0.022, 0.004), Vector2(0, 0.004)]), Blocks.material("#f3efe2 r0.8"), 20)
	node.position = at
	parent.add_child(node)


func _take(player: Player) -> void:
	var cup := Held.new(&"cup", "Paper cup", Vector3(0.076, 0.09, 0.076))
	cup.data = {"water": 0.0}
	_paper_cup(cup, Vector3.ZERO)
	var water := MeshInstance3D.new()
	water.name = "Water"
	water.mesh = Blocks.cylinder_mesh(Vector3(0.062, 0.002, 0.062), "#cfe0d8 r0.05 a0.8")
	water.position.y = 0.074
	water.hide()
	cup.add_child(water)
	cup.on_use = func(by: Player) -> void:
		if float(cup.data.water) <= 0.0:
			Captions.say(by, "Empty. The tap is right there.")
			return
		cup.data.water = 0.0
		water.hide()
		cup.verb = ""
		Hands.of(by).describe()
		Sounds.play(by, "moon_suits_sip", Vector3(0, 1.5, 0), -8.0)
		Captions.say(by, "Cold, with a little of the pipe in it.")
	sound("moon_suits_cup", Vector3(0.84, 1.2, 0.15), -10.0)
	Hands.of(player).take(cup)


func _use(player: Player) -> void:
	var held := Hands.carried(self)
	if held == null or not held.data.has("water"):
		_run(not running)
		return
	_run(true)
	await get_tree().create_timer(1.5, false).timeout
	if not is_inside_tree():
		return
	_run(false)
	if is_instance_valid(held) and Hands.carried(self) == held:
		held.data["water"] = 1.0
		held.data["filled"] = true
		var water := held.get_node_or_null(^"Water") as Node3D
		if water != null:
			water.show()
			held.verb = "Drink"
		Hands.of(player).describe()


func _run(on: bool) -> void:
	running = on
	_stream.visible = on
	_tap.prompt = "Turn off the tap" if on else "Turn on the tap"
	turn_to(_knob, "rotation:y", PI / 2.0 if on else 0.0, 0.2)
	if on:
		_hiss.play()
	else:
		_hiss.stop()


func _process(delta: float) -> void:
	if not is_near():
		if _drip.playing:
			_drip.stop()
			if running:
				_run(false)
		return
	_moving = move_toward(_moving, 1.0 if is_live(MoonSuitsBoard.WATER) else 0.0, delta / 3.0)
	if _moving > 0.5 and not _drip.playing:
		_drip.play()
	elif _moving <= 0.5 and _drip.playing:
		_drip.stop()
	if not running:
		var held := Hands.carried(self)
		_tap.prompt = "Fill the cup" if held != null and held.data.has("water") else "Turn on the tap"
	if _moving <= 0.0:
		return
	_time += delta * _moving
	for i: int in BUBBLES * 3: # Large, slow and in no hurry, as bubbles are here.
		var column: Array = COLUMNS[i / BUBBLES]
		var part_way := fposmod(_time * (0.09 + 0.013 * (i % 4)) + i * 0.37, 1.0)
		var size := (0.022 + 0.016 * (i * 7 % 5) / 4.0) * minf(part_way * 6.0 + 0.3, 1.0)
		var at := Vector3(float(column[0]) + 0.045 * sin(_time * 0.8 + i * 2.1), 0.88 + 0.90 * part_way, 0.24 + 0.045 * cos(_time * 0.7 + i))
		var squash := 1.0 + 0.16 * sin(_time * 5.0 + i)
		_bubbles.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(size * squash, size / squash, size * squash)), at))
