class_name HauntedBathTub
extends HauntedNursery
## A claw-foot tub. Run it hot and the room steams up. When it is full, small wet
## footprints come to it, one after another, and none go away. The taps are at
## -Z, and the prop's seat is inside.

const GROUP := &"haunted_steam"
const FLOOR := 0.2
const FULL := 0.52
const FILL_SECONDS := 28.0
const DRAIN_SECONDS := 14.0
const LONG := 2.05
const INSIDE: Array[Vector2] = [Vector2(0.29, 0.2), Vector2(0.35, 0.28), Vector2(0.378, 0.42), Vector2(0.392, 0.56)]
const SPOUT := Vector3(0, 0.78, -0.6)

## Where the footprints come from, in plan coordinates, by way of these points.
@export var walk: Array = [[-13.4, 4.7], [-13.9, 2.6], [-15.6, 1.4], [-17.75, 0.7]]

var level := 0.0
var running := false
var plugged := true

var _water: MeshInstance3D
var _stream: MeshInstance3D
var _steam: CPUParticles3D
var _pour: AudioStreamPlayer3D
var _tap: Interactable
var _plug: Interactable
var _chain: Node3D
var _wheels: Array[Node3D] = []
var _prints: Array[MeshInstance3D] = []
var _walked := false
var _dozing := false


func _ready() -> void:
	remember()
	_cast_iron()
	_water = part(HauntedShapes.lathe(PackedVector2Array([Vector2(1.0, 0.0), Vector2(0.5, 0.0), Vector2(0.0, 0.0)]), null, 40), Vector3.ZERO)
	var wet := ShaderMaterial.new()
	wet.shader = load("res://game/props/penthouse/bedroom_water.gdshader") as Shader
	_water.material_override = wet
	_tap = handle("", Vector3(0.42, 0.24, 0.2), SPOUT + Vector3(0, 0.02, -0.12), func(_by: Player) -> void:
		for wheel: Node3D in _wheels:
			create_tween().tween_property(wheel, ^"rotation:y", wheel.rotation.y + (-2.0 if running else 2.0), 0.35)
		sound("hotel_tap_squeak", SPOUT, -10.0, 0.9)
		_run(not running))
	_stream = cylinder(0.012, 1.0, Vector3.ZERO, "#d8ecf0 r0.05 a0.5")
	_pour = loop("loop_penthouse_bedroom_bath", SPOUT, -6.0, 14.0)
	_steam = mist(Vector3(0, 0.7, 0), Color(0.86, 0.88, 0.86, 0.13), 16, Vector3(0.28, 0.02, 0.6), 0.14, 3.6, 0.42)
	_chain = pivot(Vector3(0.12, 0.62, -0.78))
	ball(0.012, Vector3.ZERO, "haunted_brass", _chain)
	tube([Vector3.ZERO, Vector3(0, -0.02, 0.05), Vector3(0, -0.2, 0.09)], 0.0028, "haunted_brass", _chain)
	fuse(_chain)
	_plug = handle("", Vector3(0.09, 0.09, 0.09), _chain.position + Vector3(0.0, 0.01, 0), func(_by: Player) -> void:
		plugged = not plugged
		sound("hotel_plug", _chain.position, -8.0)
		if not plugged and level > 0.05:
			sound("hotel_drain", Vector3(0, 0.2, -0.5), -4.0)
			_dry()
		_show())
	_make_prints()
	var seat := get_node_or_null(^"Seat1") as Seat
	if seat != null:
		seat.prompt = "Get in the tub"
		seat.used.connect(func(_by: Player) -> void:
			say("Something small moves its feet to make room." if level > 0.4 else "Cold iron, all the way along."))
	_show()


func more() -> Variant:
	return [level, plugged]


func restore_more(saved: Variant) -> void:
	level = float(saved[0])
	plugged = bool(saved[1])
	_walked = level > 0.6
	_show()


