extends Prop
## The seed cabinet: 24 small drawers. Eight hold seed packets, and the rest
## whatever people put in drawers. All fronts are drawn as one MultiMesh.

const ACROSS := 6
const DOWN := 4
const STEP := Vector2(0.192, 0.172)
const FRONT := Vector3(0.176, 0.156, 0.018)
## The middle of the first drawer's front, top left.
const FIRST := Vector3(-0.48, 1.158, 0.176)
const PULL := 0.215
const INSIDE := Vector3(0.156, 0.1, 0.24)
const WOOD := "#5b3a22 r0.5"
const BRASS := "#b8924a r0.3 m0.9"
const PAPER := "#e9dfc4 r0.9"

## One for each drawer, row by row: the label, then a kind of seed or the name
## of a thing, then what is said about it.
const DRAWERS: Array[Array] = [
	["Twine", "twine", "Green twine. Enough to go around the building once."],
	["Nightglass poppy", "nightglass_poppy"],
	["Labels, blank", "labels", "They are all filled in, in the same neat hand."],
	["Slow bell", "slow_bell"],
	["Corks", "corks", "Corks. One has been bitten."],
	["Tin rose", "tin_rose"],
	["Paper lantern", "paper_lantern"],
	["Moths", "moth", "One moth, asleep on a square of felt."],
	["Moon bean", "moon_bean"],
	["Keys, misc.", "key", ""],
	["Pencils", "pencils", "Five stubs, all sharpened today."],
	["Widow's marigold", "widows_marigold"],
	["Weights", "weights", "Brass weights. The smallest is missing, or very small."],
	["Sleeping fern", "sleeping_fern"],
	["Lunch", "lunch", ""],
	["", "nameless"],
	["Sealing wax", "wax", "Green wax and a seal with a tree on it."],
	["Buttons", "buttons", "Coat buttons. No two match."],
	["Bulbs, tulip", "bulbs", "Light bulbs, wrapped in tissue. Somebody's joke."],
	["Photographs", "photograph", "A photograph of this cabinet. In it, this drawer is open."],
	["Drawers, small", "cabinet", "A tiny cabinet with 24 drawers. One of them is open."],
	["Feathers", "feathers", "Gray feathers, tied up by size."],
	["Marbles", "marbles", "They roll toward the tree."],
	["Do not open", "nothing", "Empty. It smells of rain."],
]

var _fronts: MultiMesh
var _sliders: Array[Node3D] = []
var _handles: Array[Interactable] = []
var _open: Array[bool] = []


func _ready() -> void:
	remember()
	_fronts = MultiMesh.new()
	_fronts.transform_format = MultiMesh.TRANSFORM_3D
	_fronts.mesh = _front_mesh()
	_fronts.instance_count = DRAWERS.size()
	var many := MultiMeshInstance3D.new()
	many.multimesh = _fronts
	many.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	add_child(many)
	for i: int in DRAWERS.size():
		var slider := pivot(_home(i))
		_sliders.append(slider)
		_open.append(false)
		var label := words(DRAWERS[i][0], 0.0155, Vector3(0, 0.036, FRONT.z / 2.0 + 0.0037), Color("2a2a34"), "hand", slider)
		label.shaded = true
		label.visibility_range_end = 5.0
		_handles.append(handle("", FRONT + Vector3(0, 0, 0.05), Vector3(0, 0, 0.012), func(_player: Player) -> void: pull(i, not _open[i]), slider))
		_place(0.0, i)
		_name(i)


func capture() -> Variant:
	var open: Array[int] = []
	for i: int in _open.size():
		if _open[i]:
			open.append(i)
	return open


func restore(state: Variant) -> void:
	for i: int in _open.size():
		pull(i, false, true)
	if state is Array:
		for number: Variant in state:
			if int(number) >= 0 and int(number) < _open.size():
				pull(int(number), true, true)


