extends Prop
## A globe to spin, and to stop with a finger. It lights up from inside.

const MIDDLE := Vector3(0, 0.98, 0)
const RADIUS := 0.29
## What a finger on it finds, by the degrees east where each stretch ends.
const PLACES: Array[Array] = [
	[-150, "The Pacific. Nobody for two thousand miles."], [-122, "Still the Pacific. It is mostly this."], [-88, "The plains. One farmhouse, one lamp."],
	[-68, "Here. This building, nearly."], [-20, "The Atlantic. One ship, dressed for dinner."], [12, "Europe, asleep."], [40, "Somewhere it is already Friday."],
	[80, "A night train crossing the steppe."], [110, "Mountains. A light in one of them."], [150, "A harbor, with all its lamps on."], [181, "The Pacific again. You could just leave it here."],
]

var is_lit := false

var _ball: Node3D
var _sphere: Interactable
var _paint: StandardMaterial3D
var _light: OmniLight3D
var _speed := 0.0
var _moving := false


func _ready() -> void:
	remember()
	var tilt := pivot(MIDDLE)
	tilt.rotation.z = deg_to_rad(-23.4)
	_ball = pivot(Vector3.ZERO, tilt)
	_ball.rotation.y = -1.3
	var mesh := SphereMesh.new()
	mesh.radius = RADIUS
	mesh.height = RADIUS * 2
	_paint = StandardMaterial3D.new()
	_paint.albedo_texture = load("res://art/textures/penthouse_globe/color.jpg") as Texture2D
	_paint.roughness = 0.35
	_paint.emission_texture = _paint.albedo_texture
	_paint.emission_energy_multiplier = 0.6
	mesh.material = _paint
	part(mesh, Vector3.ZERO, _ball)
	_light = lamp(MIDDLE + Vector3(0, 0.05, 0.4), Color("ffc07a"), 0.0, 2.4)
	_light.visible = false
	_sphere = handle("Spin the globe", Vector3(0.44, 0.44, 0.5), MIDDLE, _on_spin)
	handle("Light the globe", Vector3(0.2, 0.16, 0.2), Vector3(0, 0.47, 0.06), func(_player: Player) -> void:
		sound("click", Vector3(0, 0.5, 0), -10.0)
		_set_lit(not is_lit)).name = "Switch"
	set_process(false)


func capture() -> Variant:
	return [is_lit, _ball.rotation.y]


func restore(state: Variant) -> void:
	_set_lit(bool(state[0]))
	_ball.rotation.y = float(state[1])


func _set_lit(now: bool) -> void:
	is_lit = now
	_paint.emission_enabled = now
	_light.visible = now
	_light.light_energy = 0.7 if now else 0.0
	(get_node(^"Switch") as Interactable).prompt = "Turn off the globe" if now else "Light the globe"


func _on_spin(_player: Player) -> void:
	if _moving:
		_stop()
		return
	_moving = true
	_speed = randf_range(5.0, 9.0)
	_sphere.prompt = "Stop it with a finger"
	sound("penthouse_library_globe", MIDDLE, -8.0)
	set_process(true)


func _process(delta: float) -> void:
	_ball.rotate_y(_speed * delta)
	_speed *= exp(-0.42 * delta)
	if _speed < 0.12:
		_moving = false
		_speed = 0.0
		_sphere.prompt = "Spin the globe"
		set_process(false)


func _stop() -> void:
	_speed = 0.0
	sound("penthouse_study_tap", MIDDLE, -14.0, 0.6)
	Captions.say(self, place())


## What lies on the side toward the reader.
func place() -> String:
	var east := fposmod(-_ball.rotation.y / TAU, 1.0) * 360.0 - 180.0
	for stretch: Array in PLACES:
		if east < float(stretch[0]):
			return stretch[1]
	return PLACES[-1][1]
