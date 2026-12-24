extends Prop
## A floor pump with a gauge. With a ball in hand it goes into the ball, and the
## flat one by the wall comes back to life after a few strokes.

const FULL := 1.0
const STROKE := 0.13

var _rod: Node3D
var _needle: Node3D
var _busy := false


func _ready() -> void:
	_rod = pivot(Vector3(0, 0.5, 0))
	cylinder(0.006, 0.36, Vector3(0, -0.12, 0), "chrome", _rod)
	tube([Vector3(-0.12, 0.06, 0), Vector3(0.12, 0.06, 0)], 0.014, "#1d1f24 r0.6", _rod)
	_needle = pivot(Vector3(0.0, 0.13, 0.071))
	box(Vector3(0.003, 0.026, 0.002), Vector3(0, 0.01, 0), "#d8261c r0.5", _needle)
	_point(0.0)
	handle("Work the pump", Vector3(0.3, 0.62, 0.26), Vector3(0, 0.32, 0), _pump)


func _point(pounds: float) -> void:
	_needle.rotation.z = deg_to_rad(130.0 - clampf(pounds, 0.0, 14.0) / 14.0 * 260.0)


func _pump(player: Player) -> void:
	if _busy:
		return
	_busy = true
	var ball := Hands.of(player).item as GymHeldBall
	sound("gym_court_pump", Vector3(0, 0.3, 0), -5.0, randf_range(0.95, 1.05))
	var stroke := create_tween()
	stroke.tween_property(_rod, "position:y", 0.72, 0.22)
	stroke.tween_property(_rod, "position:y", 0.46, 0.33)
	stroke.tween_property(_rod, "position:y", 0.5, 0.1)
	stroke.tween_callback(func() -> void: _busy = false)
	var pounds := 2.0
	if ball != null:
		ball.pump_up(minf(ball.air + STROKE, FULL + 0.08))
		pounds = remap(ball.air, 0.5, 1.0, 1.0, 8.0)
		if ball.air >= FULL + 0.07:
			Captions.say(self, "Nine pounds. That will do.", 2.0)
	stroke.parallel().tween_method(_point, 0.0, pounds, 0.3)
	stroke.tween_interval(0.9)
	stroke.tween_method(_point, pounds, 0.0, 0.8)
