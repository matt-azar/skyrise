extends Prop
## The dessert trolley. Everything on it is there to be taken.

const TOP := 0.792

var _jelly: Node3D
var _wobble := 0.0
var _clock := 0.0


func _ready() -> void:
	_offer("strawberry cake", Vector3(0.28, 0.13, 0.28), Vector3(-0.28, 0.935, 0), _cake.bind("#7a4a2c r0.9", "#c02838 r0.4"), "Chocolate and strawberries. Someone has been generous.")
	_offer("carrot cake", Vector3(0.26, 0.14, 0.26), Vector3(-0.25, 0.35, 0), _cake.bind("#a86a34 r0.9", "#f2ead8 r0.7"), "Carrot cake. Sensible, by comparison.")
	# Eclairs on a long dish.
	rounded(Vector3(0.24, 0.012, 0.12), 0.005, Vector3(0.28, TOP + 0.006, 0.13), "hotel_china")
	for i: int in 5:
		_eclair(self, Vector3(0.2 + i * 0.04, TOP + 0.026, 0.13))
	_offer("eclair", Vector3(0.26, 0.08, 0.13), Vector3(0.28, TOP + 0.04, 0.13), func(to: Node3D) -> void: _eclair(to, Vector3(0, 0.02, 0)), "Cold cream, and a shell that gives way politely.")
	# Macarons, piled up.
	lathe([Vector2(0, 0), Vector2(0.05, 0), Vector2(0.075, 0.012), Vector2(0.075, 0.015), Vector2(0, 0.008)], Vector3(0.32, TOP, -0.12), "hotel_china")
	var count := 0
	for ring: Array in [[6, 0.045, 0.0], [5, 0.032, 0.02], [3, 0.017, 0.04], [1, 0.0, 0.06]]:
		for i: int in int(ring[0]):
			var turn := TAU * i / float(ring[0]) + float(ring[2]) * 20.0
			_macaron(self, Vector3(0.32 + cos(turn) * float(ring[1]), TOP + 0.02 + float(ring[2]), -0.12 + sin(turn) * float(ring[1])), count)
			count += 1
	_offer("macaron", Vector3(0.16, 0.12, 0.16), Vector3(0.32, TOP + 0.06, -0.12), func(to: Node3D) -> void: _macaron(to, Vector3(0, 0.02, 0), randi() % 4), "Gone in two bites. You take the crumbs too.")
	# A jelly that wobbles.
	lathe([Vector2(0, 0), Vector2(0.05, 0), Vector2(0.085, 0.01), Vector2(0.085, 0.013), Vector2(0, 0.008)], Vector3(0.03, TOP, 0), "hotel_china")
	_jelly = pivot(Vector3(0.03, TOP + 0.01, 0))
	_mold(_jelly, 1.0)
	handle("Nudge the jelly", Vector3(0.15, 0.13, 0.15), Vector3(0.03, TOP + 0.06, 0), func(_player: Player) -> void:
		sound("splat", Vector3(0.03, TOP, 0), -22.0, 1.5)
		_wobble = 1.0
		_clock = 0.0
		set_process(true))
	_merge_stills()
	set_process(false)
	Blocks.light_from_probes(self)


func _process(delta: float) -> void:
	_clock += delta
	_wobble *= exp(-1.6 * delta)
	_jelly.rotation = Vector3(sin(_clock * 21.0) * 0.12, 0, cos(_clock * 18.0) * 0.13) * _wobble
	_jelly.scale.y = 1.0 + sin(_clock * 26.0) * 0.07 * _wobble
	if _wobble < 0.01:
		_jelly.rotation = Vector3.ZERO
		_jelly.scale = Vector3.ONE
		set_process(false)


func _offer(title: String, size: Vector3, at: Vector3, make: Callable, line: String) -> void:
	handle("Take a slice of " + title if title.ends_with("cake") else ("Take an " if title[0] in "aeiou" else "Take a ") + title, size, at, func(player: Player) -> void:
		sound("hotel_clink", at, -18.0, 1.1)
		var plate := Node3D.new()
		lathe([Vector2(0, 0), Vector2(0.045, 0), Vector2(0.075, 0.009), Vector2(0.075, 0.012), Vector2(0, 0.007)], Vector3.ZERO, "hotel_china", plate)
		var food := pivot(Vector3(0, 0.006, 0), plate)
		make.call(food)
		give(player, title.capitalize(), plate, food, line))


