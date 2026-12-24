class_name RomeCaesarChickens
extends Prop
## The sacred chickens, in a covered basket. If they eat, the gods approve. They can be heard.

const REFUSED: Array[String] = [
	"They look at it. They do not eat.",
	"Silence, and then one cluck. It was not a yes.",
	"One of them pushes a grain back out.",
]
const EATEN: Array[String] = ["They eat so fast that some falls out of their beaks. That is the best omen there is.", "They eat. They would like it known that they always did."]

var fed := 0

var _cover: Node3D
var _grain: MultiMeshInstance3D
var _wait := 4.0
var _luck := RandomNumberGenerator.new()


func _ready() -> void:
	_cover = pivot(Vector3(0, 0.62, 0))
	var cloth := part(RomeCaesarHouse.curtain(0.78, 0.36, 5, 0.02), Vector3(0, -0.34, 0.33), _cover)
	cloth.material_override = _linen()
	var over := part(Blocks.rounded_mesh(Vector3(0.8, 0.03, 0.66), 0.012, "#8a7550 r0.9"), Vector3(0, 0.015, 0), _cover)
	over.name = "Over"
	_grain = MultiMeshInstance3D.new()
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = Shapes.sphere(Vector3(0.011, 0.007, 0.007), Blocks.material("#d3b05c r0.7"), 6)
	many.instance_count = 60
	for i: int in 60:
		many.set_instance_transform(i, Transform3D(Basis(Vector3.UP, _luck.randf() * TAU), Vector3(_luck.randfn(0, 0.2), 0.006, 0.56 + _luck.randfn(0, 0.07))))
	_grain.multimesh = many
	_grain.visible = false
	_grain.visibility_range_end = 9.0
	add_child(_grain)
	handle("Throw grain to the sacred chickens", Vector3(0.86, 0.7, 0.74), Vector3(0, 0.36, 0), func(_player: Player) -> void: feed())
	remember()


func _linen() -> ShaderMaterial:
	var linen := RomeCaesarHouse.painted("cloth")
	linen.set_shader_parameter(&"dye", Color("a08a62"))
	return linen


func feed() -> void:
	fed += 1
	var eat := RomeCaesarHouse.has_heart(self)
	_grain.visible = true
	sound("rome_caesar_grain", Vector3(0, 0.1, 0.5), -6.0)
	await get_tree().create_timer(0.9, false).timeout
	if not is_inside_tree():
		return
	_stir(6 if eat else 2)
	sound("rome_caesar_peck" if eat else "rome_caesar_cluck_%d" % (fed % 3 + 1), Vector3(0, 0.4, 0.2), -4.0)
	var say: Array[String] = EATEN if eat else REFUSED
	Captions.say(self, say[(fed - 1) % say.size()], 4.4)
	RomeCaesarHouse.omen(self, "grain", "They ate." if eat else "They would not eat.")
	await get_tree().create_timer(3.0, false).timeout
	if is_inside_tree() and eat:
		_grain.visible = false


func _stir(times: int) -> void:
	var shake := create_tween()
	for i: int in times:
		shake.tween_property(_cover, "rotation:z", _luck.randf_range(-0.03, 0.03), 0.09)
		shake.parallel().tween_property(_cover, "position:y", 0.62 + _luck.randf_range(0.0, 0.012), 0.09)
	shake.tween_property(_cover, "rotation:z", 0.0, 0.12)
	shake.parallel().tween_property(_cover, "position:y", 0.62, 0.12)


func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = _luck.randf_range(7.0, 19.0)
	var camera := get_viewport().get_camera_3d()
	if camera != null and camera.global_position.distance_to(global_position) < 9.0:
		sound("rome_caesar_cluck_%d" % _luck.randi_range(1, 3), Vector3(0, 0.4, 0), -12.0, _luck.randf_range(0.94, 1.06))
		_stir(2)


func capture() -> Dictionary:
	return {"fed": fed}


func restore(state: Dictionary) -> void:
	fed = int(state.get("fed", 0))
	_grain.visible = fed > 0
