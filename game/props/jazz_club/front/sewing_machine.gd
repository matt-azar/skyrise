class_name LullFrontSewingMachine
extends Prop
## A treadle sewing machine. Hold the treadle down and steer: four seams make a pocket
## handkerchief. The still parts are the prop's boxes. +Z is where the sewer sits.

const NEEDLE := Vector3(-0.09, 0.79, 0.0)
const SIDE := 0.24 # Metres of seam on each side of the square.
const STITCHES := 40 # On each side.
const SPEED := 11.0 # Stitches a second.
const STRAY := 0.011
const THREADS: Array[Array] = [["coral", "#d9694f r0.8"], ["navy", "#22305c r0.8"], ["copper", "#b8683f r0.8"], ["green", "#50694a r0.8"], ["black", "#17161a r0.8"]]
const PRAISE: Array[String] = ["Straight as a ruler. Nobody will believe you made it.", "A good plain hem. It would pass in church.", "It wanders, but it gets there.", "A handkerchief with opinions."]

var thread := 0
var stitches := 0
var made := 0
var stray := 0.0

var _station: PropStation
var _cloth: Node3D
var _seams: MultiMesh
var _needle: Node3D
var _wheel: Node3D
var _treadle: Node3D
var _spool: MeshInstance3D
var _hum: AudioStreamPlayer3D
var _fed := 0.0
var _drift := 0.0
var _clock := 0.0
var _total := 0.0
var _busy := false


func _ready() -> void:
	remember()
	_cloth = pivot(NEEDLE + Vector3(0, -0.012, 0))
	box(Vector3(SIDE + 0.04, 0.0015, SIDE + 0.04), Vector3.ZERO, "#efe8d8 r0.95", _cloth)
	_seams = MultiMesh.new()
	_seams.transform_format = MultiMesh.TRANSFORM_3D
	_seams.mesh = Blocks.box_mesh(Vector3(0.0016, 0.0012, SIDE / STITCHES * 0.72), "#ffffff r0.8")
	_seams.instance_count = STITCHES * 4
	_seams.visible_instance_count = 0
	var seams := MultiMeshInstance3D.new()
	seams.multimesh = _seams
	seams.name = "Seams"
	_cloth.add_child(seams)
	_needle = pivot(NEEDLE + Vector3(0, 0.035, 0))
	cylinder(0.0015, 0.05, Vector3(0, 0, 0), LullFront.NICKEL, _needle)
	cylinder(0.004, 0.03, Vector3(0, 0.035, 0), LullFront.NICKEL, _needle)
	_spool = cylinder(0.016, 0.036, Vector3(0.05, 1.052, -0.02), THREADS[0][1])
	for end: float in [-1.0, 1.0]:
		cylinder(0.019, 0.005, Vector3(0.05, 1.052 + end * 0.02, -0.02), "#c8a878 r0.8")
	_wheel = pivot(Vector3(0.262, 0.925, -0.02))
	var rim := part(Shapes.lathe(PackedVector2Array([Vector2(0.05, -0.008), Vector2(0.066, -0.01), Vector2(0.068, 0.0), Vector2(0.066, 0.01), Vector2(0.05, 0.008), Vector2(0.05, -0.008)]), Blocks.material(LullFront.NICKEL)), Vector3.ZERO, _wheel)
	rim.rotation.z = PI / 2.0
	for i: int in 5:
		tube([Vector3.ZERO, Vector3(0, cos(TAU * i / 5.0), sin(TAU * i / 5.0)) * 0.055], 0.005, LullFront.BLACK, _wheel)
	_treadle = pivot(Vector3(0, 0.12, 0.02))
	rounded(Vector3(0.36, 0.014, 0.24), 0.005, Vector3.ZERO, LullFront.IRON, _treadle)
	for i: int in 6:
		box(Vector3(0.32, 0.006, 0.012), Vector3(0, 0.009, -0.09 + i * 0.036), "#3c3a3a r0.4 m0.6", _treadle)
	_hum = loop("loop_jazz_front_treadle", Vector3(0, 0.7, 0), -6.0, 10.0)
	_station = station("Sew a handkerchief", "", Vector3(0.84, 0.4, 0.44), Vector3(0, 0.92, 0.02), Vector3(-0.09, 1.2, 0.36), NEEDLE + Vector3(0, 0, 0.02))
	_station.field_of_view = 58.0
	_station.pressed.connect(_pressed)
	_station.began.connect(func() -> void:
		set_process(true)
		_say())
	_station.finished.connect(func() -> void:
		_hum.stop()
		set_process(false))
	set_process(false)
	_show()


