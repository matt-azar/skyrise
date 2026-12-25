class_name MobyChapelCoat
extends Prop
## What Father Mapple took off before he went up: his tarpaulin hat, his pilot cloth
## jacket and his overshoes, "one by one removed, and hung up in a little space in an
## adjacent corner". They drip.

const DRIPS: Array[Vector3] = [Vector3(-0.1, 0.72, 0.18), Vector3(0.14, 0.72, 0.22), Vector3(0.62, 1.52, 0.2)]

@export var hat_at := Vector3(0.62, 1.70, 0.05)

var _next := 2.0
var _felt := 0
var _tried := 0


func _ready() -> void:
	handle("Feel the coat", Vector3(0.62, 1.05, 0.34), Vector3(0, 1.22, 0.18), func(_player: Player) -> void:
		_felt += 1
		sound("moby_chapel_wool", Vector3(0, 1.2, 0.2), -5.0, 0.8)
		sound("moby_chapel_drip", Vector3(0, 0.7, 0.2), -6.0)
		Captions.say(self, "The coat is wet through. “...his great pilot cloth jacket seemed almost to drag him to the floor...”" if _felt % 2 == 1 else "There is a psalm, a pencil and a biscuit in the pocket."))
	handle("Shake out the hat", Vector3(0.46, 0.46, 0.34), hat_at + Vector3(0, 0.02, 0.12), func(_player: Player) -> void:
		_tried += 1
		sound("moby_chapel_wool", hat_at, -5.0, 1.3)
		for i: int in 5:
			get_tree().create_timer(0.15 + i * 0.13).timeout.connect(func() -> void: sound("moby_chapel_drip", hat_at - Vector3(0, 1.0, 0), -9.0, randf_range(0.8, 1.4)))
		Captions.say(self, "The brim was full of sleet." if _tried == 1 else "There is still a little sleet in the brim."))


func _process(delta: float) -> void:
	_next -= delta
	if _next > 0.0:
		return
	_next = randf_range(1.4, 4.5)
	var camera := get_viewport().get_camera_3d()
	if camera != null and camera.global_position.distance_to(global_position) < 7.0:
		var from: Vector3 = DRIPS.pick_random()
		var drop := ball(0.005, from, "#aebcc4 r0.1")
		drop.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		var fall := create_tween()
		fall.tween_property(drop, ^"position:y", 0.01, sqrt(from.y / 4.9)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		fall.tween_callback(func() -> void:
			sound("moby_chapel_drip", drop.position, -16.0, randf_range(0.85, 1.25))
			drop.queue_free())