func _run(now: bool) -> void:
	running = now
	if now:
		add_to_group(GROUP)
		_pour.play()
		var there := house()
		if there != null:
			there.tell(&"bath")
	else:
		remove_from_group(GROUP)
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
			_walked = false
	if running and plugged and level >= 1.0:
		sound("hotel_tap_squeak", SPOUT, -8.0, 0.8)
		_run(false)
		say("The taps turn themselves off.")
	if level > 0.6 and not running and plugged and not _walked:
		_walked = true
		_come()
	if before != level:
		_show()
	if not running and (plugged or level <= 0.0) and away() > 9.0:
		set_process(false)
		_steam.emitting = false
		_wake_later()


func _wake_later() -> void:
	if _dozing:
		return
	_dozing = true
	while await pause(0.6):
		if away() < 9.0:
			_dozing = false
			set_process(true)
			_show()
			return


## Somebody barefoot comes from the nursery, slowly, and gets in.
func _come() -> void:
	if not await pause(5.0):
		return
	for i: int in _prints.size():
		if not plugged:
			return
		_prints[i].show()
		_prints[i].transparency = 0.25
		sound(N + "foot", _prints[i].position, -10.0, 1.0 + 0.06 * (i % 2))
		if not await pause(0.62):
			return
	sound("hotel_slosh", Vector3(0, 0.5, 0), -4.0, 1.2)
	var stirred := _water.material_override as ShaderMaterial
	stirred.set_shader_parameter(&"stir", 5.0)
	if await pause(4.0):
		stirred.set_shader_parameter(&"stir", 1.0)


func _dry() -> void:
	for foot: MeshInstance3D in _prints:
		if foot.visible:
			var tween := create_tween()
			tween.tween_property(foot, ^"transparency", 1.0, 12.0)
			tween.tween_callback(foot.hide)


func _make_prints() -> void:
	var wet := StandardMaterial3D.new()
	wet.albedo_texture = load(PICTURES + "foot.png") as Texture2D
	wet.albedo_color = Color(0.1, 0.12, 0.12, 0.75)
	wet.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wet.roughness = 0.03
	wet.metallic_specular = 0.9
	var quad := QuadMesh.new()
	quad.size = Vector2(0.075, 0.15)
	quad.material = wet
	var side := 1.0
	var spare := 0.0
	for i: int in walk.size() - 1:
		var from := Vector3(walk[i][0], 0, walk[i][1])
		var to := Vector3(walk[i + 1][0], 0, walk[i + 1][1])
		var way := (to - from).normalized()
		var at := spare
		while at < from.distance_to(to):
			var spot := from + way * at + way.cross(Vector3.UP) * 0.055 * side
			var foot := part(quad, Vector3.ZERO)
			var inside := transform.affine_inverse() * Transform3D(Basis(Vector3.UP, atan2(-way.x, -way.z)) * Basis(Vector3.RIGHT, -PI / 2.0), Vector3(spot.x, position.y + 0.006, spot.z))
			foot.transform = inside
			foot.scale.x *= side
			foot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			foot.hide()
			_prints.append(foot)
			side = -side
			at += 0.34
		spare = at - from.distance_to(to)


func _show() -> void:
	if level > 0.0 or running:
		set_process(true)
	_tap.prompt = "Turn off the taps" if running else "Run a hot bath"
	_plug.prompt = "Pull the plug" if plugged else "Put in the plug"
	_chain.rotation.x = 0.0 if plugged else 0.7
	var at := lerpf(FLOOR, FULL, level)
	var wide := INSIDE[-1].x
	for i: int in INSIDE.size() - 1:
		if at <= INSIDE[i + 1].y:
			wide = remap(at, INSIDE[i].y, INSIDE[i + 1].y, INSIDE[i].x, INSIDE[i + 1].x)
			break
	_water.visible = level > 0.005
	_water.position.y = at
	_water.scale = Vector3(wide, 1.0, wide * LONG)
	(_water.material_override as ShaderMaterial).set_shader_parameter(&"stir", 3.0 if running or not plugged else 1.0)
	_steam.emitting = level > 0.15
	_steam.position.y = at + 0.15
	_stream.visible = running
	if running:
		var low := maxf(at, FLOOR)
		_stream.position = Vector3(SPOUT.x, (SPOUT.y + low) / 2.0 - 0.02, SPOUT.z + 0.035)
		_stream.scale.y = SPOUT.y - low