## Opens or shuts a drawer.
func pull(number: int, now: bool, instant := false) -> void:
	if _open[number] == now:
		return
	_open[number] = now
	_name(number)
	var slider := _sliders[number]
	if now:
		var old := slider.get_node_or_null(^"Inside")
		if old != null: # Still sliding shut.
			slider.remove_child(old)
			old.queue_free()
		_fill(number, slider)
	else:
		for thing: Node in slider.get_node(^"Inside").find_children("*", "Interactable", true, false):
			(thing as Interactable).enabled = false
	if instant:
		_place(PULL if now else 0.0, number)
		_empty(number)
		return
	sound("greenhouse_drawer", _home(number), -8.0, randf_range(0.93, 1.08))
	var move := create_tween()
	var from := slider.position.z - FIRST.z
	move.tween_method(_place.bind(number), from, PULL if now else 0.0, 0.42).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	move.tween_callback(_empty.bind(number))


func _place(out: float, number: int) -> void:
	var at := _home(number) + Vector3(0, 0, out)
	_sliders[number].position = at
	_fronts.set_instance_transform(number, Transform3D(Basis.IDENTITY, at))


func _home(number: int) -> Vector3:
	return FIRST + Vector3((number % ACROSS) * STEP.x, -floorf(number / float(ACROSS)) * STEP.y, 0)


func _name(number: int) -> void:
	var label: String = DRAWERS[number][0]
	var what := "the drawer with no label" if label.is_empty() else "the drawer marked \"%s\"" % label
	_handles[number].prompt = ("Close " if _open[number] else "Open ") + what


func _empty(number: int) -> void:
	var inside := _sliders[number].get_node_or_null(^"Inside")
	if inside != null and not _open[number]:
		_sliders[number].remove_child(inside)
		inside.queue_free()


## Makes the box behind an open front, and what lies in it.
func _fill(number: int, slider: Node3D) -> void:
	var inside := pivot(Vector3(0, -FRONT.y / 2.0 + 0.012, -FRONT.z / 2.0 - INSIDE.z / 2.0), slider)
	inside.name = "Inside"
	box(Vector3(INSIDE.x, 0.006, INSIDE.z), Vector3.ZERO, "#8a6a48 r0.8", inside)
	for side: float in [-1.0, 1.0]:
		box(Vector3(0.007, INSIDE.y, INSIDE.z), Vector3(side * INSIDE.x / 2.0, INSIDE.y / 2.0, 0), "#7a5a3c r0.8", inside)
	box(Vector3(INSIDE.x, INSIDE.y, 0.007), Vector3(0, INSIDE.y / 2.0, -INSIDE.z / 2.0), "#7a5a3c r0.8", inside)
	var things := pivot(Vector3(0, 0.004, 0.02), inside)
	var what: String = DRAWERS[number][1]
	var words_for := "Look at the " + String(DRAWERS[number][0]).to_lower().get_slice(",", 0)
	if GreenhouseBotany.KINDS.has(what):
		for i: int in 3:
			var packet := GreenhouseBotany.packet_model(what)
			things.add_child(packet)
			packet.position = Vector3((i - 1) * 0.008, 0.0, -0.035 + i * 0.034)
			packet.rotation = Vector3(-0.62, (i - 1) * 0.06, 0)
		words_for = "Take " + ("some unmarked seeds" if what == "nameless" else GreenhouseBotany.title(what).to_lower() + " seeds")
	else:
		call(StringName("_put_" + what), things)
		match what:
			"key":
				words_for = "Take the key"
			"lunch":
				words_for = "Take the sandwich"
			"nothing":
				words_for = "Look inside"
	Blocks.light_from_probes(inside)
	handle(words_for, Vector3(0.14, 0.13, 0.17), Vector3(0, 0.075, 0.02), func(player: Player) -> void: _touch(number, player), inside)


