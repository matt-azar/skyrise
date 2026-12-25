class_name D94Globe
extends Prop
## A globe of the sky on a gilded stand. A push turns it, and the whole sky turns with it. Left
## alone, both come back to where they were.

const BALL := preload("res://game/props/finale/paradiso/d94_globe.gdshader")
const HIGH := 1.12
const PUSH := 0.85 # Radians in a second.
const REST := 5.0 # Seconds until it goes back.

var speed := 0.0

var _ball: Node3D
var _still := 0.0
var _hum: AudioStreamPlayer3D


func _ready() -> void:
	var stand := pivot(Vector3.UP * HIGH)
	var heaven := D94Heaven.of(self)
	heaven.piece("globe", heaven.gold(0.0), stand)
	_ball = pivot(Vector3.ZERO, stand)
	var mesh := SphereMesh.new()
	mesh.radius = 0.40
	mesh.height = 0.80
	mesh.radial_segments = 64
	mesh.rings = 32
	var material := ShaderMaterial.new()
	material.shader = BALL
	heaven.follow(material)
	part(mesh, Vector3.ZERO, _ball).material_override = material
	var solid := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 0.36
	shape.height = 1.5
	solid.shape = shape
	solid.position.y = 0.75
	add_child(solid)
	handle("Turn the globe", Vector3.ONE * 0.95, Vector3.UP * HIGH, func(_player: Player) -> void: push())
	_hum = loop("loop_d94_turning", Vector3.UP * HIGH, -60.0, 30.0)
	_turn()
	set_process(false)


func push() -> void:
	speed = minf(speed + PUSH, PUSH * 2.0)
	_still = 0.0
	sound("d94_push", Vector3.UP * HIGH, -10.0)
	if not _hum.playing:
		_hum.play()
	set_process(true)


func _process(delta: float) -> void:
	var heaven := D94Heaven.of(self)
	speed *= exp(-delta * 0.55)
	if speed < 0.02:
		speed = 0.0
		_still += delta
	heaven.turned = wrapf(heaven.turned + speed * delta, -PI, PI)
	var going := speed
	if _still > REST:
		var back := move_toward(heaven.turned, 0.0, delta * minf(0.35, 0.02 + absf(heaven.turned) * 0.8))
		going = absf(back - heaven.turned) / maxf(delta, 0.001)
		heaven.turned = back
		if is_zero_approx(back):
			heaven.turned = 0.0
			_hum.stop()
			set_process(false)
	_hum.volume_db = linear_to_db(clampf(going * 0.35, 0.0001, 0.35))
	_turn()


func _turn() -> void:
	_ball.basis = Basis(Vector3(0.28, 1, 0.12).normalized(), D94Heaven.of(self).turned + 2.2) * Basis(Vector3.BACK, 0.3)
