extends Prop
## The big hanging globe and its console. A and D spin it, W and S tip it, and
## E and Q change which world it is.

const RADIUS := 1.3
const CENTER := Vector3(0, 1.95, 0)
const EYE := Vector3(0, 1.7, 3.35)
const CLOSE := Vector3(0, 1.98, 2.2)
const TEXTURES := "res://art/textures/museum_%s/color.jpg"
const SUN := Vector3(-0.75, 0.25, 0.6)
## New York, in degrees east and north.
const HOME := Vector2(-73.98, 40.76)
const FACING := 0.96 # How squarely New York must face the console.
const HUSH := 3.0
const OUT_SECONDS := 20.0
const FADE := 1.4
## Name, map, whether it has clouds, whether it is night, the glow in the room, the air at its edge.
const WORLDS: Array[Array] = [
	["Earth", "earth", 1.0, 0.0, "9db8e8", "4d80e6"],
	["Earth at night", "earth", 0.0, 1.0, "4a5a9a", "26407a"],
	["Warmth of the sea", "sea_warmth", 0.0, 0.0, "e8925a", "806050"],
	["The Moon", "moon", 0.0, 0.0, "d8d4cc", "000000"],
	["Mars", "mars", 0.0, 0.0, "e09a70", "704030"],
	["Venus, by radar", "venus", 0.0, 0.0, "f0a040", "a06020"],
	["Jupiter", "jupiter", 0.0, 0.0, "d8c0a0", "605040"],
]

var world := 0
var turn := -deg_to_rad(286.0)
var tip := 0.35
var speed := 0.0
## How many of the city lights are out, from 0 to 1.
var out_part := 0.0

var _globe: MeshInstance3D
var _lamp: OmniLight3D
var _station: PropStation
var _paint: ShaderMaterial
var _name: Label3D
var _hum: AudioStreamPlayer3D
var _watched := 0.0
var _lean := 0.0
var _sunlit := true
var _glow := 1.0
var _drift := 0.0
var _changing: Tween


func _ready() -> void:
	remember()
	add_to_group(&"museum_house_lights")
	_paint = ShaderMaterial.new()
	_paint.shader = load("res://game/props/museum/globe/globe.gdshader") as Shader
	for id: String in ["earth", "city_lights", "clouds"]:
		_paint.set_shader_parameter(id, load(TEXTURES % id))
		await FloorManager.breathe(self)
	_paint.set_shader_parameter("home", _direction(HOME))
	var ball_mesh := SphereMesh.new()
	ball_mesh.radius = RADIUS
	ball_mesh.height = RADIUS * 2.0
	ball_mesh.radial_segments = 96
	ball_mesh.rings = 48
	ball_mesh.material = _paint
	_globe = part(ball_mesh, CENTER)
	_globe.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_lamp = lamp(CENTER, Color.WHITE, 1.6, 6.5)
	_lamp.light_specular = 0.0
	var guard := CollisionShape3D.new()
	var round_shape := CylinderShape3D.new()
	round_shape.radius = 1.72
	round_shape.height = 3.6
	guard.shape = round_shape
	guard.position.y = 1.8
	add_child(guard)
	_station = station("Use the globe", "[A] [D]  Spin     [W] [S]  Tip     [E] [Q]  Change world     [Shift]  Lean in     [F]  Sunlight",
			Vector3(1.0, 0.5, 0.5), Vector3(0, 1.0, 2.4), EYE, CENTER)
	_station.field_of_view = 58.0
	_station.pressed.connect(_on_pressed)
	_name = words("", 0.036, Vector3(0, 1.106, 2.45), Color("ffcf87"), "serif")
	_name.rotation_degrees.x = -62.0
	_hum = loop("loop_museum_globe", CENTER, -17.0, 9.0)
	_hum.play()
	_show_world(world, true)
	_place()


func _process(delta: float) -> void:
	var push := _station.stick()
	if push != Vector2.ZERO:
		speed = move_toward(speed, push.x * 1.3, delta * 1.8)
		tip = clampf(tip + push.y * delta * 0.7, -1.2, 1.2)
	elif _station.in_use() or out_part > 0.0:
		speed *= exp(-0.9 * delta)
	else:
		speed = move_toward(speed, 0.05, delta * 0.1) # Left alone, it keeps turning.
	turn = wrapf(turn + speed * delta, -PI, PI)
	_drift = wrapf(_drift + delta * 0.0004, 0.0, 1.0)
	var close := 1.0 if _station.in_use() and Input.is_action_pressed(&"sprint") else 0.0
	_lean = move_toward(_lean, close, delta * 1.6)
	if _station.in_use():
		var eye := to_global(EYE.lerp(CLOSE, smoothstep(0.0, 1.0, _lean)))
		_station.aim(Transform3D(Basis.looking_at(to_global(CENTER) - eye), eye))
	_go_dark(delta)
	_place()


