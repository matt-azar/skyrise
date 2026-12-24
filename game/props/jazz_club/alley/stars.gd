extends Prop
## Bulbs in the black ceiling, and the knife switch by the stage door that turns the sky off.

const WARM := "#ffe0ae g2.2"
const COLD := "#2c2a28 r0.3"
const ACROSS := Rect2(8.4, -14.6, 11.2, 8.2)
const BLOCK := Rect2(8, -15, 5.5, 3.6)

var on := true

var _bulbs: MultiMeshInstance3D
var _lever: Node3D
var _switch: Interactable


func _ready() -> void:
	remember()
	var sky := LullAlley.plan(self)
	var dice := RandomNumberGenerator.new()
	dice.seed = 1947
	var spots: Array[Transform3D] = []
	var wires: Array = []
	for row: int in 7:
		var z := ACROSS.position.y + 0.5 + row * 1.2
		var last := Vector3.INF
		for i: int in 11:
			var at := Vector3(ACROSS.position.x + 0.3 + i * 1.06 + dice.randf_range(-0.3, 0.3), 5.1, z + dice.randf_range(-0.42, 0.42))
			if BLOCK.has_point(Vector2(at.x, at.z)):
				last = Vector3.INF
				continue
			if last != Vector3.INF:
				var sag := (last + at) / 2.0 + Vector3(0, -0.02, 0)
				wires.append([Shapes.tube(PackedVector3Array([last + Vector3.UP * 0.05, sag + Vector3.UP * 0.05, at + Vector3.UP * 0.05]), 0.004, Blocks.material("#15161a r0.9"), 3), Transform3D.IDENTITY])
			last = at
			if dice.randf() < 0.14: # An empty socket.
				continue
			var size := 0.6 + dice.randf() ** 2 * 1.0
			spots.append(Transform3D(Basis.from_scale(Vector3.ONE * size), at))
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = Shapes.sphere(Vector3(0.045, 0.058, 0.045), Blocks.material(WARM), 8)
	many.instance_count = spots.size()
	for i: int in spots.size():
		many.set_instance_transform(i, spots[i])
	_bulbs = MultiMeshInstance3D.new()
	_bulbs.multimesh = many
	_bulbs.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sky.add_child(_bulbs)
	part(LullAlley.joined(wires), Vector3.ZERO, sky).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rounded(Vector3(0.13, 0.2, 0.02), 0.004, Vector3(0, 1.42, 0.012), "#2a2622 r0.4")
	box(Vector3(0.1, 0.05, 0.004), Vector3(0, 1.565, 0.012), "#e6dabd r0.6")
	words("STARS", 0.034, Vector3(0, 1.565, 0.0155), Color("2a2622"), "sign")
	tube([Vector3(0, 1.6, 0.02), Vector3(0, 5.15, 0.02)], 0.009, "#3b4245 r0.6 m0.3")
	for side: float in [-1.0, 1.0]:
		box(Vector3(0.014, 0.03, 0.02), Vector3(side * 0.028, 1.47, 0.03), "#c77a55 r0.3 m0.9")
	_lever = pivot(Vector3(0, 1.37, 0.03))
	for side: float in [-1.0, 1.0]:
		box(Vector3(0.008, 0.11, 0.012), Vector3(side * 0.028, 0.055, 0), "#c77a55 r0.3 m0.9", _lever)
	rounded(Vector3(0.075, 0.022, 0.02), 0.008, Vector3(0, 0.115, 0), "#171412 r0.3", _lever)
	_switch = handle("", Vector3(0.16, 0.26, 0.1), Vector3(0, 1.43, 0.05), func(_by: Player) -> void:
		_show(not on)
		sound("greenhouse_knife_switch", Vector3(0, 1.4, 0.05), -6.0))
	_show(on, true)


func _show(now: bool, instant := false) -> void:
	on = now
	_switch.prompt = "Turn off the stars" if on else "Turn on the stars"
	_bulbs.material_override = Blocks.material(WARM if on else COLD)
	LullAlleyPuddle.tell(self, &"stars", 1.0 if on else 0.0)
	var turned := 0.0 if on else 2.3
	if instant:
		_lever.rotation.x = turned
	else:
		create_tween().tween_property(_lever, ^"rotation:x", turned, 0.12)


func capture() -> Variant:
	return on


func restore(state: Variant) -> void:
	_show(bool(state), true)
