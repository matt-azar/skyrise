class_name MoonSurfaceHouse
extends Prop
## House Rock: a rock as big as a house, split from top to bottom so that there is a way through.
## Somebody has treated it as a house. The way through runs along Z.

const SIZE := Vector3(10.5, 9.0, 11.0)
const GAP := 0.78 # Half the width of the way through.
const BOX := Vector3(1.75, 0, 7.4)

var is_open := false

var _halves: Array[ArrayMesh] = []
var _door: Node3D
var _flag: Node3D
var _letter: Document


func prepare() -> void:
	for hand: float in [-1.0, 1.0]:
		_halves.append(_half(hand))


func _ready() -> void:
	if _halves.is_empty():
		prepare()
	var look := ShaderMaterial.new()
	look.shader = load("res://game/props/moon/rock.gdshader")
	look.set_shader_parameter(&"near_map", load(MoonSurfaceKit.ART + "near.png"))
	look.set_shader_parameter(&"detail", load(MoonSurfaceKit.ART + "detail.png"))
	look.set_shader_parameter(&"middle", MoonBase.middle)
	look.set_shader_parameter(&"tint", Color(0.5, 0.485, 0.46)) # Its side faces the sun squarely
	for i: int in 2:
		_halves[i].surface_set_material(0, look)
		MoonSurfaceKit.show_mesh(self, _halves[i]).name = "Half%d" % (i + 1)
		MoonSurfaceKit.solid(self, _halves[i])
	_front()
	remember()
	MoonSurfaceKit.arrive(self, 4.5, func() -> void: MoonBase.enter(self, "house_rock"))
	MoonBase.outdoors(self)


## A lump with its corners knocked off, pressed flat against the way through.
func _half(hand: float) -> ArrayMesh:
	var dice := RandomNumberGenerator.new()
	dice.seed = 1969
	var cuts: Array[Plane] = []
	for i: int in 13:
		cuts.append(Plane(Vector3(dice.randfn(), dice.randfn() * 0.9, dice.randfn()).normalized(), dice.randf_range(0.31, 0.46)))
	var noise := FastNoiseLite.new()
	noise.seed = 4
	noise.frequency = 0.9
	const AROUND := 52
	const UP := 28
	var points: Array[Vector3] = []
	for j: int in UP + 1:
		for i: int in AROUND + 1:
			var a := TAU * (i % AROUND) / AROUND
			var b := PI * j / UP
			var p := Vector3(sin(b) * sin(a), cos(b), sin(b) * cos(a)) * 0.5
			for cut: Plane in cuts:
				var over := cut.distance_to(p)
				if over > 0.0:
					p -= cut.normal * over
			p *= 1.0 + 0.07 * noise.get_noise_3dv(p * 6.0) + 0.07 * noise.get_noise_3dv(p * 13.0) + 0.035 * noise.get_noise_3dv(p * 27.0)
			p *= SIZE
			p.y += 2.9
			# The way through is a little crooked, and wider at the top.
			var bend := 0.32 * sin(p.z * 0.62) + 0.12 * noise.get_noise_2d(p.y * 0.8, p.z * 0.8)
			var side := bend + hand * (GAP + 0.045 * maxf(p.y, 0.0) + 0.05 * noise.get_noise_2d(p.z * 3.0, p.y * 3.0))
			p.x = minf(p.x, side) if hand < 0.0 else maxf(p.x, side)
			points.append(p)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(-1)
	for j: int in UP:
		for i: int in AROUND:
			var k := j * (AROUND + 1) + i
			for corner: int in [k, k + AROUND + 1, k + 1, k + 1, k + AROUND + 1, k + AROUND + 2]:
				tool.add_vertex(points[corner])
	tool.generate_normals()
	return tool.commit()


