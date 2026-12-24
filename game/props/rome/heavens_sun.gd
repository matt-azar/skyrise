class_name RomeHeavensSun
extends Prop
## The dawn of act two, scene one: a gilt sun on a stick, behind a row of painted hills.
## Three conspirators do not agree where it comes up, and it goes wherever it is put.

const WIDE := 1.05 # How far it slides each way.
const LOW := 1.02
const HIGH := 1.86
## Where each of them says the day breaks, along the hills.
const SAYS: Array[Array] = [["decius", -0.75, "rome_heavens/decius_east"], ["cinna", 0.0, "rome_heavens/cinna_grey"], ["casca", 0.75, "rome_heavens/casca_sun"]]

var place := Vector2(-0.3, 0.05) # Along, and up from 0 to 1.
var heard: Array[String] = []

var _sun: Node3D
var _light: OmniLight3D
var _sky: ShaderMaterial
var _station: PropStation
var _voice: Voice
var _wait := 0.0


func _ready() -> void:
	_sky = ShaderMaterial.new()
	_sky.shader = load("res://game/props/rome/heavens_dawn.gdshader") as Shader
	var cloth := PlaneMesh.new()
	cloth.orientation = PlaneMesh.FACE_Z
	cloth.size = Vector2(2.9, 1.5)
	cloth.material = _sky
	part(cloth, Vector3(0, 1.72, -0.1))
	_sun = pivot(Vector3.ZERO)
	const GILT := "#d9a53c r0.3 m0.7 g0.55"
	cylinder(0.15, 0.02, Vector3.ZERO, GILT, _sun).rotation.x = PI / 2.0
	for i: int in 16:
		var angle := TAU * i / 16.0
		var long := 0.12 if i % 2 == 0 else 0.075
		var ray := part(Shapes.prism(PackedVector2Array([Vector2(-0.026, 0), Vector2(0.026, 0), Vector2(0.0, long)]), 0.012, Blocks.material(GILT)), Vector3(sin(angle), cos(angle), 0) * 0.155, _sun)
		ray.rotation.z = -angle
	cylinder(0.013, 1.5, Vector3(0, -0.88, -0.01), "#8a5a34 r0.5", _sun)
	RomeHeavensKit.merge(_sun)
	_light = lamp(Vector3(0, 0, 0.35), Color("ffb45a"), 0.0, 3.2, _sun)
	_station = station("Make the sun rise", "W A S D carry the sun     Esc leaves it there", Vector3(2.6, 1.5, 0.4), Vector3(0, 1.3, 0.1), Vector3(0, 1.6, 2.0), Vector3(0, 1.45, 0))
	_station.field_of_view = 62.0
	_voice = Voice.add_to(self, Vector3(0, 1.4, 0.3))
	remember()
	_place()


func _process(delta: float) -> void:
	if not _station.in_use():
		return
	var stick := _station.stick()
	_wait = maxf(_wait - delta, 0.0)
	if stick == Vector2.ZERO:
		return
	place = Vector2(clampf(place.x + stick.x * delta * 0.55, -WIDE, WIDE), clampf(place.y - stick.y * delta * 0.5, 0.0, 1.0))
	_place()
	if place.y > 0.45 and _wait <= 0.0 and not _voice.is_speaking():
		for one: Array in SAYS:
			if absf(place.x - float(one[1])) < 0.24 and not String(one[0]) in heard:
				heard.append(String(one[0]))
				_voice.speak(one[2])
				_wait = 1.0
				if heard.size() == SAYS.size():
					heard.clear()
					var rome := Rome.of(self)
					if rome != null:
						rome.tell(&"dawn")
				break


func _place() -> void:
	_sun.position = Vector3(place.x, lerpf(LOW, HIGH, place.y), -0.05)
	_sun.rotation.z = -place.x * 0.12
	_light.light_energy = 1.1 * smoothstep(0.1, 0.7, place.y)
	_light.visible = place.y > 0.1
	_sky.set_shader_parameter(&"sun", Vector2(place.x, _sun.position.y - 1.72))
	_sky.set_shader_parameter(&"up", place.y)


func capture() -> Dictionary:
	return {"x": place.x, "y": place.y}


func restore(state: Dictionary) -> void:
	place = Vector2(float(state.get("x", place.x)), float(state.get("y", place.y)))
	_place()
