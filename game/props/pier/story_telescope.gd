extends Prop
## A coin telescope that no longer asks for the coin. It really looks out over the
## city, and somewhere out there a red balloon is still going up.

const EYES := Vector3(0, 1.4, 0.2)
const ZOOMS: Array[float] = [30.0, 14.0, 6.0]
const SWING := 62.0

var has_seen := false

var _station: PropStation
var _head: Node3D
var _mask: CanvasLayer
var _shutter: ColorRect
var _whirr: AudioStreamPlayer3D
var _balloon: Node3D
var _aim := Vector2(0, 2)
var _zoom := 0
var _drift := 0.0


func _ready() -> void:
	remember()
	_drift = float(hash(global_position) % 60)
	_head = pivot(Vector3(0, 1.36, 0))
	var art := BowlingAssembly.new()
	var paint := "#4b7f79 r0.45 m0.3"
	var brass := "#a8874a r0.35 m0.85"
	art.lathe([Vector2(0, 0), Vector2(0.1, 0), Vector2(0.128, 0.03), Vector2(0.135, 0.12), Vector2(0.12, 0.24), Vector2(0.105, 0.33), Vector2(0, 0.33)], Vector3(0, 0.04, 0.17), paint, Vector3(-90, 0, 0), 28)
	for side: float in [-1.0, 1.0]:
		art.lathe([Vector2(0.03, 0), Vector2(0.034, 0.02), Vector2(0.026, 0.045), Vector2(0.018, 0.045), Vector2(0.018, 0.0)], Vector3(side * 0.035, 0.05, 0.165), "#141414 r0.6", Vector3(90, 0, 0), 16)
		art.lathe([Vector2(0.05, 0), Vector2(0.056, 0.01), Vector2(0.056, 0.05), Vector2(0.046, 0.05), Vector2(0.046, 0.02)], Vector3(side * 0.05, 0.05, -0.15), brass, Vector3(-90, 0, 0), 20)
		art.cylinder(0.046, 0.003, Vector3(side * 0.05, 0.05, -0.18), "#2a3c4a r0.05 m0.5", Vector3(90, 0, 0), 20)
		art.tube([Vector3(side * 0.1, 0.02, 0.1), Vector3(side * 0.17, 0.0, 0.14), Vector3(side * 0.19, -0.03, 0.19)], 0.011, brass, 8)
	art.box(Vector3(0.05, 0.03, 0.03), Vector3(0, 0.175, 0.0), brass)
	art.text("LOOK", 0.04, Vector3(0, -0.035, 0.158), "#e2d2aa r0.7", "deco")
	part(art.build(), Vector3.ZERO, _head)
	var plate := BowlingAssembly.new()
	plate.box(Vector3(0.13, 0.13, 0.004), Vector3(0, 1.18, 0.066), brass)
	plate.box(Vector3(0.026, 0.004, 0.004), Vector3(0, 1.215, 0.068), "#101010 r0.7")
	plate.text("5¢", 0.034, Vector3(0, 1.185, 0.0688), "#2a1c12 r0.6", "bold")
	plate.text("PAID", 0.026, Vector3(0, 1.145, 0.0688), "#a8503f r0.6", "sign", Vector3(0, 0, 8))
	part(plate.build(), Vector3.ZERO)
	_whirr = loop("loop_pier_story_telescope", EYES, -20.0, 4.0)
	_station = station("Look through the telescope", "[WASD]  Turn      [Space]  Closer, wider      [Esc]  Step away", Vector3(0.42, 0.4, 0.55), Vector3(0, 1.4, 0.02), EYES, EYES + Vector3.FORWARD)
	_station.began.connect(_begin)
	_station.finished.connect(_finish)
	_station.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"fire") and _station.is_held():
			_zoom = (_zoom + 1) % ZOOMS.size()
			sound("click", EYES, -14.0, 1.4)
		elif event is InputEventMouseMotion:
			var by := (event as InputEventMouseMotion).screen_relative
			_turn(Vector2(-by.x, -by.y) * 0.0022 * _station.field_of_view * Settings.mouse_sensitivity))
	set_process(false)
	PierStoryModels.fade(self, 18.0)


func capture() -> Variant:
	return has_seen


func restore(state: Variant) -> void:
	has_seen = bool(state)


func _begin() -> void:
	_zoom = 0
	_station.field_of_view = ZOOMS[0]
	_mask = CanvasLayer.new()
	_mask.layer = -1 # Under the game's own words.
	add_child(_mask)
	var rings := ColorRect.new()
	rings.set_anchors_preset(Control.PRESET_FULL_RECT)
	rings.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var look := ShaderMaterial.new()
	look.shader = load("res://game/props/mezzanine/eyepiece.gdshader")
	rings.material = look
	_mask.add_child(rings)
	_shutter = ColorRect.new()
	_shutter.color = Color.BLACK
	_shutter.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shutter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mask.add_child(_shutter)
	_mask.hide()
	_balloon = pivot(Vector3.ZERO)
	var red := ball(0.5, Vector3.ZERO, "#c23a2c r0.35 g0.55", _balloon)
	red.scale = Vector3(1, 1.2, 1)
	box(Vector3(0.03, 2.4, 0.03), Vector3(0, -1.8, 0), "#d8d0c0 r1 g0.3", _balloon)
	_float(0.0)
	_show_aim()
	set_process(true)
	_whirr.play()
	fact("pier_telescope")
	await get_tree().create_timer(0.4, false).timeout
	if _station.in_use():
		_mask.show()
		sound("pier_story_shutter", EYES, -12.0)
		create_tween().tween_property(_shutter, "modulate:a", 0.0, 0.3)


func _finish() -> void:
	_whirr.stop()
	set_process(false)
	_balloon.queue_free()
	_mask.queue_free()


func _process(delta: float) -> void:
	_float(delta)
	_station.field_of_view = lerpf(_station.field_of_view, ZOOMS[_zoom], 1.0 - exp(-9.0 * delta))
	_turn(Vector2(-_station.stick().x, -_station.stick().y) * delta * _station.field_of_view * 1.1)
	if not has_seen and _zoom == 2 and _aim.distance_to(balloon_way()) < 1.6:
		has_seen = true
		fact("pier_balloon")
		Captions.say(self, "A red balloon. Somebody let go of it.", 5.0)


func _float(delta: float) -> void:
	_drift += delta
	_balloon.position = Vector3(-26.0 + fmod(_drift * 0.16, 52.0), 16.0 + sin(_drift * 0.21) * 2.0, -95.0)
	_balloon.rotation.z = sin(_drift * 0.7) * 0.05


## Where the balloon is, in degrees across and up.
func balloon_way() -> Vector2:
	var way := _balloon.position - EYES + Vector3(0, 0, 1.25)
	return Vector2(rad_to_deg(atan2(-way.x, -way.z)), rad_to_deg(atan2(way.y, Vector2(way.x, way.z).length())))


func _turn(by: Vector2) -> void:
	_aim = Vector2(clampf(_aim.x + by.x, -SWING, SWING), clampf(_aim.y + by.y, -32.0, 40.0))
	_show_aim()


## The camera looks from just outside the glass, so the window's bars never show.
func _show_aim() -> void:
	_head.rotation = Vector3(deg_to_rad(_aim.y) * 0.6, deg_to_rad(_aim.x), 0)
	if _station.in_use():
		var way := Basis.from_euler(Vector3(deg_to_rad(_aim.y), deg_to_rad(_aim.x), 0))
		_station.aim(global_transform * Transform3D(way, EYES + Vector3(0, 0, -1.25)))
