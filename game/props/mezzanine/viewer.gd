extends Prop
## A coin telescope at the window. A token from the dish buys ninety seconds.

const SECONDS := 90.0
const EYES := Vector3(0, 1.42, 0.2)

## How far it turns each way, in degrees.
@export var swing := 62.0
## A window across the street with somebody in it, measured from the stand.
@export var across := Vector3(23.75, 16.95, -52.4)

var left := 0.0

var _station: PropStation
var _head: Node3D
var _mask: CanvasLayer
var _shutter: ColorRect
var _aim := Vector2(0, 3)
var _zoom := 1
var _found := false
var _watcher: Node3D


func _ready() -> void:
	set_process(false)
	_head = pivot(Vector3(0, 1.36, 0))
	var brass := "#a9854a r0.32 m1"
	for side: float in [-1.0, 1.0]:
		var barrel := lathe([Vector2(0, 0), Vector2(0.05, 0), Vector2(0.05, 0.05), Vector2(0.056, 0.06), Vector2(0.075, 0.36), Vector2(0.082, 0.37), Vector2(0.082, 0.42), Vector2(0.07, 0.42), Vector2(0.066, 0.39), Vector2(0, 0.39)], Vector3(side * 0.085, 0.06, 0.14), "#1f4a38 r0.35 m0.3", _head)
		barrel.rotation.x = -PI / 2.0
		cylinder(0.03, 0.05, Vector3(side * 0.05, 0.06, 0.165), "#141414 r0.6", _head).rotation.x = PI / 2.0
		cylinder(0.084, 0.02, Vector3(side * 0.085, 0.06, -0.245), brass, _head).rotation.x = PI / 2.0
		cylinder(0.068, 0.004, Vector3(side * 0.085, 0.06, -0.262), "#2a3c4a r0.05 m0.5", _head).rotation.x = PI / 2.0
	rounded(Vector3(0.3, 0.16, 0.2), 0.05, Vector3(0, 0.02, 0.0), "#1f4a38 r0.35 m0.3", _head)
	box(Vector3(0.07, 0.05, 0.006), Vector3(0, -0.01, 0.102), brass, _head)
	box(Vector3(0.024, 0.004, 0.004), Vector3(0, 0.0, 0.106), "#101010", _head)
	var plate := words("ONE TOKEN\n90 SECONDS", 0.016, Vector3(0, 1.17, 0.093), Color("e8d49a"), "sign")
	plate.visibility_range_end = 6.0
	_station = station("Look through the telescope", "[WASD]  Turn      [Space]  Closer, wider      [Esc]  Step away",
			Vector3(0.42, 0.34, 0.5), Vector3(0, 1.4, 0), EYES, EYES + Vector3.FORWARD)
	_station.began.connect(_begin)
	_station.finished.connect(_finish)
	_station.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"fire") and _station.is_held():
			_zoom = (_zoom + 1) % 3
			sound("click", EYES, -14.0, 1.4)
		elif event is InputEventMouseMotion:
			var by := (event as InputEventMouseMotion).screen_relative
			_turn(Vector2(-by.x, -by.y) * 0.0022 * _station.field_of_view * Settings.mouse_sensitivity))
	_watcher = pivot(across)
	var black := "#07090c r1"
	box(Vector3(2.9, 2.2, 0.02), Vector3(0.06, 0.06, 0), "#ffd79a g1.1", _watcher)
	ball(0.13, Vector3(-0.2, 0.42, 0.05), black, _watcher)
	rounded(Vector3(0.5, 1.4, 0.05), 0.02, Vector3(-0.22, -0.44, 0.05), black, _watcher)
	box(Vector3(0.05, 1.1, 0.03), Vector3(0.16, -0.5, 0.05), black, _watcher)
	rounded(Vector3(0.34, 0.22, 0.05), 0.02, Vector3(0.13, 0.3, 0.05), black, _watcher)
	_watcher.hide()
	# A dish of tokens, on its own arm of the stand.
	var pile := pivot(Vector3(0.3, 0.965, 0.05))
	for i: int in 9:
		var coin := cylinder(0.014, 0.003, Vector3(cos(i * 2.4) * 0.028, 0.008 + i * 0.0014, sin(i * 2.4) * 0.028), brass, pile)
		coin.rotation = Vector3(sin(i * 3.1) * 0.25, 0, cos(i * 1.7) * 0.25)
	handle("Take a token", Vector3(0.2, 0.12, 0.2), Vector3(0.3, 0.98, 0.05), func(player: Player) -> void:
		var token := Held.new(&"token", "Telescope token", Vector3(0.03, 0.005, 0.03))
		cylinder(0.014, 0.003, Vector3(0, 0.0015, 0), brass, token)
		token.pose = Transform3D(Basis(Vector3.RIGHT, 1.0), Vector3(0.1, -0.12, -0.3))
		sound("mezzanine/coin", Vector3(0.3, 1.0, 0.05), -14.0, 1.3)
		Hands.of(player).take(token)).name = "Dish"


