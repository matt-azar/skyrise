class_name BowlingBall
extends Held
## A house ball. F rolls it along the floor, wherever that is, and one rolled
## onto a free lane carries on down it.

const GROUP := &"bowling_loose_balls"
## Pounds, then the ball's two colors.
const LOOKS: Dictionary[int, Array] = {
	8: [Color("c98a1c"), Color("f6dc92")],
	10: [Color("c04a18"), Color("f3b27a")],
	12: [Color("0f5054"), Color("7cc4b6")],
	14: [Color("4c0f14"), Color("c25a50")],
	16: [Color("0b0d1c"), Color("44568c")],
}
## For a ball of any other weight, which is nobody's.
const STRANGE: Array = [Color("d9d2bf"), Color("6f8f78")]
const THROW := 5.5

static var _skins: Dictionary[int, ShaderMaterial] = {}
static var _mesh: ArrayMesh

var pounds := 12

var _rumble: AudioStreamPlayer3D
var _body: RigidBody3D


func _init(new_pounds := 12) -> void:
	pounds = new_pounds
	super(StringName("bowling_ball:%d" % pounds), "%d lb ball" % pounds, Vector3.ONE * BowlingPlay.BALL * 2.0)
	mass = pounds * BowlingRoller.KILOS
	verb = "Bowl"
	pose = Transform3D(Basis(Vector3.RIGHT, 0.7), Vector3(0.24, -0.4, -0.52))
	on_use = _bowl
	var shown := look(pounds)
	shown.position.y = BowlingPlay.BALL
	add_child(shown)
	set_physics_process(false)


## The weight a held thing has, or 0 if it is not a bowling ball.
static func weight(held: Held) -> int:
	return (held as BowlingBall).pounds if held is BowlingBall else 0


static func skin(of_pounds: int) -> ShaderMaterial:
	if not _skins.has(of_pounds):
		var made := ShaderMaterial.new()
		made.shader = load("res://game/props/bowling/ball.gdshader") as Shader
		var colors: Array = LOOKS.get(of_pounds, STRANGE)
		made.set_shader_parameter(&"base", colors[0])
		made.set_shader_parameter(&"swirl", colors[1])
		_skins[of_pounds] = made
	return _skins[of_pounds]


## The ball itself, with the origin at its middle and the holes on top.
static func look(of_pounds: int) -> MeshInstance3D:
	if _mesh == null:
		_mesh = Shapes.sphere(Vector3.ONE * BowlingPlay.BALL * 2.0, null, 32)
	var node := MeshInstance3D.new()
	node.mesh = _mesh
	node.material_override = skin(of_pounds)
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	var label := Label3D.new()
	label.text = str(of_pounds)
	label.font = Lettering.font("sign")
	label.font_size = 48
	label.pixel_size = 0.0007
	label.outline_size = 0
	label.modulate = Color("f0e4c8")
	# On the skin below the thumb hole, upright to someone in front of the ball.
	var out := Vector3(0, cos(0.72), sin(0.72))
	label.transform = Transform3D(Basis(Vector3.RIGHT, out.cross(Vector3.RIGHT), out), out * 0.1092)
	label.visibility_range_end = 5.0
	node.add_child(label)
	return node


static func set_cosmic(on: bool) -> void:
	for of_pounds: int in LOOKS.keys() + _skins.keys():
		skin(of_pounds).set_shader_parameter(&"cosmic", 1.0 if on else 0.0)


func _bowl(player: Player) -> void:
	var from := player.camera.global_position
	var ahead := Vector3(sin(player.yaw), 0, cos(player.yaw)) * -1.0
	var body := Hands.of(player).put_down()
	if body == null:
		return
	# Set it going just in front of the feet, but not through a wall.
	var start := player.global_position + ahead * 0.5
	var query := PhysicsRayQueryParameters3D.create(from, start + Vector3.UP * 0.3, 1, [player.get_rid()])
	if not player.get_world_3d().direct_space_state.intersect_ray(query).is_empty():
		start = player.global_position
	body.global_transform = Transform3D(Basis(Vector3.UP, player.yaw), start + Vector3.UP * 0.08)
	body.linear_velocity = ahead * THROW + player.velocity * 0.5
	body.angular_velocity = Vector3.UP.cross(ahead) * THROW / BowlingPlay.BALL * 0.6
	Sounds.play(body, "bowling_ball_down", Vector3.ZERO, -6.0)


func _enter_tree() -> void:
	_body = get_parent() as RigidBody3D
	if _body == null:
		set_physics_process(false)
		return
	# Hands drops things as boxes. A ball should roll.
	var shape := _body.get_node_or_null(^"Shape") as CollisionShape3D
	if shape != null and not shape.shape is SphereShape3D:
		shape.shape = SphereShape3D.new()
		(shape.shape as SphereShape3D).radius = BowlingPlay.BALL
	_body.linear_damp = 0.12
	_body.angular_damp = 0.25
	set_physics_process(true)


func _exit_tree() -> void:
	if _rumble != null:
		_rumble.queue_free()
		_rumble = null


func _physics_process(_delta: float) -> void:
	if _body == null or _body.sleeping:
		return
	var speed := _body.linear_velocity.length()
	if speed > 0.3:
		if _rumble == null:
			_rumble = _make_rumble()
			_rumble.play()
		_rumble.volume_db = linear_to_db(clampf(speed / 9.0, 0.02, 0.8))
		_rumble.pitch_scale = clampf(0.6 + speed * 0.07, 0.6, 1.3)
		for lane: Node in get_tree().get_nodes_in_group(BowlingLane.GROUP):
			if (lane as BowlingLane).catch_loose(self, _body):
				return
	elif _rumble != null:
		_rumble.queue_free()
		_rumble = null


func _make_rumble() -> AudioStreamPlayer3D:
	Sounds.set_up()
	var speaker := AudioStreamPlayer3D.new()
	speaker.stream = Sounds.stream("loop_bowling_roll")
	speaker.bus = Sounds.ROOM_BUS
	speaker.unit_size = 3.0
	speaker.max_distance = 30.0
	add_child(speaker)
	return speaker