## Changes to another world.
func change(step: int) -> void:
	world = wrapi(world + step, 0, WORLDS.size())
	out_part = 0.0
	_watched = 0.0
	sound("museum_relay", Vector3(0, 1.0, 2.4), -8.0)
	Captions.say(self, WORLDS[world][0], 2.5)
	_show_world(world, false)


## Part of dimming the room for the star show.
func dim(amount: float, seconds: float) -> void:
	create_tween().tween_property(self, "_glow", lerpf(0.05, 1.0, sqrt(amount)), seconds)


## 1 when New York is square to the console, falling to -1 behind.
func home_facing() -> float:
	return (_globe.basis.orthonormalized() * _direction(HOME)).dot((EYE - CENTER).normalized())


func face_home() -> void:
	turn = -_longitude_turn(HOME.x)
	tip = deg_to_rad(HOME.y)
	speed = 0.0
	_place()


func capture() -> Dictionary:
	return {"world": world, "turn": turn, "tip": tip, "sun": _sunlit}


func restore(state: Dictionary) -> void:
	world = clampi(int(state.get("world", 0)), 0, WORLDS.size() - 1)
	turn = state.get("turn", turn)
	tip = state.get("tip", tip)
	_sunlit = state.get("sun", true)
	_show_world(world, true)
	_place()


func _go_dark(delta: float) -> void:
	if world != 1:
		return
	if out_part <= 0.0:
		var watching := _station.in_use() and home_facing() > FACING and absf(speed) < 0.4
		_watched = _watched + delta if watching else 0.0
		if _watched < HUSH:
			return
	out_part = minf(out_part + delta / OUT_SECONDS, 1.0)


func _place() -> void:
	_globe.basis = Basis(Vector3.RIGHT, tip) * Basis(Vector3.UP, turn)
	_paint.set_shader_parameter("sun", _globe.basis.inverse() * SUN)
	_paint.set_shader_parameter("sunlit", 1.0 if _sunlit and world != 1 else 0.0)
	_paint.set_shader_parameter("drift", _drift)
	_paint.set_shader_parameter("out_part", out_part)
	_paint.set_shader_parameter("glow", _glow)
	_lamp.light_energy = 1.6 * _glow * (1.0 - 0.96 * out_part) * (0.45 if world == 1 else 1.0)
	_hum.volume_db = lerpf(-17.0, -60.0, out_part)


func _show_world(index: int, at_once: bool) -> void:
	var entry := WORLDS[index]
	var map := load(TEXTURES % entry[1]) as Texture2D
	var kind := Vector2(entry[2], entry[3])
	_name.text = entry[0]
	if _changing != null and _changing.is_running():
		_changing.kill()
		_settle()
	_paint.set_shader_parameter("map_b", map)
	_paint.set_shader_parameter("kind_b", kind)
	if at_once:
		_lamp.light_color = Color(String(entry[4]))
		_paint.set_shader_parameter("air", Color(String(entry[5])))
		_settle()
		return
	_changing = create_tween()
	_changing.tween_method(func(share: float) -> void: _paint.set_shader_parameter("blend", share), 0.0, 1.0, FADE)
	_changing.parallel().tween_property(_lamp, "light_color", Color(String(entry[4])), FADE)
	_changing.parallel().tween_method(func(tint: Color) -> void: _paint.set_shader_parameter("air", tint),
			_paint.get_shader_parameter("air"), Color(String(entry[5])), FADE)
	_changing.tween_callback(_settle)


## Makes the world being faded to the one that is shown.
func _settle() -> void:
	_paint.set_shader_parameter("map_a", _paint.get_shader_parameter("map_b"))
	_paint.set_shader_parameter("kind_a", _paint.get_shader_parameter("kind_b"))
	_paint.set_shader_parameter("blend", 0.0)


func _on_pressed(event: InputEvent) -> void:
	if event.is_action_pressed(&"interact"):
		change(1)
	elif event.is_action_pressed(&"extra"):
		change(-1)
	elif event is InputEventKey and event.is_pressed() and not event.is_echo() \
			and (event as InputEventKey).physical_keycode == KEY_F:
		_sunlit = not _sunlit
		sound("museum_relay", Vector3(0, 1.0, 2.4), -10.0, 1.2)


## How far around the mesh a longitude is. Its seam, at 180 degrees, starts at +Z.
static func _longitude_turn(longitude: float) -> float:
	return deg_to_rad(longitude + 180.0)


static func _direction(place: Vector2) -> Vector3:
	var around := _longitude_turn(place.x)
	var up := deg_to_rad(place.y)
	return Vector3(sin(around) * cos(up), sin(up), cos(around) * cos(up))
