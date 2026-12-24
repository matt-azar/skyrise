class_name MobyChaseDay
extends RefCounted
## One day of the chase. Each beat is a pair of methods, `enter_<beat>` (if it needs one)
## and `run_<beat>(delta)`, and ends by calling `h.go`.

var h: MobyChaseHunt


func _init(hunt: MobyChaseHunt) -> void:
	h = hunt


func begin() -> void:
	pass


## Takes away whatever the day made.
func clean_up() -> void:
	pass


## The beats in the order they come.
func beats() -> Array[StringName]:
	return []


func stroke_seconds() -> float:
	return 2.3


## True while the oars that aren't rowing are held up out of the water.
func peaks() -> bool:
	return false


## How much of the boat's rolling the player's eyes share.
func tossing() -> float:
	return 0.45


func sea_loudness() -> float:
	return 1.0


## An iron went into the sea.
func missed() -> void:
	pass


func pilot(_t: float) -> void:
	pass


# The night after a day, towed astern of the ship

func enter_night() -> void:
	h.day_done.emit(h.day)
	h.rowing = false
	h.fast = false
	h.adrift = Vector3.INF
	h.world.clear()
	h.world.set_weather(&"night")
	h.world.ghost_shine = 0.16
	h.rig.visible = true
	h.rig.hull.visible = true
	h.rig.broken.visible = false
	h.lift = Transform3D.IDENTITY
	h.heel = 0.0
	h.rig.water = 0.0
	h.forward_wanted = 0.0
	h.forward = 0.0
	h.rig.raise_waif(0.0)
	for piece: Node3D in h.drift:
		piece.queue_free()
	h.drift.clear()
	for oar: Node3D in h.rig.oars:
		oar.visible = true
	h.rig.light(true)
	h.speed = 1.6
	h.turn = 0.0
	h.whale.visible = false
	h.him = h.at + Vector3(0, -60, 0)
	h.him_breathes = false
	h.world.birds.visible = false
	h.ship_yaw = h.yaw
	h.ship_at = h.at + h.ahead() * 46.0 + h.right() * 7.0
	h.ship_tilt = Vector3.ZERO
	h.ship_down = 0.0
	h.rig.outboard.visible = true
	h._smooth = h.world.afloat(h.at, h.yaw, MobyChaseRig.LENGTH, 0.9)
	h.hint("Space: the %s day.   Esc: back aboard." % ["", "second", "third", ""][h.day])


func run_night(delta: float) -> void:
	h.speed = 1.6
	h.ship_at = h.at + h.ahead() * 46.0 + h.right() * 7.0
	h.rig.outboard.lay(MobyChaseRig.CHOCKS, h.rig.transform.affine_inverse() * (h.ship.transform * Vector3(-1.0, 3.4, 16.4)), 1.4)
	# Something white keeps pace with the boat, deep down, and only for a while.
	h.whale.visible = h.t > 16.0
	h.him = h.at - h.right() * 9.0 + h.ahead() * (8.0 - (h.t - 16.0) * 0.55) + Vector3.UP * (-12.0 - absf(h.t - 26.0) * 0.6)
	h.him_yaw = h.yaw
	h.whale.swim(delta, 0.14)
	if fmod(h.t, 14.0) < delta and h.t > 1.0:
		h.hint("Space: the %s day.   Esc: back aboard." % ["", "second", "third", ""][h.day])
	if h.pressed and h.t > 1.2:
		h.start(h.day + 1)


# What several days share

func rows(place: Vector3, top_speed: float, delta: float) -> void:
	h.rowing = true
	h.chase(place, top_speed, delta)
	if h.t > 9.0 and h.good_pulls < 2 and fmod(h.t, 9.0) < delta:
		h.hint("Space as the blades drop: pull.")


## Throws his whole length into the air and down again. `s` runs from 0 to 1, `out` is how
## high the middle of him goes, and `over` how far he rolls.
func leap(s: float, from: Vector3, out: float, over: float, travel: float) -> void:
	h.him = from + h.his_ahead() * travel * s
	h.him.y = lerpf(-13.0, -3.5, s) + (out + 8.25) * 4.0 * s * (1.0 - s)
	h.him_pitch = lerpf(1.25, -0.15, smoothstep(0.12, 0.95, s))
	h.him_roll = over * smoothstep(0.15, 0.95, s)
	h.whale.arch = -0.022 * sin(s * PI)
	h.whale.beat_size = 0.5
	h.whale.jaw = 0.18 * sin(s * PI)
