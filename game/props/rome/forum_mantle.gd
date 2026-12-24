class_name RomeForumMantle
extends Prop
## Caesar's mantle, hung on a pole by the bier. Each rent can be looked at, and Antony
## names the three he knows.

const GROUP := &"rome_forum_mantle"
const SIZE := Vector2(1.7, 1.55)
const TOP := 2.0
const NAMED: Array[String] = ["cassius", "casca", "brutus"]
## Across from the left and down from the bar, half its length, and its lean.
const RENTS: Array[Vector4] = [
	Vector4(0.52, 0.56, 0.075, 0.25), Vector4(1.12, 0.3, 0.06, -0.7), Vector4(0.93, 0.79, 0.1, 0.1),
	Vector4(0.34, 0.86, 0.045, 0.9), Vector4(1.3, 0.72, 0.05, 0.4), Vector4(0.72, 1.12, 0.05, -0.3), Vector4(1.16, 1.06, 0.045, 0.2),
	Vector4(0.7, 0.36, 0.035, -0.4), Vector4(0.42, 0.33, 0.03, 0.6), Vector4(1.42, 0.45, 0.032, -0.2), Vector4(0.22, 0.6, 0.03, 0.1), Vector4(0.98, 0.52, 0.035, 1.1), Vector4(1.02, 1.28, 0.03, 0.5), Vector4(0.5, 1.2, 0.03, -0.8),
]
const UNNAMED: Array[String] = ["Nobody has put a name to this one.", "This one had second thoughts.", "Somebody shut his eyes.", "A small knife, and a large opinion."]

var seen: Array[int] = []

var _cloth: ShaderMaterial
var _voice: Voice
var _clear := 0.0


func _ready() -> void:
	add_to_group(GROUP)
	remember()
	_cloth = ShaderMaterial.new()
	_cloth.shader = load("res://game/props/rome/forum_mantle.gdshader") as Shader
	_cloth.set_shader_parameter(&"weave", load("res://art/textures/velvet/color.jpg"))
	var cuts := PackedVector4Array(RENTS)
	_cloth.set_shader_parameter(&"rents", cuts)
	_cloth.set_shader_parameter(&"size", SIZE)
	var node := part(_drape(), Vector3.ZERO)
	node.name = "Cloth"
	_voice = Voice.add_to(self, Vector3(0, 1.6, 0.3))
	for i: int in 7:
		var rent := RENTS[i]
		var at := Vector3(rent.x - SIZE.x / 2.0, TOP - rent.y, 0.07)
		handle("Look at this rent" if i > 2 else ["Look at the rent on the breast", "Look at the rent by the neck", "Look at the longest rent"][i], Vector3(0.17, 0.2, 0.05), at, func(_player: Player) -> void: look_at_rent(i))


func capture() -> Array[int]:
	return seen


func restore(state: Variant) -> void:
	seen.clear()
	for i: Variant in state as Array:
		seen.append(int(i))


func look_at_rent(i: int) -> void:
	if i not in seen:
		seen.append(i)
	point_at(i)
	if i < NAMED.size():
		_voice.speak("rome_forum/" + NAMED[i])
	elif seen.size() == 7:
		Captions.say(self, "Three have names. The rest are only honourable.")
	else:
		Captions.say(self, UNNAMED[i - 3])


## Lights up the edge of a rent for a while.
func point_at(i: int) -> void:
	_cloth.set_shader_parameter(&"shown", i)
	_clear = 4.0
	set_process(true)


## Where to look at it from.
func seen_from() -> Transform3D:
	var eye := Vector3(0.08, 1.6, 1.45)
	return global_transform * Transform3D(Basis.looking_at(Vector3(0.0, 1.4, 0) - eye), eye)


func _process(delta: float) -> void:
	_clear -= delta
	if _clear <= 0.0:
		_cloth.set_shader_parameter(&"shown", -1)
		set_process(false)


## The cloth, thrown over the bar and falling in folds.
func _drape() -> ArrayMesh:
	var across := 56
	var down := 34
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(_cloth)
	for y: int in down + 1:
		for x: int in across + 1:
			var u := float(x) / across
			var v := float(y) / down
			var fall := smoothstep(0.0, 0.5, v)
			var out := sin(u * 23.0 + sin(u * 7.0) * 1.4) * 0.034 * (0.25 + fall) + sin(u * 9.0 + 0.8) * 0.03 * fall
			var side := (u - 0.5) * SIZE.x * (1.0 - 0.1 * sin(v * PI) * absf(u - 0.5) * 2.0)
			var droop := absf(u - 0.5) * absf(u - 0.5) * 0.12 + 0.012 * sin(u * 17.0)
			tool.set_uv(Vector2(u, v))
			tool.add_vertex(Vector3(side, TOP + 0.02 - v * SIZE.y - droop * (0.3 + v), 0.012 + out + 0.02 * fall))
	for y: int in down:
		for x: int in across:
			var i := y * (across + 1) + x
			for k: int in [i, i + 1, i + across + 1, i + 1, i + across + 2, i + across + 1]:
				tool.add_index(k)
	tool.generate_normals()
	return tool.commit()
