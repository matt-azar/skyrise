class_name CathedralPipesLong
extends Prop
## A pipe for the front, lying on trestles to be polished. Each rub brings up more of the shine, and a voice sent
## in at the foot comes back an octave late.

const LONG := 3.9
const HIGH := 0.92
const RUBS := 6

var rubs := 1

var _sheen: ShaderMaterial


func _ready() -> void:
	remember()
	var parts := CathedralPipesKit.meshes()
	_sheen = (Blocks.material("cathedral_pipes_tin") as ShaderMaterial).duplicate() as ShaderMaterial
	var lying := pivot(Vector3(-LONG / 2.0 + 0.1, HIGH, 0))
	lying.rotation = Vector3(0, 0, -PI / 2.0)
	var mouth := part(parts["mouth"], Vector3.ZERO, lying)
	mouth.scale = Vector3(0.25, 0.2, 0.25)
	mouth.rotation.y = PI / 2.0 # Mouth up
	mouth.set_surface_override_material(0, _sheen)
	var tube_part := part(parts["tube"], Vector3(0, 0.436, 0), lying)
	tube_part.scale = Vector3(0.25, LONG - 1.05, 0.25)
	tube_part.set_surface_override_material(0, _sheen)
	var rag := handle("Polish the pipe", Vector3(2.4, 0.34, 0.36), Vector3(0.5, HIGH, 0), func(_player: Player) -> void: _rub())
	rag.name = "Polish"
	handle("Speak into the foot", Vector3(0.4, 0.3, 0.3), Vector3(-LONG / 2.0 - 0.35, HIGH, 0), func(_player: Player) -> void:
		sound("cathedral_pipes_blow_deep", Vector3(-1.0, HIGH, 0), -8.0, 1.12)
		Captions.say(self, "You say hello. It thinks about it, and says it lower.", 3.5))
	_show()


func capture() -> Variant:
	return rubs


func restore(state: Variant) -> void:
	rubs = int(state)
	_show()


func _rub() -> void:
	sound("cathedral_pipes_plane", Vector3(0, HIGH, 0), -16.0, 0.7)
	if rubs >= RUBS:
		Captions.say(self, "You can see the windows in it, and somebody holding a rag.", 3.0)
		return
	rubs += 1
	_show()


func _show() -> void:
	var done := float(rubs) / RUBS
	_sheen.set_shader_parameter("tint", Color("6f747b").lerp(Color("d6dade"), done))
	_sheen.set_shader_parameter("shine", lerpf(0.2, 1.15, done))
	_sheen.set_shader_parameter("roughness", lerpf(0.6, 0.2, done))
