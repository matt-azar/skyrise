class_name HotelGlass
extends Node3D
## A bar glass that shows how full it is, with ice and a garnish.

## Outside and inside outlines, from the foot up: [radius, height].
const SHAPES: Dictionary[String, Array] = {
	"coupe": [[0.0, 0.0], [0.034, 0.0], [0.034, 0.002], [0.004, 0.008], [0.004, 0.078], [0.026, 0.088], [0.044, 0.108], [0.048, 0.132]],
	"rocks": [[0.0, 0.0], [0.036, 0.0], [0.039, 0.09]],
	"tall": [[0.0, 0.0], [0.028, 0.0], [0.032, 0.15]],
	"flute": [[0.0, 0.0], [0.03, 0.0], [0.03, 0.002], [0.004, 0.008], [0.004, 0.07], [0.016, 0.09], [0.024, 0.14], [0.023, 0.21]],
	"beer": [[0.0, 0.0], [0.035, 0.0], [0.035, 0.004], [0.028, 0.02], [0.034, 0.1], [0.041, 0.15], [0.039, 0.185]],
	"mixing": [[0.0, 0.0], [0.036, 0.0], [0.047, 0.16]],
}
const INSIDE: Dictionary[String, Array] = {
	"coupe": [[0.0, 0.082], [0.024, 0.09], [0.042, 0.109], [0.0465, 0.132]],
	"rocks": [[0.0, 0.012], [0.0345, 0.012], [0.0375, 0.09]],
	"tall": [[0.0, 0.01], [0.0265, 0.01], [0.0305, 0.15]],
	"flute": [[0.0, 0.074], [0.0145, 0.091], [0.0225, 0.14], [0.0215, 0.21]],
	"beer": [[0.0, 0.012], [0.0265, 0.021], [0.0325, 0.1], [0.0395, 0.15], [0.0375, 0.185]],
	"mixing": [[0.0, 0.008], [0.0345, 0.008], [0.0455, 0.16]],
}

static var _clear: StandardMaterial3D

var kind := "rocks"
var level := 0.0
var surface := 0.0 ## How high the liquid stands.

var _liquid: MeshInstance3D
var _tint: StandardMaterial3D
var _foam: MeshInstance3D
var _ice: Array[MeshInstance3D] = []
var _garnish: Node3D


func _init(new_kind := "rocks") -> void:
	kind = new_kind
	var shell := MeshInstance3D.new()
	shell.mesh = Shapes.lathe(_outline(SHAPES[kind]), clear_glass(), 20)
	add_child(shell)
	_tint = StandardMaterial3D.new()
	_tint.roughness = 0.08
	_tint.emission_enabled = true
	_tint.emission_energy_multiplier = 0.16
	_liquid = MeshInstance3D.new()
	add_child(_liquid)
	Blocks.light_from_probes(self)


static func clear_glass() -> StandardMaterial3D:
	if _clear == null:
		_clear = StandardMaterial3D.new()
		_clear.albedo_color = Color(0.86, 0.94, 0.93, 0.1)
		_clear.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_clear.cull_mode = BaseMaterial3D.CULL_DISABLED
		_clear.roughness = 0.04
		_clear.metallic_specular = 0.8
	return _clear


func height() -> float:
	return (SHAPES[kind][-1] as Array)[1]


## `amount` runs from 0 to 1.
func fill(amount: float, color: Color, foam := 0.0) -> void:
	level = clampf(amount, 0.0, 1.0)
	_tint.albedo_color = color
	_tint.emission = color
	var inside: Array = INSIDE[kind]
	var low: float = inside[0][1]
	var high: float = (inside[-1] as Array)[1]
	# Cone-shaped bowls rise fast at first.
	var part := pow(level, 0.6) if kind == "coupe" else level
	surface = lerpf(low, high - 0.008, part)
	_liquid.visible = level > 0.005
	if _liquid.visible:
		_liquid.mesh = Shapes.lathe(_slice(inside, low, surface), _tint, 20)
	if foam > 0.0 and _foam == null:
		_foam = MeshInstance3D.new()
		add_child(_foam)
	if _foam != null:
		_foam.visible = foam > 0.002 and _liquid.visible
		if _foam.visible:
			_foam.mesh = Shapes.lathe(_slice(inside, surface, surface + foam), Blocks.material("#f4ead2 r0.95"), 20)
	for i: int in _ice.size():
		_ice[i].position.y = maxf(low + 0.014 + (i / 2) * 0.022, surface - 0.012 - (_ice.size() / 2 - i / 2 - 1) * 0.02)
	if _garnish != null:
		_garnish.position.y = _garnish_height()


func set_ice(count: int) -> void:
	for cube: MeshInstance3D in _ice:
		cube.queue_free()
	_ice.clear()
	var wide := 0.016 if kind == "tall" else 0.024
	for i: int in count * 2:
		var cube := MeshInstance3D.new()
		cube.mesh = Blocks.rounded_mesh(Vector3.ONE * wide, 0.004, "#e4f2f6 r0.06 a0.55")
		cube.position = Vector3((-1.0 if i % 2 == 0 else 1.0) * wide * 0.55, 0.02, (0.4 if i % 4 < 2 else -0.4) * wide)
		cube.rotation = Vector3(i * 0.9, i * 1.7, i * 0.5)
		add_child(cube)
		_ice.append(cube)
	fill(level, _tint.albedo_color)
	Blocks.light_from_probes(self)


