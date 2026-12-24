extends Prop
## An advent calendar that knows what day it is. There is one door too many
## for anybody counting, and it is the twenty-fourth.

const Kit := preload("res://game/props/mall/magic/kit.gd")
const SIZE := Vector2(1.52, 0.76)
const ORDER: Array[int] = [2, 4, 14, 11, 10, 17, 18, 9, 8, 1, 5, 24, 15, 16, 12, 3, 22, 20, 21, 7, 6, 19, 13, 23]
const INSIDE: Array[String] = ["a star", "a bell", "a drum", "a candy cane", "a tree", "a mitten", "a bird", "a candle", "a house", "a boot", "a sock", "a rabbit", "a ball", "a train", "a bear", "a moon", "a present", "a snowflake", "a sprig of holly", "a horn", "a kite", "a duck", "a key", "a very small elevator"]
const PRINT := "shader_type spatial;
uniform sampler2D sheet : source_color, filter_linear_mipmap_anisotropic;
varying flat vec2 cell;
void vertex() { cell = INSTANCE_CUSTOM.xy; }
void fragment() {
	vec2 at = cell + UV * vec2(0.125, 0.16666);
	vec3 seen = FRONT_FACING ? texture(sheet, at).rgb : vec3(0.75, 0.7, 0.62);
	ALBEDO = seen;
	EMISSION = seen * 0.12;
	ROUGHNESS = 0.6;
}"

var opened: Array[int] = []

var _doors: MultiMesh
var _handles: Array[Interactable] = []


func _ready() -> void:
	remember()
	var cell := Vector2(SIZE.x / 8.0, SIZE.y / 3.0)
	var back := Kit.Join.new()
	back.box(Vector3(SIZE.x + 0.08, SIZE.y + 0.08, 0.03), Vector3(0, 0, 0.0), "#a8282c r0.5")
	back.paste(SIZE, Kit.paper("advent", 0.15), Vector2i(1, 2), 1, Vector3(0, 0, 0.0165))
	part(back.done(), Vector3.ZERO)
	var material := ShaderMaterial.new()
	material.shader = Shader.new()
	material.shader.code = PRINT
	material.set_shader_parameter(&"sheet", load(Kit.SHEET % "advent"))
	var leaf := QuadMesh.new()
	leaf.size = cell - Vector2(0.004, 0.004)
	leaf.center_offset = Vector3(leaf.size.x / 2.0, 0, 0)
	leaf.material = material
	_doors = MultiMesh.new()
	_doors.transform_format = MultiMesh.TRANSFORM_3D
	_doors.use_custom_data = true
	_doors.mesh = leaf
	_doors.instance_count = 24
	for i: int in 24:
		_doors.set_instance_custom_data(i, Color((i % 8) / 8.0, (i / 8) / 6.0, 0))
		_turn(0.0, i)
		var at := _corner(i) + Vector3(cell.x / 2.0, 0, 0.02)
		_handles.append(handle("Door %d" % ORDER[i], Vector3(cell.x - 0.01, cell.y - 0.01, 0.05), at, func(_player: Player) -> void: _open(i)))
	var leaves := MultiMeshInstance3D.new()
	leaves.multimesh = _doors
	add_child(leaves)


func capture() -> Variant:
	return opened


func restore(state: Variant) -> void:
	opened.clear()
	for number: Variant in state as Array:
		opened.append(int(number))
		_turn(-2.0, int(number))


## In December a door waits for its day. The rest of the year nobody minds.
static func allowed(day: int) -> bool:
	var now := Time.get_date_dict_from_system()
	return int(now.month) != 12 or int(now.day) >= day


func _corner(i: int) -> Vector3:
	return Vector3((i % 8) / 8.0 - 0.5, 0.5 - ((i / 8) + 0.5) / 3.0, 0) * Vector3(SIZE.x, SIZE.y, 0) + Vector3(0.002, 0, 0.019)


func _turn(angle: float, i: int) -> void:
	_doors.set_instance_transform(i, Transform3D(Basis(Vector3.UP, angle), _corner(i)))


func _open(i: int) -> void:
	var day := ORDER[i]
	if opened.has(i):
		Captions.say(self, "Eaten.")
		return
	if not allowed(day):
		sound("wrong", _corner(i), -20.0, 1.5)
		Captions.say(self, "Not until the %d%s. There are rules." % [day, {1: "st", 2: "nd", 3: "rd", 21: "st", 22: "nd", 23: "rd"}.get(day, "th")])
		return
	opened.append(i)
	sound("mall_magic_card", _corner(i), -6.0, 0.8)
	create_tween().tween_method(_turn.bind(i), 0.0, -2.0, 0.35).set_trans(Tween.TRANS_BACK)
	await get_tree().create_timer(0.5, false).timeout
	if day == 24:
		sound("elevator_ding", _corner(i), -10.0, 1.6)
		Captions.say(self, "A very small elevator, in chocolate. The doors are open.")
	else:
		sound("bite", _corner(i), -12.0, 1.3)
		Captions.say(self, "Chocolate: %s. You eat it." % INSIDE[day - 1])
