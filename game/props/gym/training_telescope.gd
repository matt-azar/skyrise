extends Prop
## A coin telescope that somebody has made free with a folded matchbook.

const EYES := Vector3(0, 1.42, 0.2)
const SWING := 50.0

var _station: PropStation
var _head: Node3D
var _mask: CanvasLayer
var _aim := Vector2(0, -2)
var _zoom := 0


func _ready() -> void:
	set_process(false)
	_head = pivot(Vector3(0, 1.36, 0))
	var made := BowlingAssembly.new()
	for side: float in [-1.0, 1.0]:
		made.lathe([Vector2(0, 0), Vector2(0.05, 0), Vector2(0.05, 0.05), Vector2(0.056, 0.06), Vector2(0.075, 0.36), Vector2(0.082, 0.37), Vector2(0.082, 0.42), Vector2(0.07, 0.42), Vector2(0.066, 0.39), Vector2(0, 0.39)], Vector3(side * 0.085, 0.06, 0.14), "#f1ece0 r0.4", Vector3(-90, 0, 0))
		made.cylinder(0.03, 0.05, Vector3(side * 0.05, 0.06, 0.165), "#1d1f24 r0.6", Vector3(90, 0, 0))
		made.cylinder(0.084, 0.02, Vector3(side * 0.085, 0.06, -0.245), "#cfd2d6 r0.26 m0.5", Vector3(90, 0, 0))
		made.cylinder(0.068, 0.004, Vector3(side * 0.085, 0.06, -0.262), "#2a3c4a r0.05 m0.5", Vector3(90, 0, 0))
	made.rounded(Vector3(0.3, 0.16, 0.2), 0.05, Vector3(0, 0.02, 0), "#f2b632 r0.4")
	made.box(Vector3(0.09, 0.05, 0.006), Vector3(0, -0.01, 0.102), "#cfd2d6 r0.26 m0.5")
	made.box(Vector3(0.026, 0.012, 0.012), Vector3(0, -0.006, 0.108), "#e4572e r0.8") # The matchbook.
	made.text("10¢", 0.026, Vector3(0, 0.045, 0.102), "#1c2b4a r0.6", "bold")
	part(made.build(), Vector3.ZERO, _head)
	_station = station("Look through the telescope", "[WASD]  Turn      [Space]  Closer, wider      [Esc]  Step away",
			Vector3(0.42, 0.4, 0.5), Vector3(0, 1.4, 0), EYES, EYES + Vector3.FORWARD)
	_station.began.connect(_begin)
	_station.finished.connect(_finish)
	_station.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"fire") and _station.is_held():
			_zoom = (_zoom + 1) % 3
			sound("gym_training_pin", EYES, -16.0, 1.4)
		elif event is InputEventMouseMotion:
			var by := (event as InputEventMouseMotion).screen_relative
			_turn(Vector2(-by.x, -by.y) * 0.0022 * _station.field_of_view * Settings.mouse_sensitivity))


func _begin() -> void:
	_station.field_of_view = 30.0
	_mask = CanvasLayer.new()
	_mask.layer = -1
	var rings := ColorRect.new()
	rings.set_anchors_preset(Control.PRESET_FULL_RECT)
	rings.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var look := ShaderMaterial.new()
	look.shader = load("res://game/props/mezzanine/eyepiece.gdshader") as Shader
	rings.material = look
	_mask.add_child(rings)
	add_child(_mask)
	_mask.hide()
	_show_aim()
	set_process(true)
	fact("gym_telescope")
	await get_tree().create_timer(0.4, false).timeout
	if _station.in_use() and _mask != null:
		_mask.show()


func _finish() -> void:
	set_process(false)
	if _mask != null:
		_mask.queue_free()
		_mask = null


func _process(delta: float) -> void:
	_station.field_of_view = lerpf(_station.field_of_view, [30.0, 14.0, 6.0][_zoom], 1.0 - exp(-9.0 * delta))
	_turn(Vector2(-_station.stick().x, -_station.stick().y) * delta * _station.field_of_view * 1.1)


func _turn(by: Vector2) -> void:
	_aim = Vector2(clampf(_aim.x + by.x, -SWING, SWING), clampf(_aim.y + by.y, -24.0, 40.0))
	_show_aim()


## Looks from just outside the window across the track, so its bars never show.
func _show_aim() -> void:
	_head.rotation = Vector3(deg_to_rad(_aim.y) * 0.6, deg_to_rad(_aim.x), 0)
	if _station.in_use():
		var way := Basis.from_euler(Vector3(deg_to_rad(_aim.y), deg_to_rad(_aim.x), 0))
		_station.aim(global_transform * Transform3D(way, EYES + Vector3(0, 0, -3.0)))