## A sweet to carry and eat. The plate disappears with the last bite.
static func give(player: Player, title: String, plate: Node3D, food: Node3D, line: String) -> void:
	var held := Held.new(&"dessert", title, Vector3(0.15, 0.09, 0.15))
	held.add_child(plate)
	held.pose = Transform3D(Basis.from_euler(Vector3(0.25, 0.5, 0)), Vector3(0.17, -0.22, -0.46))
	held.verb = "Eat"
	held.data = {"bites": 0}
	held.on_use = func(by: Player) -> void:
		held.data.bites += 1
		Sounds.play(by.camera, "bite", Vector3(0, -0.1, -0.3), -14.0, randf_range(0.9, 1.05))
		if held.data.bites == 1:
			Captions.say(by, line)
		if held.data.bites >= 3:
			Hands.of(by).discard()
		else:
			food.scale = Vector3.ONE * (1.0 - 0.24 * float(held.data.bites))
	Hands.of(player).take(held)


func _cake(to: Node3D, crumb: String, top: String) -> void:
	var wedge := PackedVector2Array([Vector2(-0.045, -0.02), Vector2(0.06, -0.005), Vector2(0.045, 0.038)])
	for layer: int in 3:
		for part_of: Array in [[0.016, crumb, layer * 0.022 + 0.008], [0.006, "#f4e6c8 r0.7" if layer < 2 else top, layer * 0.022 + 0.019]]:
			var slab := part(Shapes.prism(wedge, part_of[0], Blocks.material(part_of[1])), Vector3(0, part_of[2], 0), to)
			slab.rotation.x = -PI / 2.0


func _eclair(to: Node3D, at: Vector3) -> void:
	var shell := ball(0.017, at, "#c98a44 r0.7", to)
	shell.scale = Vector3(0.9, 0.8, 2.9)
	var icing := ball(0.0155, at + Vector3(0, 0.004, 0), "#2c140c r0.15", to)
	icing.scale = Vector3(0.8, 0.75, 2.75)


func _macaron(to: Node3D, at: Vector3, i: int) -> void:
	var color: String = ["#d98a9a r0.7", "#a8b878 r0.7", "#c8a06a r0.7", "#8a78a8 r0.7"][i % 4]
	for side: float in [-1.0, 1.0]:
		cylinder(0.0165, 0.006, at + Vector3(0, side * 0.0055, 0), color, to)
	cylinder(0.0152, 0.005, at, "#f6ead4 r0.8", to)


func _mold(to: Node3D, size: float) -> void:
	var flutes := PackedVector2Array()
	for i: int in 48:
		var turn := TAU * i / 48.0
		flutes.append(Vector2(cos(turn), sin(turn)) * (0.058 + 0.007 * cos(turn * 8.0)) * size)
	for step: int in 3:
		var shrunk := PackedVector2Array()
		for point: Vector2 in flutes:
			shrunk.append(point * [1.0, 0.86, 0.62][step])
		var tier := part(Shapes.prism(shrunk, [0.04, 0.03, 0.022][step] * size, Blocks.material("#b01a2c r0.04 a0.82")), Vector3(0, [0.02, 0.055, 0.081][step], 0) * size, to)
		tier.rotation.x = -PI / 2.0
	ball(0.009, Vector3(0, 0.1, 0), "#f4e6c8 r0.7", to)


## The sweets on show never move, so they draw as one mesh.
func _merge_stills() -> void:
	var tools: Dictionary[Material, SurfaceTool] = {}
	for child: Node in get_children():
		var still := child as MeshInstance3D
		if still == null or still.name == &"Model":
			continue
		var material := still.mesh.surface_get_material(0)
		if not tools.has(material):
			tools[material] = SurfaceTool.new()
			tools[material].begin(Mesh.PRIMITIVE_TRIANGLES)
			tools[material].set_material(material)
		var arrays := still.mesh.surface_get_arrays(0)
		for extra: int in [Mesh.ARRAY_TANGENT, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2]:
			arrays[extra] = null
		if arrays[Mesh.ARRAY_INDEX] == null:
			arrays[Mesh.ARRAY_INDEX] = PackedInt32Array(range((arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()))
		var plain := ArrayMesh.new()
		plain.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		tools[material].append_from(plain, 0, still.transform)
		remove_child(still)
		still.free()
	var merged := ArrayMesh.new()
	for material: Material in tools:
		tools[material].commit(merged)
	part(merged, Vector3.ZERO).name = "Sweets"
