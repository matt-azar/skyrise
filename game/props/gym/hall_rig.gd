class_name GymHallRig
extends Prop
## Base for the hall's apparatus. It holds one station, lets the player look
## about while they hang on, and sets them down where they land.
##
## Subclasses override `_mount`, `_ride`, `_key` and `_dismount`. All places
## are measured from the prop's origin, and the rider sets off toward -Z.

const EYES := 1.67
const PULL := 9.8 # Gravity for a swinging rider.
const CHALK_SECONDS := 240.0

## How long the player's hands stay chalked, in milliseconds of play.
static var chalked_until := 0

var desk: PropStation
var turn := Vector2.ZERO ## How far the rider looks aside: yaw and pitch.
var look_limit := Vector2(1.3, 1.0)

var _at := Transform3D.IDENTITY


static func chalk() -> void:
	chalked_until = Time.get_ticks_msec() + int(CHALK_SECONDS * 1000.0)


## 1 with dry hands, less with chalk on them: how fast a grip tires.
static func tiring() -> float:
	return 0.6 if Time.get_ticks_msec() < chalked_until else 1.0


func open_desk(prompt: String, hint: String, size: Vector3, at: Vector3, eye: Vector3, focus: Vector3) -> void:
	desk = station(prompt, hint, size, at, eye, focus)
	desk.began.connect(func() -> void:
		turn = Vector2.ZERO
		_mount()
		set_process(true))
	desk.finished.connect(func() -> void:
		_dismount()
		set_process(is_restless()))
	desk.pressed.connect(func(event: InputEvent) -> void:
		var mouse := event as InputEventMouseMotion
		if mouse != null:
			look(-mouse.screen_relative * Player.MOUSE_RADIANS * Settings.mouse_sensitivity)
		else:
			_key(event))
	set_process(false)


func look(amount: Vector2) -> void:
	turn = (turn + amount).clamp(-look_limit, look_limit)


func riding() -> bool:
	return desk.in_use()


## Puts the rider's eyes somewhere. `way` is where they face before looking aside.
func see(eye: Vector3, way: Basis) -> void:
	_at = Transform3D(way * Basis.from_euler(Vector3(turn.y, turn.x, 0)), eye)
	desk.aim(global_transform * _at)


## Where the rider's eyes are, from the prop.
func eyes() -> Transform3D:
	return _at


## Moves the player's body to where the rider came down, if they can stand there.
func set_down(spot: Vector3, way: Vector3) -> bool:
	var rider := desk.player
	if rider == null:
		return false
	var space := get_world_3d().direct_space_state
	var above := to_global(Vector3(spot.x, spot.y + 0.6, spot.z))
	var ray := PhysicsRayQueryParameters3D.create(above, above + Vector3.DOWN * 1.1, 1, [rider.get_rid()])
	var hit := space.intersect_ray(ray)
	if hit.is_empty() or (hit.normal as Vector3).y < 0.8:
		return false
	var ground := (hit.position as Vector3) + Vector3.UP * 0.03
	var room := PhysicsShapeQueryParameters3D.new()
	var body := CapsuleShape3D.new()
	body.radius = Player.RADIUS
	body.height = Player.STAND_HEIGHT - 0.04
	room.shape = body
	room.collision_mask = 1
	room.exclude = [rider.get_rid()]
	room.transform.origin = ground + Vector3.UP * (Player.STAND_HEIGHT / 2.0 + 0.02)
	if not space.intersect_shape(room, 1).is_empty():
		return false
	var facing := global_basis * way
	rider.place(ground, atan2(-facing.x, -facing.z), 0.0)
	return true


## Tells the judge's table how a landing went, out of ten.
func judged(score: float) -> void:
	GymClub.tell(self, &"hall_landing", {"score": clampf(score, 0.0, 10.0)})


## True if something here still moves when nobody rides.
func is_restless() -> bool:
	return false


func _process(delta: float) -> void:
	if riding():
		var stick := Input.get_vector(&"look_right", &"look_left", &"look_down", &"look_up")
		if stick != Vector2.ZERO:
			look(stick * Player.STICK_RADIANS * delta)
	_ride(minf(delta, 0.05))


func _mount() -> void:
	pass


func _ride(_delta: float) -> void:
	pass


func _key(_event: InputEvent) -> void:
	pass


func _dismount() -> void:
	pass


## A small cloud of chalk that clears by itself.
func puff(at: Vector3, amount := 14, parent: Node3D = self) -> void:
	var cloud := CPUParticles3D.new()
	var speck := QuadMesh.new()
	speck.size = Vector2.ONE * 0.16
	speck.material = _dust()
	cloud.mesh = speck
	cloud.amount = amount
	cloud.one_shot = true
	cloud.explosiveness = 0.9
	cloud.lifetime = 1.7
	cloud.direction = Vector3.UP
	cloud.spread = 80.0
	cloud.initial_velocity_min = 0.1
	cloud.initial_velocity_max = 0.55
	cloud.damping_min = 0.4
	cloud.damping_max = 0.8
	cloud.gravity = Vector3(0, -0.12, 0)
	cloud.scale_amount_min = 0.5
	cloud.scale_amount_max = 1.5
	var fade := Gradient.new()
	fade.colors = [Color(1, 1, 1, 0.5), Color(1, 1, 1, 0.0)]
	cloud.color_ramp = fade
	cloud.position = at
	cloud.finished.connect(cloud.queue_free)
	parent.add_child(cloud)
	cloud.emitting = true


static var _dust_material: StandardMaterial3D


static func _dust() -> StandardMaterial3D:
	if _dust_material == null:
		var soft := GradientTexture2D.new()
		soft.width = 64
		soft.height = 64
		soft.fill = GradientTexture2D.FILL_RADIAL
		soft.fill_from = Vector2(0.5, 0.5)
		soft.fill_to = Vector2(1.0, 0.5)
		soft.gradient = Gradient.new()
		soft.gradient.colors = [Color(1, 1, 1, 0.5), Color(1, 1, 1, 0.0)]
		_dust_material = StandardMaterial3D.new()
		_dust_material.albedo_texture = soft
		_dust_material.albedo_color = Color("f4f1ea")
		_dust_material.vertex_color_use_as_albedo = true
		_dust_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_dust_material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		_dust_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_dust_material.albedo_color = Color(0.75, 0.75, 0.74)
	return _dust_material
