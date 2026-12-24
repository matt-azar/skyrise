class_name CathedralCryptPool
extends Prop
## The spring. Its long side runs along x, with the wall and the bird it comes from at +x.
## It can be drawn from, and coins go into it. `drop` makes a ring wherever something lands.

const GROUP := &"cathedral_crypt_pool"
const HALF := Vector2(2.7, 1.09)
const LEVEL := 0.36
const BEAK := Vector3(2.55, 1.18, 0)
const RINGS := 4
const STILL := 5.0 # Seconds until a ring has died away.

## Lights that shine in the water, as [x, y, z, how bright].
@export var lights: Array = []

var _water: ShaderMaterial
var _rings: Array[Vector4] = []
var _next := 0
var _now := 0.0
var _last := -100.0


func _ready() -> void:
	add_to_group(GROUP)
	_water = ShaderMaterial.new()
	_water.shader = load("res://game/props/cathedral/crypt_water.gdshader") as Shader
	_water.set_shader_parameter(&"stone", load("res://art/textures/cathedral_crypt/color.jpg") as Texture2D)
	_water.set_shader_parameter(&"half_size", HALF)
	_water.set_shader_parameter(&"falls", Vector2(BEAK.x, BEAK.z))
	var flames := PackedVector4Array()
	for i: int in 6:
		flames.append(Vector4(lights[i][0], float(lights[i][1]) - LEVEL, lights[i][2], lights[i][3]) if i < lights.size() else Vector4(0, 50, 0, 0))
	_water.set_shader_parameter(&"flames", flames)
	for i: int in RINGS:
		_rings.append(Vector4(0, 0, -100, 0))
	_water.set_shader_parameter(&"rings", PackedVector4Array(_rings))
	var sheet := PlaneMesh.new()
	sheet.size = HALF * 2.0
	sheet.material = _water
	part(sheet, Vector3(0, LEVEL, 0)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var fall := ShaderMaterial.new()
	fall.shader = load("res://game/props/cathedral/crypt_trickle.gdshader") as Shader
	var path := PackedVector3Array()
	for i: int in 13:
		var down := i / 12.0
		path.append(Vector3(BEAK.x - 0.07 * (sqrt(down) - 1.0), lerpf(BEAK.y, LEVEL, down), 0))
	path[0] = Vector3(BEAK.x + 0.07, BEAK.y + 0.015, 0)
	var stream := MeshInstance3D.new()
	stream.mesh = Shapes.tube(path, 0.0085, fall, 7)
	stream.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(stream)
	loop("loop_cathedral_crypt_trickle", Vector3(BEAK.x, LEVEL, 0), -9.0, 20.0).play()
	handle("Reach into the water", Vector3(HALF.x * 2.0, 0.12, HALF.y * 2.0), Vector3(0, LEVEL + 0.07, 0), _reach)
	handle("Drink from the bird", Vector3(0.4, 0.5, 0.5), BEAK + Vector3(0.05, 0.1, 0), func(player: Player) -> void:
		if _fill(player):
			return
		Sounds.play(player, "cathedral_crypt_swallow", Vector3(0, 1.5, 0), -8.0)
		Captions.say(self, "Colder than the pool."))
	set_process(false)


static func of(node: Node) -> CathedralCryptPool:
	return node.get_tree().get_first_node_in_group(GROUP) as CathedralCryptPool


func _reach(player: Player) -> void:
	if _fill(player):
		return
	if Hands.has(self, "cathedral_crypt_coin"):
		Hands.of(player).item.on_use.call(player)
		return
	drop(_under(player), 0.6)
	sound("cathedral_crypt_drip", Vector3(0, LEVEL, 0), -6.0)
	Captions.say(self, "Cold enough to ache. It leaves a little salt on your fingers.")


## Fills what the player carries, if it holds water.
func _fill(player: Player) -> bool:
	var held := Hands.of(player).item
	if held == null or not held.data.has("water"):
		return false
	if held.id == &"cathedral_crypt_dipper":
		for tool: Node in get_tree().get_nodes_in_group(&"cathedral_crypt_dipper"):
			(tool as CathedralCryptTool).fill()
	else:
		held.data["water"] = 1.0
		held.data["filled"] = true
	Hands.of(player).describe()
	drop(_under(player), 1.0)
	sound("cathedral_crypt_dip", Vector3(0, LEVEL, 0), -3.0)
	Captions.say(self, "It fills without a sound of its own.")
	Cathedral.keep(self, "spring")
	return true


## The place on the water the player looks at, or the nearest to it.
func _under(player: Player) -> Vector2:
	var eye := to_local(player.camera.global_position)
	var way := global_basis.inverse() * -player.camera.global_basis.z
	var far := (LEVEL - eye.y) / minf(way.y, -0.08)
	return Vector2(eye.x + way.x * far, eye.z + way.z * far).clamp(-HALF * 0.93, HALF * 0.93)


func landing(player: Player) -> Vector3:
	var at := _under(player)
	return to_global(Vector3(at.x, LEVEL, at.y))


func drop(at: Vector2, strength: float) -> void:
	_rings[_next] = Vector4(at.x, at.y, _now, strength)
	_next = (_next + 1) % RINGS
	_last = _now
	_water.set_shader_parameter(&"rings", PackedVector4Array(_rings))
	set_process(true)


func _process(delta: float) -> void:
	_now += delta
	_water.set_shader_parameter(&"now", _now)
	if _now - _last > STILL:
		set_process(false)
