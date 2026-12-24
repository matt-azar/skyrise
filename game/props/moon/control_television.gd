extends Prop
## The set the crew watched it on. The pictures are NASA's own, of that evening.
## They came in upside down at first, as they really did, so there is a switch.

const FILM := "res://art/textures/moon_control/moonwalk.ogv"
const GLASS := Vector3(-0.09, 1.09, 0.262)
const NEAR := 7.0
const WATCHED := 6.0 # Seconds.

var on := true
var upright := false

var net: MoonControl

var _film: VideoStreamPlayer
var _screen: ShaderMaterial
var _power: Interactable
var _knob: Node3D
var _flip: MoonControlToggle
var _seen := 0.0


func _ready() -> void:
	remember()
	var glass := QuadMesh.new()
	glass.size = Vector2(0.56, 0.42)
	_screen = ShaderMaterial.new()
	_screen.shader = load("res://game/props/moon/control_screen.gdshader")
	glass.material = _screen
	part(glass, GLASS)
	_knob = pivot(Vector3(0.29, 1.2, 0.262))
	cylinder(0.026, 0.024, Vector3(0, 0, 0.012), "#b4b9bb r0.38 m0.75", _knob).rotation.x = PI / 2.0
	box(Vector3(0.005, 0.022, 0.003), Vector3(0, 0.012, 0.025), "#2a2d2e r0.7", _knob)
	_power = handle("", Vector3(0.12, 0.14, 0.08), Vector3(0.29, 1.2, 0.28), func(_who: Player) -> void:
		on = not on
		sound("moon_control_detent", GLASS)
		_show())
	_power.name = "Power"
	_flip = MoonControlToggle.add(self, self, "FLIP", Vector3(0.29, 1.03, 0.262), false, func(now: bool) -> void:
		upright = now
		_show())
	words("Are they\nupside down?\nFlip this.\n- Ed", 0.021, Vector3(0.292, 0.93, 0.2645), Color("25356b"), "hand")
	_film = VideoStreamPlayer.new()
	_film.stream = load(FILM) as VideoStream
	_film.loop = true
	_film.bus = Sounds.ROOM_BUS
	_film.hide() # Only its picture is wanted.
	add_child(_film)
	Sounds.set_up()
	_show()
	FloorManager.when_complete(func() -> void: net = MoonControl.of(self))


func capture() -> Variant:
	return {"on": on, "upright": upright}


func restore(state: Variant) -> void:
	on = bool(state.get("on", true))
	upright = bool(state.get("upright", false))
	_flip.flip(upright)
	_show()


func _show() -> void:
	_power.prompt = "Turn off the television" if on else "Turn on the television"
	_knob.rotation.z = -0.9 if on else 0.4
	_screen.set_shader_parameter(&"upright", 1.0 if upright else 0.0)
	_screen.set_shader_parameter(&"lit", 1.0 if on else 0.0)
	if not on:
		_film.stop()


func _process(delta: float) -> void:
	if not on:
		return
	var camera := get_viewport().get_camera_3d()
	var away := camera.global_position.distance_to(to_global(GLASS)) if camera != null else 99.0
	if away > NEAR:
		_film.paused = true
		return
	if not _film.is_playing():
		_film.play()
	_film.paused = false
	_film.volume_db = lerpf(-9.0, -34.0, clampf((away - 1.0) / (NEAR - 1.5), 0.0, 1.0))
	_screen.set_shader_parameter(&"picture", _film.get_video_texture())
	_screen.set_shader_parameter(&"quality", lerpf(0.25, 1.0, net.hearing()) if net != null else 1.0)
	var facing := camera.global_basis.z.dot(global_basis.z)
	if upright and away < 3.6 and facing > 0.75:
		_seen += delta
		if _seen > WATCHED:
			MoonBase.enter(self, "television")
