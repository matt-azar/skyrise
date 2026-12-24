class_name HauntedCrystalBall
extends Prop
## A crystal ball that looks into other rooms of the house, as they are now. Its
## camera only runs while somebody gazes. The player's side is +Z.

const RADIUS := 0.105
const MIDDLE := Vector3(0, 1.0, 0)
const PIXELS := 384

var place := -1

var _paint: ShaderMaterial
var _station: PropStation
var _window: SubViewport
var _eye: Camera3D
var _tween: Tween
var _hum: AudioStreamPlayer3D


func _ready() -> void:
	_paint = ShaderMaterial.new()
	_paint.shader = load("res://game/props/haunted/parlor/crystal_ball.gdshader") as Shader
	part(HauntedShapes.sphere(Vector3.ONE * RADIUS * 2.0, _paint, 40), MIDDLE)
	_hum = loop("loop_haunted_parlor_ball", MIDDLE, -14.0, 8.0)
	_station = station("Gaze into the ball", "[A] [D]  Look elsewhere      [Esc]  Look away", Vector3(0.24, 0.24, 0.24), MIDDLE, MIDDLE + Vector3(0, 0.07, 0.34), MIDDLE)
	_station.field_of_view = 50.0
	_station.began.connect(_wake)
	_station.finished.connect(_sleep)
	_station.pressed.connect(_on_pressed)


func _on_pressed(event: InputEvent) -> void:
	if event.is_action_pressed(&"right") or event.is_action_pressed(&"fire"):
		look(1)
	elif event.is_action_pressed(&"left"):
		look(-1)


func _wake() -> void:
	_window = SubViewport.new()
	_window.size = Vector2i.ONE * PIXELS
	_window.msaa_3d = Viewport.MSAA_DISABLED
	_window.positional_shadow_atlas_size = 0
	_window.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_window)
	_eye = Camera3D.new()
	_eye.fov = 74.0
	_eye.far = 40.0
	_window.add_child(_eye)
	_paint.set_shader_parameter(&"scene", _window.get_texture())
	_hum.play()
	look(1)


func _sleep() -> void:
	if _tween != null:
		_tween.kill()
	_paint.set_shader_parameter(&"peek", 0.0)
	_paint.set_shader_parameter(&"awake", 0.0)
	_paint.set_shader_parameter(&"scene", null)
	_hum.stop()
	_window.queue_free()
	_window = null


## Turns the fog over and finds the next room in it.
func look(step: int) -> void:
	var places: Array = HauntedParlorArt.words().ball
	place = posmod(place + step, places.size())
	if _tween != null:
		_tween.kill()
	_paint.set_shader_parameter(&"awake", 1.0)
	_tween = create_tween()
	_tween.tween_method(_peek, float(_paint.get_shader_parameter(&"peek") if _paint.get_shader_parameter(&"peek") != null else 0.0), 0.0, 0.35)
	_tween.tween_callback(_go)
	_tween.tween_interval(0.35)
	_tween.tween_method(_peek, 0.0, 1.0, 1.3)


func _peek(amount: float) -> void:
	_paint.set_shader_parameter(&"peek", amount)


func _go() -> void:
	var house := HauntedHouse.of(self)
	if house == null or _window == null:
		return
	var there: Dictionary = (HauntedParlorArt.words().ball as Array)[place]
	var lift := Building.lift("haunted_house", int(there.storey))
	var home := house.get_parent() as Node3D
	var from := home.to_global(Vector3(there.at[0], float(there.at[1]) + lift, there.at[2]))
	_eye.look_at_from_position(from, home.to_global(Vector3(there.to[0], float(there.to[1]) + lift, there.to[2])))
	Captions.say(self, String(there.name), 4.0)
	house.tell(&"crystal", {"place": there.name})