func set_garnish(kinds: Array[String]) -> void:
	if _garnish != null:
		_garnish.queue_free()
		_garnish = null
	if kinds.is_empty():
		return
	_garnish = Node3D.new()
	add_child(_garnish)
	var rim: float = (INSIDE[kind][-1] as Array)[0]
	for i: int in kinds.size():
		var one := garnish(kinds[i])
		one.position = Vector3(rim * 0.75, 0, 0).rotated(Vector3.UP, i * 2.2)
		one.rotation.y = i * 2.2
		_garnish.add_child(one)
	_garnish.position.y = _garnish_height()
	Blocks.light_from_probes(self)


func _garnish_height() -> float:
	return height()


## A garnish hung on a glass's rim, or lying in its dish.
static func garnish(id: String) -> Node3D:
	var made := Node3D.new()
	match id:
		"olive", "cherry":
			var pick := _add(made, Blocks.cylinder_mesh(Vector3(0.002, 0.1, 0.002), "hotel_gold"), Vector3(-0.01, 0.0, 0))
			pick.rotation.z = 0.7
			for i: int in 2 if id == "olive" else 1:
				_add(made, Shapes.sphere(Vector3(0.017, 0.019, 0.017), Blocks.material("#7d8a34 r0.3" if id == "olive" else "#7a0d1c r0.15"), 12), Vector3(-0.001 - i * 0.013, -0.012 + i * 0.015, 0))
		"twist":
			var curl: PackedVector3Array = []
			for i: int in 14:
				curl.append(Vector3(cos(i * 0.62) * 0.009 + i * 0.0012, 0.012 - i * 0.0032, sin(i * 0.62) * 0.009))
			_add(made, Shapes.tube(curl, 0.0028, Blocks.material("#f0cf3a r0.5"), 6), Vector3.ZERO)
		"orange":
			var slice := _add(made, Blocks.cylinder_mesh(Vector3(0.05, 0.005, 0.05), "#e8871c r0.5"), Vector3(0, 0.008, 0))
			slice.rotation = Vector3(PI / 2.0, 0, 0)
			var flesh := _add(made, Blocks.cylinder_mesh(Vector3(0.042, 0.006, 0.042), "#f2b04a r0.35"), Vector3(0, 0.008, 0))
			flesh.rotation = Vector3(PI / 2.0, 0, 0)
		"mint":
			for i: int in 7:
				var leaf := _add(made, Shapes.sphere(Vector3(0.017, 0.003, 0.028), Blocks.material("#3f8a3a r0.6"), 8), Vector3(cos(i * 2.4) * 0.011, 0.002 + i * 0.004, sin(i * 2.4) * 0.011))
				leaf.rotation = Vector3(0.5, -i * 2.4 + PI / 2.0, 0)
	return made


static func _add(to: Node3D, mesh: Mesh, at: Vector3) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	to.add_child(node)
	return node


static func _outline(points: Array) -> PackedVector2Array:
	var result := PackedVector2Array()
	for point: Array in points:
		result.append(Vector2(point[0], point[1]))
	return result


## The part of an inside between two heights, with a flat top.
static func _slice(points: Array, from: float, to: float) -> PackedVector2Array:
	var result := PackedVector2Array([Vector2(0, from)])
	result.append(Vector2(_radius(points, from), from))
	for point: Array in points:
		if float(point[1]) > from and float(point[1]) < to:
			result.append(Vector2(point[0], point[1]))
	result.append(Vector2(_radius(points, to), to))
	result.append(Vector2(0, to))
	return result


static func _radius(points: Array, at: float) -> float:
	for i: int in range(1, points.size()):
		if float(points[i][1]) >= at:
			var low: float = points[i - 1][1]
			var high: float = points[i][1]
			return lerpf(points[i - 1][0], points[i][0], clampf(inverse_lerp(low, high, at), 0.0, 1.0) if high > low else 1.0)
	return (points[-1] as Array)[0]


## Gives a glass of something to the player to drink.
static func serve(player: Player, drink: HotelDrink) -> Held:
	var full: float = HotelDrink.data().glasses[drink.glass].ounces
	var glass := HotelGlass.new(drink.glass)
	glass.set_ice(drink.ice)
	glass.fill(drink.volume() / full, drink.color(), 0.004 if drink.has_fizz() else 0.0)
	glass.set_garnish(drink.garnish)
	var verdict := drink.verdict()
	return hand_over(player, glass, verdict.name, verdict.line, drink.color(), 1.0 if drink.volume() > 1.0 else 0.4)


## Puts a filled glass in the player's hand. The first sip gets a remark.
static func hand_over(player: Player, glass: HotelGlass, title: String, line: String, color: Color, strength: float) -> Held:
	var held := Held.new(&"drink", title, Vector3(0.09, glass.height(), 0.09))
	held.add_child(glass)
	held.data = {"level": glass.level, "sips": 0}
	held.pose = Transform3D(Basis.from_euler(Vector3(0.05, 0.4, 0)), Vector3(0.19, -0.27, -0.46))
	var start := glass.level
	held.verb = "Drink" if start > 0.02 else ""
	held.on_use = func(by: Player) -> void:
		if held.data.level <= 0.0:
			return
		held.data.sips += 1
		held.data.level = maxf(float(held.data.level) - start / 4.0, 0.0)
		if held.data.level < 0.01:
			held.data.level = 0.0
		glass.fill(held.data.level, color)
		Sounds.play(by.camera, "slurp", Vector3(0, -0.1, -0.3), -16.0, 0.8)
		if held.data.sips == 1:
			Captions.say(by, line)
			HotelBarTab.add(by, title)
		HotelBarGlow.warm(by, strength * 0.25)
		if held.data.level <= 0.0:
			held.title = "Empty glass"
			held.verb = ""
		Hands.of(by).describe()
	Hands.of(player).take(held)
	return held
