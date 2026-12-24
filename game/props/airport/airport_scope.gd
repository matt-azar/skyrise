class_name AirportScope
extends Prop
## A coin telescope at the window. There is a coin in it already. On a roof across the
## city, approach lights run toward this building, and only the telescope shows them.

const EYES := Vector3(0, 1.45, 0.12)
const ZOOMS: Array[float] = [32.0, 15.0, 7.0]
const SWING := 66.0
const LIGHTS := Vector2(16.0, -8.0) # Where they are, in degrees across and up.

var _station: PropStation
var _head: Node3D
var _aim := Vector2(-6, -2)
var _zoom := 0
var _runway: Node3D
var _lamps: Array[MeshInstance3D] = []
var _mask: CanvasLayer
var _found := false
var _time := 0.0


func _ready() -> void:
	var weld := Office80Weld.new()
	weld.lathe([Vector2(0.2, 0), Vector2(0.2, 0.03), Vector2(0.06, 0.07), Vector2(0.05, 0.3), Vector2(0.045, 1.2), Vector2(0.07, 1.24), Vector2(0, 1.26)], Vector3.ZERO, "#5f676b r0.45 m0.2")
	part(weld.done(), Vector3.ZERO)
	Blocks.add_shape(self, "Post", Vector3(0.24, 1.6, 0.24), Vector3(0, 0.8, 0))
	_head = pivot(Vector3(0, 1.4, 0))
	var top := Office80Weld.new()
	for side: float in [-1.0, 1.0]:
		top.lathe([Vector2(0, 0), Vector2(0.045, 0), Vector2(0.05, 0.05), Vector2(0.07, 0.3), Vector2(0.075, 0.38), Vector2(0.06, 0.38), Vector2(0.058, 0.35), Vector2(0, 0.35)], Vector3(side * 0.075, 0.05, 0.12), "#5f676b r0.4 m0.2", Vector3(-90, 0, 0))
		top.cylinder(0.03, 0.05, Vector3(side * 0.045, 0.05, 0.14), "#141414 r0.7", Vector3(90, 0, 0))
	top.box(Vector3(0.28, 0.17, 0.2), Vector3(0, 0.01, 0), "#5f676b r0.4 m0.2", Vector3.ZERO, 0.05)
	top.box(Vector3(0.1, 0.05, 0.006), Vector3(0, -0.03, 0.101), AirportKit.YELLOW)
	part(top.done(), Vector3.ZERO, _head)
	words("PAID", 0.03, Vector3(0, -0.03, 0.105), Color("121212"), "sign", _head)
	_station = station("Look through the telescope", "[WASD]  Turn      [Space]  Closer, wider      [Esc]  Step away",
			Vector3(0.4, 0.36, 0.5), Vector3(0, 1.43, 0.0), EYES, EYES + Vector3.FORWARD)
	_station.began.connect(_begin)
	_station.finished.connect(_finish)
	_station.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"fire") and _station.is_held():
			_zoom = (_zoom + 1) % ZOOMS.size()
			sound("airport_button", EYES, -16.0, 1.4)
		elif event is InputEventMouseMotion:
			var by := (event as InputEventMouseMotion).screen_relative
			_turn(Vector2(-by.x, -by.y) * 0.0022 * _station.field_of_view * Settings.mouse_sensitivity))
	# Eleven lamps on a roof, in a line that points here.
	_runway = pivot(EYES)
	var way := Basis.from_euler(Vector3(deg_to_rad(LIGHTS.y), deg_to_rad(LIGHTS.x), 0))
	for i: int in 11:
		var lamp_at := way * Vector3(0, 0, -200.0) + Vector3(sin(deg_to_rad(LIGHTS.x)) * i * 2.4, i * 0.02, cos(deg_to_rad(LIGHTS.x)) * i * 2.4)
		_lamps.append(ball(0.22, lamp_at, "#fff0c4 g5", _runway))
		_lamps[-1].visibility_range_end = 0.0
		if i % 2 == 0:
			for side: float in [-1.0, 1.0]:
				ball(0.15, lamp_at + way.x * side * 2.6, "#ff3a1e g3", _runway).visibility_range_end = 0.0
	_runway.hide()
	set_process(false)


func _begin() -> void:
	_mask = CanvasLayer.new()
	_mask.layer = -1
	add_child(_mask)
	var rings := ColorRect.new()
	rings.set_anchors_preset(Control.PRESET_FULL_RECT)
	rings.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var look := ShaderMaterial.new()
	look.shader = load("res://game/props/mezzanine/eyepiece.gdshader") as Shader
	rings.material = look
	_mask.add_child(rings)
	_mask.hide()
	_runway.show()
	_station.field_of_view = ZOOMS[_zoom]
	set_process(true)
	_turn(Vector2.ZERO)
	await get_tree().create_timer(0.4, false).timeout
	if _station.in_use() and _mask != null:
		_mask.show()


func _finish() -> void:
	_runway.hide()
	if _mask != null:
		_mask.queue_free()
		_mask = null
	set_process(false)


func _process(delta: float) -> void:
	_time += delta
	_station.field_of_view = lerpf(_station.field_of_view, ZOOMS[_zoom], 1.0 - exp(-9.0 * delta))
	var stick := _station.stick()
	_turn(Vector2(-stick.x, -stick.y) * delta * _station.field_of_view)
	for i: int in _lamps.size(): # The far one first, running this way.
		_lamps[i].visible = fposmod(_time * 1.1, 1.6) * 10.0 > float(i) and fposmod(_time * 1.1, 1.6) * 10.0 < i + 3.5
	if not _found and _zoom > 0 and _aim.distance_to(LIGHTS) < 2.6:
		_found = true
		Captions.say(self, "Approach lights, on a roof. They are pointed at this window.", 6.0)
		fact("airport_scope")


func _turn(by: Vector2) -> void:
	_aim = Vector2(clampf(_aim.x + by.x, -SWING, SWING), clampf(_aim.y + by.y, -42.0, 24.0))
	_head.rotation = Vector3(deg_to_rad(_aim.y) * 0.6, deg_to_rad(_aim.x), 0)
	if _station.in_use():
		# From just outside the glass, so the window's bars never show.
		_station.aim(global_transform * Transform3D(Basis.from_euler(Vector3(deg_to_rad(_aim.y), deg_to_rad(_aim.x), 0)), EYES + Vector3(0, 0, -1.3)))