func _touch(number: int, player: Player) -> void:
	var what: String = DRAWERS[number][1]
	var hands := Hands.of(player)
	if GreenhouseBotany.KINDS.has(what):
		if Hands.has(self, "greenhouse_seed:" + what): # A fresh packet for the old one.
			hands.discard()
		hands.take(GreenhouseBotany.packet(what))
		sound("page", _home(number), -10.0, 1.4)
	elif what == "key":
		var key := Held.new(&"greenhouse_key", "Small key", Vector3(0.03, 0.01, 0.07))
		_key(key)
		key.pose = Transform3D(Basis.from_euler(Vector3(1.0, 0.4, 0)), Vector3(0.14, -0.17, -0.34))
		key.verb = "Try it"
		key.on_use = func(by: Player) -> void:
			Sounds.play(by.camera, "click", Vector3(0, -0.1, -0.3), -10.0, 1.6)
			Captions.say(by, "It fits nothing here. It turns anyway.")
		hands.take(key)
	elif what == "lunch":
		var lunch := Held.new(&"greenhouse_lunch", "Sandwich", Vector3(0.11, 0.05, 0.1))
		_sandwich(lunch)
		lunch.pose = Transform3D(Basis.from_euler(Vector3(0.35, 0.5, 0)), Vector3(0.17, -0.2, -0.4))
		lunch.verb = "Eat"
		lunch.on_use = func(by: Player) -> void:
			Sounds.play(by.camera, "bite", Vector3(0, -0.1, -0.2), -6.0)
			Captions.say(by, "Cheese and pickle. Made this morning.")
			Hands.of(by).discard()
		hands.take(lunch)
		Captions.say(self, "Someone's lunch, in waxed paper. Still fresh.")
	else:
		sound("click", _home(number), -18.0, 0.8)
		Captions.say(self, DRAWERS[number][2])


