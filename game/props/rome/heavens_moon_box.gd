class_name RomeHeavensMoonBox
extends Prop
## The moon box: a lantern with a round window of oiled linen, and a black shutter that
## makes the moon wax and wane. The moon on the firmament follows it.

const NAMES: Array[String] = ["No moon", "A new moon", "Half a moon", "More than half", "The full moon, for the Ides", "Less than it was", "Half a moon, going", "The last of the moon"]

var step := 4
var shining := true

var _paint: ShaderMaterial
var _light: OmniLight3D
var _crank: Node3D
var _lit: Interactable


func _ready() -> void:
	_paint = ShaderMaterial.new()
	_paint.shader = load("res://game/props/rome/heavens_moon_box.gdshader") as Shader
	var face := PlaneMesh.new()
	face.orientation = PlaneMesh.FACE_Z
	face.size = Vector2(0.44, 0.44)
	face.material = _paint
	part(face, Vector3(0, 1.36, 0.176))
	_light = lamp(Vector3(0, 1.36, 0.45), Color("ffeecb"), 0.5, 2.6)
	_crank = pivot(Vector3(0.3, 1.36, 0))
	RomeHeavensKit.bar(self, Vector3.ZERO, Vector3(0, 0.12, 0), Vector2(0.02, 0.02), "#34322f r0.6 m0.6", _crank)
	cylinder(0.016, 0.09, Vector3(0.04, 0.12, 0), "#8a5a34 r0.5", _crank).rotation.z = PI / 2.0
	handle("Turn the moon", Vector3(0.5, 0.5, 0.36), Vector3(0, 1.36, 0.05), func(_player: Player) -> void: _turn())
	_lit = handle("", Vector3(0.4, 0.22, 0.36), Vector3(0, 0.98, 0.05), func(_player: Player) -> void:
		shining = not shining
		sound("rome_light" if shining else "rome_snuff", Vector3(0, 1.3, 0), -8.0)
		_show(true))
	remember()
	FloorManager.when_complete(_show.bind(false))


func _turn() -> void:
	step = (step + 1) % 8
	sound("rome_heavens_tick", Vector3(0, 1.3, 0), -6.0)
	create_tween().tween_property(_crank, "rotation:x", _crank.rotation.x + TAU / 4.0, 0.3)
	Captions.say(self, NAMES[step] + ".", 2.5)
	_show(true)


func _show(tell: bool) -> void:
	_paint.set_shader_parameter(&"phase", step / 8.0)
	_paint.set_shader_parameter(&"lit", 1.0 if shining else 0.0)
	_light.visible = shining and step != 0
	_light.light_energy = 0.5 * (0.5 - 0.5 * cos(TAU * step / 8.0))
	_lit.prompt = "Put out the moon" if shining else "Light the moon"
	var heavens := RomeHeavens.of(self)
	if heavens != null and tell:
		heavens.set_moon(step / 8.0, shining)


func capture() -> Dictionary:
	return {"step": step, "shining": shining}


func restore(state: Dictionary) -> void:
	step = int(state.get("step", step)) % 8
	shining = bool(state.get("shining", shining))
	_show(false)
