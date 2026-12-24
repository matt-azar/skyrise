class_name GymBallFeeder
extends Prop
## The Ball Boy: a machine under the north basket that draws loose balls across the
## floor to its mouth and throws them back to whoever is shooting.

const MOUTH := Vector3(0, 0.12, 0.42)
const BARREL := Vector3(0, 1.12, 0.4)
const HOLDS := 6
const REACH := 15.0 ## Meters it can throw.
const PULL := 5.0
const TIRED := 9.0 ## Seconds of pulling at one ball before giving up on it.

var on := false
var stock := 3

var _hopper: Array[MeshInstance3D] = []
var _hum: AudioStreamPlayer3D
var _lamp: MeshInstance3D
var _switch: Interactable
var _lever: Node3D
var _arm: Node3D
var _next := 1.0
var _pulled: Dictionary[GymBall, float] = {}


func _ready() -> void:
	remember()
	add_to_group(&"gym_court_feeder")
	for i: int in HOLDS:
		var ball := GymBall.look()
		ball.position = Vector3((i % 3 - 1) * 0.245, 1.52 + (i / 3) * 0.19, -0.13 + (i / 3) * 0.02)
		ball.basis = Basis.from_euler(Vector3(i * 2.1, i * 1.3, 0.4))
		add_child(ball)
		_hopper.append(ball)
	words("BALL BOY", 0.13, Vector3(0, 0.52, 0.315), Color("f1ece0"), "round")
	_arm = pivot(Vector3(0, 1.12, 0.1))
	cylinder(0.1, 0.02, Vector3(0, 0, 0.16), "#b9bdc2 r0.35 m1", _arm).rotation.x = PI / 2.0
	_lever = pivot(Vector3(0.47, 0.98, 0.12))
	tube([Vector3.ZERO, Vector3(0.05, 0.0, 0.0), Vector3(0.05, 0.11, 0)], 0.008, "chrome", _lever)
	ball(0.018, Vector3(0.05, 0.12, 0), "#1d1f24 r0.4", _lever)
	_lamp = ball(0.016, Vector3(0.36, 1.27, 0.355), "#5a1f12 r0.3")
	_switch = handle("Switch on the Ball Boy", Vector3(0.22, 0.34, 0.3), Vector3(0.52, 1.02, 0.12), func(_player: Player) -> void: switch(not on))
	_show()
	set_physics_process(false)


func switch(new_on: bool) -> void:
	on = new_on
	_next = 1.2
	_pulled.clear()
	set_physics_process(on)
	sound("alarm_lever", _lever.position, -8.0)
	_show()


func _show() -> void:
	_switch.prompt = "Switch %s the Ball Boy" % ("off" if on else "on")
	_lever.rotation.x = 0.0 if on else 0.9
	_lamp.material_override = Blocks.material("#ff7a2a r0.3 g4" if on else "#5a1f12 r0.3")
	for i: int in HOLDS:
		_hopper[i].visible = i < stock
	if on and _hum == null:
		_hum = loop("loop_gym_court_vacuum", MOUTH, -15.0, 22.0)
		_hum.play()
	elif not on and _hum != null:
		_hum.queue_free()
		_hum = null


func _physics_process(delta: float) -> void:
	var court := GymCourt.of(self)
	if court == null or not court.has_player():
		return
	_draw_in(court, delta)
	_next -= delta
	if _next > 0.0 or stock == 0 or court.player.station != null:
		return
	_next = 0.12
	var chest := court.player.global_position + Vector3.UP * 1.2
	var from := to_global(BARREL)
	var away := from.distance_to(chest)
	if away > REACH or away < 1.2 or Hands.of(court.player).item != null:
		return
	for ball: GymBall in court.balls:
		if not ball.down: # One in the air at a time.
			return
	_pitch(court, from, chest, away)


func _pitch(court: GymCourt, from: Vector3, chest: Vector3, away: float) -> void:
	stock -= 1
	_next = 0.7
	_show()
	var seconds := clampf(away / 12.0, 0.3, 1.2)
	var walking := Vector3(court.player.velocity.x, 0, court.player.velocity.z)
	var ball := court.release(from, GymShot.pass_to(from, chest + walking * seconds, seconds), Vector3.ZERO, "machine")
	ball.free = 0.0
	sound("gym_court_pitch", BARREL, -4.0)
	var kick := create_tween()
	kick.tween_property(_arm, "position:z", 0.24, 0.05)
	kick.tween_property(_arm, "position:z", 0.1, 0.4)


func _draw_in(court: GymCourt, delta: float) -> void:
	var mouth := to_global(MOUTH)
	for ball: GymBall in court.balls.duplicate():
		if not ball.down or ball.free < 0.9 or not ball.kept or not ball.by.is_empty() and ball.by != "machine":
			continue
		var way := mouth - ball.global_position
		var high := ball.global_position.y - mouth.y
		way.y = 0.0
		if way.length() < 0.3 and high < 0.5:
			_swallow(court, ball)
			continue
		var spent: float = _pulled.get(ball, 0.0)
		if stock >= HOLDS or spent > TIRED or high > 0.6:
			continue
		_pulled[ball] = spent + delta
		if not ball.is_awake():
			ball.wake()
			ball.resting = true
		ball.velocity = ball.velocity.move_toward(way.normalized() * clampf(way.length() * 1.6, 2.2, 6.0) + Vector3.UP * ball.velocity.y, PULL * delta)


func _swallow(court: GymCourt, ball: GymBall) -> void:
	_pulled.erase(ball)
	court.remove(ball)
	stock += 1
	sound("gym_court_swallow", MOUTH, -5.0)
	_show()


func capture() -> Variant:
	return {"on": on, "stock": stock}


func restore(state: Variant) -> void:
	on = state.on
	stock = clampi(int(state.stock), 1, HOLDS)
	set_physics_process(on)
	_show()
