extends ScreenStation
## A desk computer running SkyOS. The desktop is only built when somebody first
## uses it. Until then a computer that is on shows whose it is, and one that is
## off costs nothing.

## Makes up for what the camera's film look takes off a white screen.
const BRIGHTNESS := 1.2
const KEYBOARD := Vector3(0, -0.35, 0.24)

## Whose computer this is, from data/skyos/profiles.json. Empty finds the person
## who sits here.
@export var profile := ""
@export var starts_off := false

var os: SkyOS

var _sign_in: Control
var _clock: Timer
var _last_key := 0
var _is_going := false


func _init() -> void:
	super()
	prompt = "Use computer"


func _ready() -> void:
	pixels = Vector2i(1280, 800)
	starts_dark = starts_off
	if profile.is_empty():
		profile = SkyOS.user_at(_place())
	if starts_off:
		prompt = "Switch on computer"
	super()


## The floor and the prop's name, such as "office/CubicleComputers_1_1".
func _place() -> String:
	var floors := FloorManager.containing(self)
	var floor_id := String(Building.stop_at(floors.level).get("floor", "")) if floors != null else ""
	return floor_id + "/" + String(get_parent().name)


func use(by: Player) -> void:
	# Zooms so that the whole screen just fits the window.
	var window := get_viewport().get_visible_rect().size
	var half := maxf(screen_size.y, screen_size.x * window.y / maxf(window.x, 1.0)) / 2.0 * 1.07
	field_of_view = rad_to_deg(2.0 * atan(half / view_distance))
	super(by)


func light_up() -> void:
	if viewport != null:
		return
	super()
	var glass := ((get_node(^"Glass") as MeshInstance3D).mesh as QuadMesh).material as StandardMaterial3D
	glass.albedo_color = Color(BRIGHTNESS, BRIGHTNESS, BRIGHTNESS)


func _make_interface() -> Control:
	_sign_in = SkyOS.make_sign_in(profile, pixels)
	return _sign_in


func _begin() -> void:
	var was_dark := viewport == null
	super()
	if os == null:
		os = SkyOS.new()
		os.set_up(profile, station_key(), self, pixels)
		os.sounded.connect(func(id: String, volume_db: float, pitch: float) -> void:
			Sounds.play(self, id, Vector3.ZERO, volume_db, pitch))
		os.switched_off.connect(go_dark, CONNECT_DEFERRED)
		viewport.add_child(os)
		_sign_in.queue_free()
		_sign_in = null
		os.start_up(1.7 if was_dark else 0.7)
		if was_dark:
			Sounds.play(self, "button", Vector3(0, -0.18, 0.02), -10.0, 1.3)
	prompt = "Use computer"
	if _clock != null:
		_clock.stop()
	os.wake()


func _finish() -> void:
	os.rest()
	super()
	if not _is_going:
		_keep_time()


func _exit_tree() -> void:
	_is_going = true
	super()


func go_dark() -> void:
	super()
	os = null
	if _clock != null:
		_clock.stop()
	prompt = "Switch on computer"


## Redraws a computer left on once a minute, so that its clock stays right.
func _keep_time() -> void:
	if _clock == null:
		_clock = Timer.new()
		_clock.one_shot = true
		_clock.timeout.connect(func() -> void:
			os.tick()
			viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
			_keep_time())
		add_child(_clock)
	_clock.start(60.5 - fmod(Time.get_unix_time_from_system(), 60.0))


func _station_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index <= MOUSE_BUTTON_MIDDLE:
		Sounds.play(self, "mouse_click", KEYBOARD + Vector3(0.32, 0, 0), -10.0, randf_range(0.95, 1.05))
	elif event is InputEventKey and event.pressed and not event.echo:
		# Several keys at once make one sound.
		if Time.get_ticks_msec() - _last_key > 25:
			_last_key = Time.get_ticks_msec()
			Sounds.play(self, "key_tap", KEYBOARD, -9.0, randf_range(0.88, 1.12))
	super(event)