func _cast_iron() -> void:
	var root := pivot(Vector3.ZERO)
	var stretch := Vector2(1.0, LONG)
	part(HauntedShapes.lathe(PackedVector2Array([Vector2(0.24, 0.13), Vector2(0.32, 0.17), Vector2(0.385, 0.28), Vector2(0.41, 0.46), Vector2(0.418, 0.58)]), Blocks.material("#3b2430 r0.35"), 48, stretch), Vector3.ZERO, root)
	part(HauntedShapes.lathe(PackedVector2Array([Vector2(0.418, 0.58), Vector2(0.45, 0.595), Vector2(0.462, 0.615), Vector2(0.455, 0.638), Vector2(0.43, 0.645), Vector2(0.405, 0.635),
			Vector2(0.392, 0.56), Vector2(0.378, 0.42), Vector2(0.35, 0.28), Vector2(0.29, 0.2), Vector2(0.0, 0.195)]), Blocks.material("#ddd9cc r0.12"), 48, stretch), Vector3.ZERO, root)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			# A paw on a ball.
			var from := Vector3(x * 0.24, 0.23, z * 0.52)
			part(loft([from, Vector3(x * 0.31, 0.15, z * 0.58), Vector3(x * 0.3, 0.08, z * 0.6), Vector3(x * 0.32, 0.045, z * 0.62)], [Vector2(0.055, 0.03), Vector2(0.036, 0.026), Vector2(0.026, 0.024), Vector2(0.036, 0.03)], Blocks.material("haunted_brass"), 12), Vector3.ZERO, root)
			ball(0.032, Vector3(x * 0.325, 0.032, z * 0.625), "haunted_brass", root)
			for claw: int in 3:
				part(loft([Vector3(x * 0.32, 0.055, z * 0.62), Vector3(x * (0.35 + 0.004 * claw), 0.04, z * (0.61 + 0.02 * claw)), Vector3(x * (0.352 + 0.004 * claw), 0.012, z * (0.61 + 0.022 * claw))], [Vector2(0.012, 0.012), Vector2(0.01, 0.01), Vector2(0.004, 0.004)], Blocks.material("haunted_brass"), 8), Vector3.ZERO, root)
	# Taps on two tall pipes, with a gooseneck.
	for side: float in [-1.0, 1.0]:
		tube([Vector3(side * 0.13, 0, -1.02), Vector3(side * 0.13, 0.74, -1.02), Vector3(side * 0.12, 0.8, -0.96), Vector3(side * 0.05, 0.81, -0.86)], 0.013, "haunted_brass", root)
		lathe([Vector2(0.03, 0), Vector2(0.03, 0.008), Vector2(0.014, 0.012)], Vector3(side * 0.13, 0, -1.02), "haunted_brass", root)
		var wheel := pivot(SPOUT + Vector3(side * 0.13, 0.08, -0.34))
		for i: int in 2:
			rounded(Vector3(0.075, 0.011, 0.012), 0.005, Vector3.ZERO, "haunted_brass", wheel).rotation.y = i * PI / 2.0
		cylinder(0.013, 0.008, Vector3(0, 0.006, 0), "#e8e4d8 r0.2", wheel)
		tube([Vector3(0, -0.06, 0), Vector3.ZERO], 0.009, "haunted_brass", wheel)
		fuse(wheel)
		var letter := words("HOT" if side < 0.0 else "HOT", 0.008, wheel.position + Vector3(0, 0.011, 0), Color("6a1a1a"), "serif_bold")
		letter.rotation.x = -PI / 2.0
		_wheels.append(wheel)
	tube([Vector3(0, 0.8, -0.95), Vector3(0, 0.88, -0.9), Vector3(0, 0.91, -0.78), Vector3(0, 0.88, -0.64), Vector3(0, 0.78, -0.565)], 0.017, "haunted_brass", root)
	fuse(root)