func _begin() -> void:
	if left <= 0.0:
		if Hands.has(self, "token"):
			Hands.of(_station.player).discard()
			sound("mezzanine/coin", Vector3(0, 1.35, 0.1), -4.0)
			left = SECONDS
			fact("mezzanine_telescope")
		else:
			_station.say_hint("It takes a token. There is a dish of them beside it.")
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
	_shutter.modulate.a = 1.0
	_watcher.show()
	_show_aim()
	set_process(true)
	await get_tree().create_timer(0.4, false).timeout
	if _station.in_use():
		_mask.show()
		if left > 0.0:
			sound("camera_flash", EYES, -22.0, 1.6)
			create_tween().tween_property(_shutter, "modulate:a", 0.0, 0.3)


func _finish() -> void:
	_watcher.hide()
	if _mask != null:
		_mask.queue_free()
		_mask = null
	_found = false


func _process(delta: float) -> void:
	if left > 0.0:
		left -= delta
		if left <= 0.0:
			sound("camera_flash", EYES, -16.0, 1.2)
			if _station.in_use():
				create_tween().tween_property(_shutter, "modulate:a", 1.0, 0.12)
				_station.say_hint("Time's up. It takes another token.")
	elif not _station.in_use():
		set_process(false)
	if not _station.in_use():
		return
	_station.field_of_view = lerpf(_station.field_of_view, [30.0, 14.0, 6.0][_zoom], 1.0 - exp(-9.0 * delta))
	_turn(Vector2(-_station.stick().x, -_station.stick().y) * delta * _station.field_of_view * 1.1)
	if not _found and left > 0.0 and _zoom == 2 and _aim.distance_to(watched()) < 1.4:
		_found = true
		Captions.say(self, "Somebody is standing at a telescope. It is pointed here.", 6.0)
		Facts.put("mezzanine.seen_through_telescope")


## The way to that window, in degrees across and up.
func watched() -> Vector2:
	var way := across - EYES + Vector3(0, 0, 1.25)
	return Vector2(rad_to_deg(atan2(-way.x, -way.z)), rad_to_deg(atan2(way.y, Vector2(way.x, way.z).length())))


func _turn(by: Vector2) -> void:
	_aim = Vector2(clampf(_aim.x + by.x, -swing, swing), clampf(_aim.y + by.y, -14.0, 55.0))
	_show_aim()


## The camera looks from just outside the glass, so the window's bars never show.
func _show_aim() -> void:
	_head.rotation = Vector3(deg_to_rad(_aim.y) * 0.6, deg_to_rad(_aim.x), 0)
	if _station.in_use():
		var way := Basis.from_euler(Vector3(deg_to_rad(_aim.y), deg_to_rad(_aim.x), 0))
		_station.aim(global_transform * Transform3D(way, EYES + Vector3(0, 0, -1.25)))
