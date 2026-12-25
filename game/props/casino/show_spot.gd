class_name CasinoShowSpot
extends Prop
## A follow spot on its stand. The player swings it by hand; in the show it follows whoever
## the show is about, unless someone is holding it.
##
## The origin is on the balcony floor, and the lamp points toward -Z.

const YOKE := Vector3(0, 1.3, 0)
const LENS := 0.52
const GELS: Array[Array] = [["Clear", "#fff4dc"], ["Gold", "#ffc257"], ["Coral", "#ff6d4d"], ["Turquoise", "#43e0d4"], ["Violet", "#a47cff"]]

@export var which := 0

var gel := 0
var aim := Vector2.ZERO ## Yaw and pitch of the lamp.

var _head: Node3D
var _light: SpotLight3D
var _beam: Node3D
var _glass: MeshInstance3D
var _station: PropStation
var _following := false


func _ready() -> void:
	add_to_group(&"casino_show_spots")
	remember()
	_head = pivot(YOKE)
	var body := SurfaceTool.new()
	body.append_from(Shapes.loose(Shapes.lathe(PackedVector2Array([Vector2(0.05, -0.42), Vector2(0.13, -0.4), Vector2(0.15, -0.3), Vector2(0.15, 0.12), Vector2(0.115, 0.17), Vector2(0.115, 0.46), Vector2(0.14, 0.47), Vector2(0.14, 0.52), Vector2(0.105, 0.52)]), null, 20)), 0, Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3.ZERO))
	for i: int in 5: # Cooling fins
		body.append_from(Shapes.loose(Blocks.box_mesh(Vector3(0.05, 0.1, 0.02), "metal_dark")), 0, Transform3D(Basis.IDENTITY, Vector3(0, 0.17, 0.02 + i * 0.05)))
	for x: float in [-0.11, 0.11]: # Handles
		body.append_from(Shapes.loose(Shapes.tube(PackedVector3Array([Vector3(x, 0, 0.38), Vector3(x * 1.5, -0.02, 0.56)]), 0.012, null, 6)), 0, Transform3D.IDENTITY)
	body.set_material(Blocks.material("#39424a r0.35 m0.5"))
	part(body.commit(), Vector3.ZERO, _head)
	rounded(Vector3(0.12, 0.03, 0.2), 0.01, Vector3(0, 0.165, -0.3), "#c8452f r0.45", _head)
	_glass = part(Shapes.sphere(Vector3(0.2, 0.2, 0.04), null, 16), Vector3(0, 0, -LENS + 0.01), _head)
	_light = SpotLight3D.new()
	_light.position = Vector3(0, 0, -LENS)
	_light.spot_range = 30.0
	_light.spot_angle = 4.6
	_light.spot_angle_attenuation = 0.25
	_light.spot_attenuation = 0.6
	_light.light_energy = 9.0
	_light.light_specular = 0.4
	_light.light_bake_mode = Light3D.BAKE_DISABLED
	_light.visible = false
	_head.add_child(_light)
	_beam = CasinoShowLook.beam(self, false)
	_station = station("Take the follow spot", "", Vector3(0.6, 0.7, 0.6), Vector3(0, 1.3, 0.35), Vector3(0, 1.85, 0.75), Vector3(0, 1.0, -4.0))
	_station.field_of_view = 48.0
	_station.began.connect(func() -> void:
		sound("lamp_strike", YOKE, -8.0)
		set_process(true)
		_show()
		_say())
	_station.finished.connect(func() -> void:
		sound("casino_show_lock", YOKE, -14.0)
		_show())
	_station.pressed.connect(_on_pressed)
	aim = Vector2(0.18 if which == 0 else -0.18, -0.24)
	set_process(false)
	_show()


func capture() -> Dictionary:
	return {"gel": gel, "aim": [aim.x, aim.y]}


func restore(state: Dictionary) -> void:
	gel = clampi(int(state.get("gel", 0)), 0, GELS.size() - 1)
	var kept: Array = state.get("aim", [aim.x, aim.y])
	aim = Vector2(float(kept[0]), float(kept[1]))
	_show()


## The show wants this lamp, or is done with it.
func take_over(now: bool) -> void:
	_following = now
	set_process(now or _station.in_use())
	_show()


func is_lit() -> bool:
	return _light.visible


## Points the lamp at a place in the world.
func point_at(target: Vector3) -> void:
	var way := to_local(target) - YOKE
	aim = Vector2(atan2(-way.x, -way.z), atan2(way.y, Vector2(way.x, way.z).length()))
	_show()


## Where the light lands.
func landing() -> Vector3:
	var from := _light.global_position
	var ahead := -_light.global_basis.z
	var query := PhysicsRayQueryParameters3D.create(from, from + ahead * 30.0, 1, [get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return hit.position if not hit.is_empty() else from + ahead * 18.0


func _on_pressed(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_swing(-(event as InputEventMouseMotion).screen_relative * Player.MOUSE_RADIANS * Settings.mouse_sensitivity * 0.6)
	elif event.is_action_pressed(&"fire"):
		gel = (gel + 1) % GELS.size()
		sound("click", YOKE, -10.0)
		_say()
		_show()


func _swing(by: Vector2) -> void:
	aim = Vector2(clampf(aim.x + by.x, -0.75, 0.75), clampf(aim.y + by.y, -0.75, 0.1))
	_show()


func _process(delta: float) -> void:
	if _station.in_use():
		var push := _station.stick()
		if push != Vector2.ZERO:
			_swing(Vector2(-push.x, -push.y) * delta * 0.42)
	elif _following:
		var stage := CasinoShowStage.of(self)
		if stage == null:
			return
		var way := to_local(stage.star_at(which)) - YOKE
		aim = aim.lerp(Vector2(atan2(-way.x, -way.z), atan2(way.y, Vector2(way.x, way.z).length())), 1.0 - exp(-2.2 * delta))
		_show()
	else:
		set_process(false)


func _show() -> void:
	_head.rotation = Vector3(aim.y, aim.x, 0)
	var on := _station.in_use() or _following
	var color := Color(String(GELS[gel][1]))
	_light.visible = on
	_light.light_color = color
	_glass.material_override = Blocks.material(String(GELS[gel][1]) + (" g3" if on else " r0.1"))
	if on and is_inside_tree():
		var to := landing()
		CasinoShowLook.aim_beam(_beam, _light.global_position, to, _light.global_position.distance_to(to) * tan(deg_to_rad(_light.spot_angle)))
		CasinoShowLook.light_beam(_beam, color, 0.55)
	else:
		_beam.visible = false


func _say() -> void:
	_station.say_hint("Mouse or [W] [A] [S] [D]  Swing it      [Space]  Color: %s" % GELS[gel][0])