static func _front_mesh() -> ArrayMesh:
	var made := ArrayMesh.new()
	var parts: Dictionary[String, Array] = {
		WOOD: [[Blocks.rounded_mesh(FRONT, 0.005, WOOD), Vector3.ZERO], [Blocks.rounded_mesh(Vector3(FRONT.x - 0.03, FRONT.y - 0.03, 0.006), 0.003, WOOD), Vector3(0, 0, FRONT.z / 2.0)]],
		BRASS: [[Blocks.rounded_mesh(Vector3(0.122, 0.044, 0.003), 0.0014, BRASS), Vector3(0, 0.036, FRONT.z / 2.0 + 0.0008)],
				[Shapes.lathe(PackedVector2Array([Vector2(0.007, 0), Vector2(0.005, 0.008), Vector2(0.0115, 0.015), Vector2(0.013, 0.02), Vector2(0.01, 0.025), Vector2(0.0001, 0.027)]), null, 14), Vector3(0, -0.03, FRONT.z / 2.0 + 0.002)]],
		PAPER: [[Blocks.box_mesh(Vector3(0.112, 0.034, 0.0012), PAPER), Vector3(0, 0.036, FRONT.z / 2.0 + 0.0026)]],
	}
	for paint: String in parts:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		for piece: Array in parts[paint]:
			var turn := Basis(Vector3.RIGHT, PI / 2.0) if (piece[1] as Vector3).y < 0.0 else Basis.IDENTITY # The knob points out.
			var arrays := (piece[0] as Mesh).surface_get_arrays(0)
			for extra: int in [Mesh.ARRAY_TANGENT, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2]:
				arrays[extra] = null
			if arrays[Mesh.ARRAY_INDEX] == null:
				var every := PackedInt32Array()
				for i: int in (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size():
					every.append(i)
				arrays[Mesh.ARRAY_INDEX] = every
			var plain := ArrayMesh.new()
			plain.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			tool.append_from(plain, 0, Transform3D(turn, piece[1]))
		tool.set_material(Blocks.material(paint))
		tool.commit(made)
	return made


# What is in the drawers. Each lies on a floor at y = 0, about 14 cm across.

func _put_twine(to: Node3D) -> void:
	for spool: int in 2:
		var at := Vector3(-0.034 + spool * 0.066, 0.034, (spool - 0.5) * 0.03)
		var tint := "#5f7a4c r0.95" if spool == 0 else "#b89a68 r0.95"
		ball(0.028, at, tint, to)
		for i: int in 7:
			var ring: Array[Vector3] = []
			var tilt := Basis.from_euler(Vector3(i * 0.45, i * 1.1, i * 0.7))
			for j: int in 21:
				ring.append(at + tilt * Vector3(cos(TAU * j / 20.0), 0, sin(TAU * j / 20.0)) * 0.0285)
			tube(ring, 0.0014, tint, to)


func _put_labels(to: Node3D) -> void:
	var names: Array[String] = ["Ivy", "Ivy", "Ivy", "Ivy"]
	for i: int in names.size():
		var tag := pivot(Vector3((i - 1.5) * 0.007, 0.004 + i * 0.0025, -0.04 + i * 0.026), to)
		tag.rotation.y = sin(i * 2.0) * 0.2
		box(Vector3(0.09, 0.002, 0.024), Vector3.ZERO, "#ece6d2 r0.7", tag)
		words(names[i], 0.015, Vector3(0, 0.0016, 0), Color("2a2a34"), "hand", tag).rotation.x = -PI / 2.0


func _put_corks(to: Node3D) -> void:
	for i: int in 9:
		var cork := cylinder(0.01, 0.026, Vector3(((i * 7) % 5 - 2) * 0.026, 0.012 + (i % 2) * 0.012, ((i * 3) % 4 - 1.5) * 0.034), "#b98e5e r0.95", to)
		cork.rotation = Vector3(PI / 2.0 if i % 3 else 0.0, i * 1.3, 0)


func _put_moth(to: Node3D) -> void:
	box(Vector3(0.11, 0.004, 0.11), Vector3(0, 0.003, 0), "#1f3d30 r1", to)
	var moth := Flora.new(5)
	for side: float in [-1.0, 1.0]:
		moth.leaf(Flora.aim(Vector3(side * 0.002, 0.008, -0.004), side * -72.0, 14.0), 0.036, 0.028, 8.0, Color("a8967c"), Color("e0d4bc"), [0.25, 0.8, 1.0, 0.5], 4.0, 0.3)
		moth.leaf(Flora.aim(Vector3(side * 0.002, 0.007, 0.004), side * -118.0, 10.0), 0.026, 0.024, 8.0, Color("8e7c66"), Color("cdbd9f"), [0.3, 0.9, 1.0, 0.4], 4.0, 0.3)
		moth.stem([Vector3(side * 0.001, 0.01, -0.012), Vector3(side * 0.009, 0.013, -0.024)], 0.0005, 0.0003, Color("6a5a48"), 3)
	moth.blob(Vector3(0, 0.008, 0), Vector3(0.0045, 0.0045, 0.013), Color("84725c"), 5, 8)
	part(moth.mesh(), Vector3.ZERO, to)


func _put_key(to: Node3D) -> void:
	for i: int in 3:
		var key := pivot(Vector3((i - 1) * 0.036, 0.002, (i % 2) * 0.02), to)
		key.rotation.y = i * 0.9 - 0.7
		_key(key)


func _key(to: Node3D) -> void:
	var ring: Array[Vector3] = []
	for i: int in 13:
		ring.append(Vector3(cos(TAU * i / 12.0) * 0.0095, 0.003, 0.026 + sin(TAU * i / 12.0) * 0.0095))
	tube(ring, 0.0019, BRASS, to)
	tube([Vector3(0, 0.003, 0.017), Vector3(0, 0.003, -0.03)], 0.0021, BRASS, to)
	box(Vector3(0.011, 0.0022, 0.004), Vector3(0.006, 0.003, -0.027), BRASS, to)
	box(Vector3(0.008, 0.0022, 0.004), Vector3(0.0045, 0.003, -0.02), BRASS, to)


func _put_pencils(to: Node3D) -> void:
	var paints: Array[String] = ["#c8942c r0.5", "#1f3d30 r0.5", "#8a2f24 r0.5", "#c8942c r0.5", "#2f4a78 r0.5"]
	for i: int in 5:
		var pencil := pivot(Vector3((i - 2) * 0.017, 0.005, sin(i * 2.2) * 0.012), to)
		pencil.rotation = Vector3(PI / 2.0, sin(i * 4.0) * 0.2, 0)
		var length := 0.045 + (i * 3 % 4) * 0.009
		cylinder(0.0038, length, Vector3.ZERO, paints[i], pencil)
		lathe([Vector2(0.0038, 0), Vector2(0.0012, 0.009), Vector2(0.0001, 0.012)], Vector3(0, length / 2.0, 0), "#d8b684 r0.8", pencil)
		ball(0.0011, Vector3(0, length / 2.0 + 0.0115, 0), "#222226 r0.4", pencil)


func _put_weights(to: Node3D) -> void:
	box(Vector3(0.13, 0.014, 0.07), Vector3(0, 0.008, 0), "#4a3120 r0.6", to)
	for i: int in 5:
		var size := 0.0155 - i * 0.0024
		lathe([Vector2(size, 0), Vector2(size, size * 1.5), Vector2(size * 0.35, size * 1.8), Vector2(size * 0.35, size * 2.1), Vector2(size * 0.62, size * 2.5), Vector2(0.0001, size * 2.9)], Vector3(-0.047 + i * 0.025, 0.014, 0), BRASS, to)
	cylinder(0.0045, 0.001, Vector3(0.0585, 0.0152, 0), "#1c1410 r0.9", to)


func _put_lunch(to: Node3D) -> void:
	_sandwich(to)


func _sandwich(to: Node3D) -> void:
	box(Vector3(0.12, 0.0015, 0.115), Vector3(0, 0.001, 0), "#efe6cc r0.35", to).rotation.y = 0.3
	for side: float in [-1.0, 1.0]:
		var shape := PackedVector2Array([Vector2(-0.042, 0), Vector2(0.042, 0), Vector2(0, 0.042)])
		var half := pivot(Vector3(0, 0.0, side * 0.008), to)
		half.rotation.y = 0.12 if side > 0.0 else PI + 0.05
		var layers: Array[Array] = [["#d8b47c r0.95", 0.012], ["#e8b83c r0.5", 0.004], ["#7a9a3c r0.6", 0.003], ["#d8b47c r0.95", 0.012]]
		var height := 0.002
		for layer: Array in layers:
			var slice := part(Shapes.prism(shape, layer[1], Blocks.material(layer[0])), Vector3(0, height + float(layer[1]) / 2.0, 0), half)
			slice.rotation.x = PI / 2.0
			height += layer[1]


func _put_wax(to: Node3D) -> void:
	for i: int in 3:
		var stick := cylinder(0.006, 0.085, Vector3(-0.042 + i * 0.016, 0.007, 0), "#1f5a42 r0.3", to)
		stick.rotation = Vector3(PI / 2.0, 0, 0)
	lathe([Vector2(0.013, 0), Vector2(0.013, 0.008), Vector2(0.005, 0.014), Vector2(0.008, 0.034), Vector2(0.0001, 0.046)], Vector3(0.035, 0.002, -0.015), BRASS, to)
	cylinder(0.013, 0.004, Vector3(0.036, 0.004, 0.034), "#1f5a42 r0.3", to)


func _put_buttons(to: Node3D) -> void:
	var paints: Array[String] = ["#b8924a r0.3 m0.9", "#e8e0cc r0.4", "#2a2a30 r0.35", "#7a2f2a r0.4", "#3f6b5c r0.4", "#4a5a88 r0.4", "#8a6a48 r0.6"]
	for i: int in 13:
		var size := 0.0075 + (i * 5 % 4) * 0.0018
		var at := Vector3(cos(i * 2.4) * 0.011 * sqrt(i + 0.5), 0.003 + (i % 3) * 0.003, sin(i * 2.4) * 0.014 * sqrt(i + 0.5))
		var button := lathe([Vector2(0.0001, 0.001), Vector2(size * 0.7, 0.001), Vector2(size * 0.8, 0.0026), Vector2(size, 0.002), Vector2(size, 0.0), Vector2(0.0001, 0.0)], at, paints[i % 7], to)
		button.rotation = Vector3(sin(i * 1.7) * 0.25, 0, cos(i * 2.9) * 0.25)


func _put_bulbs(to: Node3D) -> void:
	for i: int in 2:
		var bulb := pivot(Vector3(-0.032 + i * 0.064, 0.024, 0.0), to)
		bulb.rotation = Vector3(PI / 2.0 - 0.15, 0, 0.4 - i * 0.7)
		box(Vector3(0.06, 0.08, 0.002), Vector3(0, 0, 0.021), "#efe9dc r1", bulb).rotation.y = 0.3
		ball(0.022, Vector3(0, 0.014, 0), "#f0ead8 r0.1 a0.5", bulb)
		cylinder(0.0105, 0.024, Vector3(0, -0.018, 0), "#b8924a r0.35 m0.9", bulb)
		tube([Vector3(-0.005, -0.004, 0), Vector3(-0.004, 0.014, 0), Vector3(0, 0.018, 0), Vector3(0.004, 0.014, 0), Vector3(0.005, -0.004, 0)], 0.0008, "#ffd9a0 g0.8", bulb)


func _put_photograph(to: Node3D) -> void:
	var photo := pivot(Vector3(0, 0.016, 0), to)
	photo.rotation = Vector3(-PI / 2.0 + 0.3, 0, 0.08)
	box(Vector3(0.12, 0.09, 0.001), Vector3.ZERO, "#efe8d8 r0.6", photo)
	box(Vector3(0.106, 0.076, 0.0004), Vector3(0, 0, 0.0007), "#8a8272 r0.5", photo)
	box(Vector3(0.076, 0.052, 0.0004), Vector3(0, 0.004, 0.0011), "#3a342c r0.5", photo)
	for i: int in DRAWERS.size():
		var open: bool = DRAWERS[i][1] == "photograph"
		box(Vector3(0.0106, 0.0098, 0.0004) * (1.25 if open else 1.0), Vector3((i % 6 - 2.5) * 0.0122, 0.0205 - floorf(i / 6.0) * 0.0114, 0.0021 if open else 0.0015), "#c8bca0 r0.5" if open else "#6e6454 r0.5", photo)


func _put_cabinet(to: Node3D) -> void:
	box(Vector3(0.094, 0.06, 0.03), Vector3(0, 0.038, 0), WOOD, to)
	box(Vector3(0.1, 0.004, 0.035), Vector3(0, 0.07, 0), "#4a3120 r0.6", to)
	for x: float in [-0.042, 0.042]:
		box(Vector3(0.006, 0.008, 0.026), Vector3(x, 0.004, 0), "#4a3120 r0.6", to)
	for i: int in 24:
		var out := 0.01 if i == 20 else 0.0
		var at := Vector3((i % 6 - 2.5) * 0.0148, 0.0592 - floorf(i / 6.0) * 0.0137, 0.0155 + out)
		box(Vector3(0.0128, 0.0118, 0.002 + out * 1.8), at - Vector3(0, 0, out * 0.8), "#7a5233 r0.5", to)
		ball(0.0013, at + Vector3(0, 0, 0.0018), BRASS, to)


func _put_feathers(to: Node3D) -> void:
	var feathers := Flora.new(3)
	for i: int in 9:
		var gray := Color("8a8e94").lerp(Color("d4d6d8"), (i % 4) / 3.0)
		feathers.leaf(Flora.aim(Vector3((i - 4) * 0.004, 0.004 + i * 0.0012, 0.045), (i - 4) * -6.0, 5.0), 0.1 - (i % 3) * 0.018, 0.017, 9.0, gray.darkened(0.2), gray, [0.08, 0.1, 0.7, 1.0, 0.8, 0.0], 10.0, 0.6)
	part(feathers.mesh(), Vector3.ZERO, to)
	tube([Vector3(-0.022, 0.006, 0.034), Vector3(0, 0.02, 0.034), Vector3(0.022, 0.006, 0.034)], 0.0014, "#5f7a4c r0.95", to)


func _put_marbles(to: Node3D) -> void:
	var paints: Array[String] = ["#5aa088 r0.05 a0.8", "#9fc4ff r0.05 a0.8", "#b0693c r0.05", "#e8e4d8 r0.05", "#4a3a78 r0.05 a0.85"]
	for i: int in 11:
		ball(0.0085, Vector3(((i * 3) % 7 - 3) * 0.0185, 0.0095, -0.058 + (i % 3) * 0.018 + i * 0.002), paints[i % 5], to)


func _put_nothing(_to: Node3D) -> void:
	pass