func neatness() -> float:
	return clampf(1.0 - _total / maxi(stitches, 1) / STRAY, 0.0, 1.0)


func _pressed(event: InputEvent) -> void:
	if stitches == 0 and (event.is_action_pressed(&"left") or event.is_action_pressed(&"right")):
		thread = wrapi(thread + (1 if event.is_action_pressed(&"right") else -1), 0, THREADS.size())
		sound("click", Vector3(0.05, 1.05, 0), -14.0, 1.4)
		_show()
		_say()


func _say() -> void:
	if stitches == 0:
		_station.say_hint("[A] [D]  %s thread      hold [Space]  Work the treadle" % String(THREADS[thread][0]).capitalize())
	else:
		_station.say_hint("hold [Space]  Sew      [A] [D]  Keep to the line")


func _process(delta: float) -> void:
	var sewing := _station.is_held() and not _busy
	if sewing != _hum.playing:
		_hum.playing = sewing
	if not sewing:
		return
	if stitches == 0 and _fed == 0.0:
		_say()
		_station.say_hint("hold [Space]  Sew      [A] [D]  Keep to the line")
	_clock += delta
	_wheel.rotation.x -= delta * SPEED * 2.2
	_treadle.rotation.x = sin(_clock * SPEED * 1.4) * 0.16
	_needle.position.y = NEEDLE.y + 0.035 + absf(sin(_clock * SPEED * PI)) * 0.014 - 0.012
	# The cloth pulls to one side, then the other.
	_drift += (sin(_clock * 0.9 + made) + sin(_clock * 2.3) * 0.6) * 0.0052 * delta
	_drift -= _station.stick().x * 0.017 * delta
	stray = clampf(_drift, -STRAY, STRAY)
	_drift = stray
	_fed += delta * SPEED
	while _fed >= 1.0 and stitches < STITCHES * 4:
		_fed -= 1.0
		_place(stitches, stray)
		_total += absf(stray)
		stitches += 1
		if stitches % STITCHES == 0:
			_turn()
			break
	_lie(minf(stitches + _fed, STITCHES * 4 - 0.01))


## One stitch, given from the middle of the square.
func _place(i: int, off: float) -> void:
	var side := floori(float(i) / STITCHES)
	var along := (float(i % STITCHES) + 0.5) / STITCHES * SIDE - SIDE / 2.0
	var turn := Basis(Vector3.UP, side * PI / 2.0)
	_seams.set_instance_transform(i, Transform3D(turn, turn * Vector3(SIDE / 2.0 + off, 0.0014, along)))
	_seams.visible_instance_count = i + 1


## Puts the cloth so that the next stitch is under the needle.
func _lie(at: float) -> void:
	var side := mini(floori(at / STITCHES), 3)
	var along := (at - side * STITCHES) / STITCHES * SIDE - SIDE / 2.0
	var turn := Basis(Vector3.UP, side * PI / 2.0)
	var back := turn.inverse()
	_cloth.transform = Transform3D(back, NEEDLE + Vector3(0, -0.012, 0) - Vector3(SIDE / 2.0 + stray, 0, along))


func _turn() -> void:
	_busy = true
	_fed = 0.0
	if stitches >= STITCHES * 4:
		_finish()
		return
	_drift *= 0.3
	stray = _drift
	var from := _cloth.transform
	_lie(stitches)
	var to := _cloth.transform
	_cloth.transform = from
	sound("jazz_front_fold", NEEDLE, -14.0, 1.4)
	var tween := create_tween()
	tween.tween_method(func(part_way: float) -> void: _cloth.transform = from.interpolate_with(to, part_way), 0.0, 1.0, 0.45).set_trans(Tween.TRANS_SINE)
	tween.tween_callback(func() -> void: _busy = false)


