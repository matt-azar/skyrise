extends Prop
## A wall of lollipops. Take one, or set them all spinning.

const Kit := preload("res://game/props/mall/east15/kit.gd")

const ACROSS := 13
const DOWN := 6
const PITCH := Vector2(0.21, 0.24)
const TINTS: Array[Array] = [["#d8443c", "#fbf6ea"], ["#d86c9c", "#f8dce6"], ["#f0b040", "#fbf0c8"], ["#1f8a86", "#c8f4ec"], ["#6a3a8a", "#f0b0d0"], ["#3a5fb0", "#d8ecfc"], ["#5aa860", "#f4f0b0"]]
const TASTES: Array[String] = ["Cherry", "Rose", "Lemon, mostly", "Pine", "Plum", "Blue", "Lawn"]

var _heads: MultiMesh
var _sticks: MultiMesh
var _gone: Dictionary[int, bool] = {}
var _spin: Array[float] = []
var _left := 0.0
var _paint := ShaderMaterial.new()


func _ready() -> void:
	Kit.gather(self)
	_paint.shader = load("res://game/props/mall/east15/lollipops.gdshader") as Shader
	_heads = _set_of(Shapes.sphere(Vector3(0.124, 0.124, 0.03), _paint, 18), true)
	var kit := Kit.new()
	kit.rod(0.004, 0.085, Kit.at(0, -0.1, 0), "#fbf6ea", -1.0, 6)
	_sticks = _set_of(kit.mesh(0.6), false)
	for i: int in ACROSS * DOWN:
		_spin.append(i * 0.7)
		_place(i)
	handle("Take a lollipop", Vector3(ACROSS * PITCH.x, DOWN * PITCH.y, 0.05), Vector3(0, 1.42, 0.12), _take)
	var knob := cylinder(0.05, 0.03, Vector3(ACROSS * PITCH.x / 2.0 + 0.2, 1.35, 0.03), "#d86c9c r0.3")
	knob.rotation.x = PI / 2.0
	var label := words("SPIN", 0.035, Vector3(ACROSS * PITCH.x / 2.0 + 0.2, 1.26, 0.012), Color("4a2246"), "round")
	label.name = "SpinWord"
	handle("Give them a spin", Vector3(0.16, 0.22, 0.12), Vector3(ACROSS * PITCH.x / 2.0 + 0.2, 1.32, 0.05), func(_player: Player) -> void:
		_left = 6.0
		sound("switch", knob.position, -8.0)
		sound("mall_toys_glass", knob.position, -14.0, 0.8))


func _set_of(mesh: Mesh, custom: bool) -> MultiMesh:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.use_custom_data = custom
	many.mesh = mesh
	many.instance_count = ACROSS * DOWN
	var shown := MultiMeshInstance3D.new()
	shown.multimesh = many
	shown.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	add_child(shown)
	return many


static func _at(i: int) -> Vector3:
	return Vector3((i % ACROSS - (ACROSS - 1) / 2.0) * PITCH.x, 2.02 - i / ACROSS * PITCH.y, 0.07)


## Bands of color that run up to a point, like bunting.
static func _tint(i: int) -> int:
	return posmod(i / ACROSS + absi(i % ACROSS - ACROSS / 2), TINTS.size())


func _place(i: int) -> void:
	var size := 0.001 if _gone.has(i) else 1.0
	var pair := TINTS[_tint(i)]
	var place := Transform3D(Basis(Vector3.RIGHT, -0.12).scaled(Vector3.ONE * size), _at(i))
	_heads.set_instance_transform(i, place)
	_sticks.set_instance_transform(i, place)
	_sticks.set_instance_color(i, Color.WHITE)
	_heads.set_instance_color(i, Color(pair[0]).srgb_to_linear())
	var second := Color(pair[1]).srgb_to_linear()
	second.a = _spin[i]
	_heads.set_instance_custom_data(i, second)


func _process(delta: float) -> void:
	if _left <= 0.0:
		return
	_left -= delta
	for i: int in _spin.size():
		var late := (i % ACROSS) * 0.09 + i / ACROSS * 0.05 # It runs along the wall.
		var speed := clampf(6.0 - _left - late, 0.0, 1.0) * clampf(_left - 0.8 + late, 0.0, 1.5)
		_spin[i] = fmod(_spin[i] + delta * speed * 5.0 * (1.0 if i % 2 else -1.0), TAU)
		_place(i)


func _take(player: Player) -> void:
	var from := to_local(player.camera.global_position)
	var way := (global_basis.inverse() * -player.camera.global_basis.z).normalized()
	var best := -1
	var nearest := INF
	for i: int in ACROSS * DOWN:
		var away := (_at(i) - from).cross(way).length()
		if not _gone.has(i) and away < nearest:
			nearest = away
			best = i
	if best < 0:
		_gone.clear()
		for i: int in ACROSS * DOWN:
			_place(i)
		Captions.say(self, "You took the lot. When you look again, they are back.")
		return
	_gone[best] = true
	_place(best)
	sound("mall_toys_tap", _at(best), -14.0, 2.0)
	Hands.of(player).take(_lollipop(_tint(best)))


func _lollipop(tint: int) -> Held:
	var item := Held.new(&"lollipop", "%s lollipop" % TASTES[tint], Vector3(0.12, 0.25, 0.03))
	item.pose = Transform3D(Basis.from_euler(Vector3(0, -0.2, -0.15)), Vector3(0.16, -0.3, -0.42))
	item.mass = 0.05
	var one := MultiMesh.new()
	one.transform_format = MultiMesh.TRANSFORM_3D
	one.use_colors = true
	one.use_custom_data = true
	one.mesh = _heads.mesh
	one.instance_count = 1
	one.set_instance_transform(0, Transform3D.IDENTITY)
	one.set_instance_color(0, Color(TINTS[tint][0]).srgb_to_linear())
	one.set_instance_custom_data(0, Color(Color(TINTS[tint][1]).srgb_to_linear(), 0.0))
	var head := MultiMeshInstance3D.new()
	head.multimesh = one
	head.position.y = 0.19
	head.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	item.add_child(head)
	cylinder(0.004, 0.14, Vector3(0, 0.07, 0), "#fbf6ea r0.6", item)
	item.verb = "Lick"
	item.data = {"licks": 6}
	item.on_use = func(player: Player) -> void:
		item.data.licks -= 1
		Sounds.play(player.camera, "slurp" if item.data.licks > 0 else "crunch", Vector3(0, -0.1, -0.3), -14.0, 1.4)
		if item.data.licks <= 0:
			Captions.say(player, "Gone. The stick has a letter on it. It's an R.")
			Hands.of(player).discard()
		else:
			head.scale = Vector3.ONE * (0.45 + 0.55 * item.data.licks / 6.0)
			if item.data.licks == 5:
				Captions.say(player, TASTES[tint] + ".")
	return item
