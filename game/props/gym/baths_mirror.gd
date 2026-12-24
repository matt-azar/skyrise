extends Prop
## The long mirror by the showers. Hot water fogs it, and then a finger can write
## on it. Written on and left alone, it writes one word back.

@export var size := Vector2(2.2, 0.9)

const DOTS := Vector2i(352, 144)
const BRUSH := 5
const CLEARS_IN := 100.0
const STORY := "gym.baths.mirror"

var fog := 0.0
var ink := 0 ## Dots drawn since it was last clear.

var _showers: Dictionary[Node, bool] = {}
var _glass: ShaderMaterial
var _sheet: Image
var _drawn: ImageTexture
var _finger := Vector2.ZERO
var _last := Vector2(-1, -1)
var _station: PropStation
var _wipe: Interactable
var _word: Label3D
var _secret: Label3D
var _answering := false
var _squeak := 0.0


func _ready() -> void:
	add_to_group(GymBaths.MIRRORS)
	remember()
	var pane := QuadMesh.new()
	pane.size = size
	pane.material = Blocks.material("#8c9698 r0.05 m1")
	part(pane, Vector3(0, 0, 0.022))
	_sheet = Image.create_empty(DOTS.x, DOTS.y, false, Image.FORMAT_L8)
	_drawn = ImageTexture.create_from_image(_sheet)
	_glass = GymBaths.shader("fog", {"waves": GymBaths.picture("waves"), "drawn": _drawn})
	var cover := QuadMesh.new()
	cover.size = size
	cover.material = _glass
	part(cover, Vector3(0, 0, 0.024)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Somebody else's finger, some other day. It opens locker 9.
	_secret = _label(GymBaths.data().mirror.old, 0.13, Vector3(-size.x * 0.3, size.y * 0.24, 0.0255))
	_word = _label("", 0.24, Vector3(size.x * 0.16, -0.02, 0.0255))
	_station = station("Write on the mirror", "Hold the mouse button and write, or [WASD] and [Space]      [Esc]  Done", Vector3(size.x, size.y, 0.05), Vector3(0, 0, 0.05), Vector3(0, 0.02, 0.98), Vector3.ZERO)
	_station.field_of_view = 60.0
	_station.wants_mouse = true
	_station.pressed.connect(_on_input)
	_station.began.connect(func() -> void:
		_last = Vector2(-1, -1)
		_finger = Vector2(DOTS) / 2.0
		set_process(true))
	_station.finished.connect(_leave_it)
	_wipe = handle("Wipe the mirror", Vector3(0.5, size.y, 0.05), Vector3(size.x * 0.5 - 0.25, 0, 0.09), func(_player: Player) -> void: wipe())
	_show()
	set_process(false)


func capture() -> Variant:
	return _word.text


func restore(state: Variant) -> void:
	_word.text = String(state)


## Called by every shower as it starts and stops.
func breathe(from: Node3D, now: bool) -> void:
	if from.global_position.distance_to(global_position) > 9.0:
		return
	if now:
		_showers[from] = true
	else:
		_showers.erase(from)
	set_process(true)


func wipe() -> void:
	sound("hotel_wipe", Vector3.ZERO, -10.0)
	fog = minf(fog, 0.12)
	_word.text = ""
	_clear()
	_show()
	set_process(true)


func _label(text: String, high: float, at: Vector3) -> Label3D:
	var made := words(text, high, at, Color(0.12, 0.16, 0.17, 0.0), "hand")
	made.rotation.z = 0.04
	return made


func _clear() -> void:
	_sheet.fill(Color.BLACK)
	_drawn.update(_sheet)
	ink = 0


func _process(delta: float) -> void:
	var goal := 1.0 if not _showers.is_empty() else 0.0
	fog = move_toward(fog, goal, delta * (0.09 * _showers.size() if goal > 0.0 else 1.0 / CLEARS_IN))
	if _station.in_use():
		var stick := _station.stick()
		if stick != Vector2.ZERO:
			_finger = (_finger + stick * delta * 90.0).clamp(Vector2.ZERO, Vector2(DOTS - Vector2i.ONE))
			if _station.is_held():
				touch(_finger)
			else:
				_last = Vector2(-1, -1)
	_squeak = maxf(_squeak - delta, 0.0)
	_show()
	if fog == goal and not _station.in_use():
		set_process(false)


func _show() -> void:
	_glass.set_shader_parameter("amount", fog)
	var clear := smoothstep(0.35, 0.8, fog)
	_secret.modulate.a = clear * 0.7
	_word.modulate.a = clear * 0.85
	_station.enabled = fog > 0.3
	_wipe.enabled = fog > 0.3


func _on_input(event: InputEvent) -> void:
	var mouse := event as InputEventMouse
	if mouse == null:
		return
	if not (mouse.button_mask & MOUSE_BUTTON_MASK_LEFT):
		_last = Vector2(-1, -1)
		return
	var camera := get_viewport().get_camera_3d()
	var from := global_transform.affine_inverse() * camera.project_ray_origin(mouse.position)
	var way := global_basis.inverse() * camera.project_ray_normal(mouse.position)
	if absf(way.z) < 0.01:
		return
	var at := from + way * (-(from.z - 0.024) / way.z)
	var spot := Vector2(at.x / size.x + 0.5, 0.5 - at.y / size.y) * Vector2(DOTS)
	if Rect2(Vector2.ZERO, DOTS).has_point(spot):
		_finger = spot
		touch(spot)


## Draws from the last touch to this one.
func touch(at: Vector2) -> void:
	if _last.x < 0.0:
		_last = at
	var steps := maxi(ceili(_last.distance_to(at) / 2.0), 1)
	for i: int in steps + 1:
		var spot := _last.lerp(at, float(i) / steps)
		for y: int in range(-BRUSH, BRUSH + 1):
			for x: int in range(-BRUSH, BRUSH + 1):
				var to := Vector2i(spot) + Vector2i(x, y)
				if to.x < 0 or to.y < 0 or to.x >= DOTS.x or to.y >= DOTS.y:
					continue
				var strong := clampf(1.3 - Vector2(x, y).length() / BRUSH, 0.0, 1.0)
				if strong > _sheet.get_pixelv(to).r:
					_sheet.set_pixelv(to, Color(strong, strong, strong))
		ink += 1
	if _last.distance_to(at) > 3.0 and _squeak <= 0.0:
		_squeak = 0.5
		sound("hotel_wipe", Vector3.ZERO, -24.0, randf_range(1.7, 2.1))
	_last = at
	_drawn.update(_sheet)


## Answers once nobody is looking.
func _leave_it() -> void:
	if ink < 12 or _answering or not is_inside_tree():
		return
	_answering = true
	while is_inside_tree():
		await get_tree().create_timer(3.0, false).timeout
		if not is_inside_tree():
			return
		if fog < 0.4:
			break
		if not _station.in_use() and not GymBaths.is_seen(self, global_position) and ink > 0:
			answer()
			break
	_answering = false


func answer() -> void:
	var says: Array = GymBaths.data().mirror.answers
	var count := int(Facts.value(STORY, 0))
	Facts.put(STORY, count + 1)
	_clear()
	_word.text = says[count % says.size()]