func _finish() -> void:
	_hum.stop()
	var clean := neatness()
	made += 1
	sound("jazz_front_snip", NEEDLE, -6.0, 1.3)
	await get_tree().create_timer(0.6, false).timeout
	if not is_inside_tree():
		return
	var player := _station.player if _station.in_use() else get_tree().get_first_node_in_group(&"player") as Player
	_station.leave()
	var held := _handkerchief(clean)
	stitches = 0
	_total = 0.0
	stray = 0.0
	_drift = 0.0
	_busy = false
	_show()
	if player != null:
		Hands.of(player).take(held)
		Captions.say(self, PRAISE[0 if clean > 0.82 else 1 if clean > 0.6 else 2 if clean > 0.35 else 3], 5.0)
	fact("jazz_front_handkerchief")


func _handkerchief(clean: float) -> Held:
	var held := Held.new(&"jazz_handkerchief", "Pocket handkerchief", Vector3(0.12, 0.012, 0.12))
	for i: int in 3: # Three points, as in a breast pocket.
		var flat := part(Shapes.prism(PackedVector2Array([Vector2(-0.05, 0), Vector2(0.05, 0), Vector2(0.045, 0.07), Vector2(0.0, 0.115 + i * 0.008), Vector2(-0.045, 0.07)]), 0.0018, Blocks.material("#efe8d8 r0.95")), Vector3((i - 1) * 0.022, 0.004 + i * 0.002, 0.05), held)
		flat.rotation = Vector3(-PI / 2.0, (i - 1) * -0.24, 0)
		var wobble := (1.0 - clean) * 0.004
		tube([Vector3(-0.042, 0.066, 0.0013), Vector3(-0.02 + wobble, 0.088, 0.0013), Vector3(0.0, 0.106 + i * 0.008 - wobble, 0.0013), Vector3(0.02, 0.088 + wobble, 0.0013), Vector3(0.042, 0.066, 0.0013)], 0.0011, THREADS[thread][1], flat)
	held.data = {"neat": clean, "thread": thread}
	held.verb = "Wave"
	held.pose = Transform3D(Basis.from_euler(Vector3(1.0, 0.25, 0)), Vector3(0.17, -0.2, -0.42))
	held.mass = 0.01
	held.on_use = func(player: Player) -> void:
		Sounds.play(player, "jazz_front_fold", Vector3(0, 1.4, 0), -14.0, 1.6)
		var tween := held.create_tween().set_trans(Tween.TRANS_SINE)
		for angle: float in [0.5, -0.5, 0.35, 0.0]:
			tween.tween_property(held, "rotation:z", angle, 0.16)
	return held


func _show() -> void:
	var paint: String = THREADS[thread][1]
	(_spool.mesh as CylinderMesh).material = Blocks.material(paint)
	(_cloth.get_node(^"Seams") as MultiMeshInstance3D).material_override = Blocks.material(paint)
	_seams.visible_instance_count = stitches
	_lie(stitches)


func capture() -> Dictionary:
	var off: Array[float] = []
	for i: int in stitches: # How far each stitch strayed.
		var turn := Basis(Vector3.UP, floori(float(i) / STITCHES) * PI / 2.0)
		off.append(snappedf((turn.inverse() * _seams.get_instance_transform(i).origin).x - SIDE / 2.0, 0.0001))
	return {"thread": thread, "made": made, "seams": off}


func restore(state: Dictionary) -> void:
	thread = clampi(int(state.get("thread", 0)), 0, THREADS.size() - 1)
	made = int(state.get("made", 0))
	stitches = 0
	_total = 0.0
	for off: Variant in state.get("seams", []):
		if stitches < STITCHES * 4 - 1:
			_place(stitches, float(off))
			_total += absf(float(off))
			stitches += 1
	_show()