## A mat, a number, a bell and a mailbox.
func _front() -> void:
	var shape := MoonSurfaceShape.new()
	var mat := Vector3(0.15, MoonSurfaceKit.ground(self, 0, 5.6) + 0.015, 5.6)
	shape.rounded(Vector3(1.05, 0.03, 0.62), 0.01, mat, "#8a673e r1")
	shape.box(Vector3(0.95, 0.032, 0.03), mat + Vector3(0, 0.001, 0.25), "#4f6256 r1")
	shape.box(Vector3(0.95, 0.032, 0.03), mat + Vector3(0, 0.001, -0.25), "#4f6256 r1")
	var at := Vector3(BOX.x, MoonSurfaceKit.ground(self, BOX.x, BOX.z), BOX.z)
	shape.rounded(Vector3(0.09, 1.3, 0.09), 0.012, at + Vector3(0, 0.45, 0), "#e6e8e2 r0.6")
	shape.rounded(Vector3(0.24, 0.03, 0.5), 0.01, at + Vector3(0, 1.1, 0), "#e6e8e2 r0.6")
	# The box is an oxygen bottle's case, cut in half
	var outline: Array[Vector2] = [Vector2(-0.11, 0), Vector2(0.11, 0)]
	for i: int in 11:
		var a := PI * i / 10.0
		outline.append(Vector2(0.11 * cos(a), 0.13 + 0.11 * sin(a)))
	shape.prism(outline, 0.46, at + Vector3(0, 1.115, 0), "#b9bec0 r0.35 m0.6")
	MoonSurfaceKit.show_mesh(self, shape.finish(MoonSurfaceKit.paint(false, 0.3)))
	Blocks.add_shape(self, "Mailbox", Vector3(0.24, 1.4, 0.48), at + Vector3(0, 0.7, 0))
	for hand: float in [-1.0, 1.0]:
		MoonSurfaceKit.lettering(self, "1 HOUSE ROCK", 0.062, at + Vector3(hand * 0.1115, 1.2, 0.0), Color("26302b"), "sign").rotation.y = hand * PI / 2.0
	MoonSurfaceKit.lettering(self, "WIPE  YOUR  BOOTS", 0.13, mat + Vector3(0, 0.0175, 0), Color("26302b"), "sign").rotation.x = -PI / 2.0
	_door = pivot(at + Vector3(0, 1.12, 0.232))
	var lid := MoonSurfaceShape.new()
	lid.prism(outline, 0.012, Vector3(0, -0.003, 0), "#d2571e r0.5")
	lid.cylinder(0.016, 0.02, Vector3(0, 0.19, 0.014), "#b9bec0 r0.3 m0.6", Vector3(90, 0, 0))
	MoonSurfaceKit.show_mesh(self, lid.finish(MoonSurfaceKit.paint()), Vector3.ZERO, _door)
	_flag = pivot(at + Vector3(0.118, 1.2, -0.1))
	box(Vector3(0.008, 0.19, 0.025), Vector3(0, 0.085, 0), "#d2571e r0.5", _flag)
	box(Vector3(0.008, 0.07, 0.09), Vector3(0, 0.17, 0.045), "#d2571e r0.5", _flag)
	_letter = Document.new()
	_letter.name = "Letter"
	_letter.text = "moon_surface/house"
	_letter.position = at + Vector3(0, 1.128, 0.13)
	add_child(_letter)
	var open_it := handle("Open the mailbox", Vector3(0.26, 0.3, 0.14), at + Vector3(0, 1.24, 0.27), func(_who: Player) -> void: pass)
	open_it.name = "Lid"
	open_it.used.connect(func(_who: Player) -> void:
		is_open = not is_open
		sound("moon_surface_lid", at, -10.0, 1.6)
		_show(0.5))
	_show(0.0)
	# The bell pull beside the way in. It rings somewhere.
	var post := Vector3(-1.35, MoonSurfaceKit.ground(self, -1.35, 6.3), 6.3)
	var bell := MoonSurfaceShape.new()
	bell.tube([post - Vector3(0, 0.2, 0), post + Vector3(0, 1.45, 0), post + Vector3(0.22, 1.5, 0)], 0.018, "#b9bec0 r0.35 m0.6")
	bell.lathe([Vector2(0.06, 0), Vector2(0.045, 0.05), Vector2(0.03, 0.085), Vector2(0, 0.095)], post + Vector3(0.22, 1.39, 0), "#a8843c r0.3 m0.5")
	bell.tube([post + Vector3(0.22, 1.41, 0), post + Vector3(0.22, 1.18, 0)], 0.005, "#e8e2d0 r0.9")
	bell.ball(Vector3(0.035, 0.05, 0.035), post + Vector3(0.22, 1.16, 0), "#d2571e r0.5")
	var swing := MoonSurfaceKit.show_mesh(self, bell.finish(MoonSurfaceKit.paint(false, 0.3)))
	handle("Ring the bell", Vector3(0.22, 0.45, 0.22), post + Vector3(0.22, 1.28, 0), func(_who: Player) -> void:
		sound("elevator_ding", post, -6.0, 1.5)
		var tween := create_tween()
		for i: int in 4:
			tween.tween_property(swing, ^"position:x", 0.006 if i % 2 == 0 else -0.006, 0.05)
		tween.tween_property(swing, ^"position:x", 0.0, 0.05)
		Captions.say(self, "Nobody hears it. You feel it in the post.", 3.0))


func _show(seconds: float) -> void:
	var lid := get_node(^"Lid") as Interactable
	lid.prompt = "Close the mailbox" if is_open else "Open the mailbox"
	# While it is open, the letter is what one points at.
	lid.position.y = _door.position.y + (-0.04 if is_open else 0.12)
	_letter.enabled = is_open
	_letter.collision_layer = Interactable.LAYER if is_open else 0
	if seconds > 0.0:
		create_tween().tween_property(_door, ^"rotation:x", 1.75 if is_open else 0.0, seconds).set_trans(Tween.TRANS_SINE)
	else:
		_door.rotation.x = 1.75 if is_open else 0.0
	_flag.rotation.x = PI / 2.0 if is_open else 0.0


func capture() -> Dictionary:
	return {"open": is_open}


func restore(state: Dictionary) -> void:
	is_open = bool(state.get("open", false))
	_show(0.0)
