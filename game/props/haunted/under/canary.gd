class_name HauntedCanary
extends HauntedProp
## A clockwork canary. Wound up, it sings, unless something in the room is not
## alive: then it stops and looks straight at it.

const PERCH := Vector3(0, 1.5, 0)
const SONG := 4.4
const SENSES := 9.0

var wound := 0.0
var is_afraid := false

var _bird: Node3D
var _beak: Node3D
var _tail: Node3D
var _next := 0.0
var _late := 0.0


func _ready() -> void:
	_bird = pivot(PERCH)
	var yellow := "#d8b030 r0.35 m0.35"
	var body := ball(0.03, Vector3(0, 0.03, 0), yellow, _bird)
	body.scale = Vector3(0.85, 1.0, 1.25)
	body.rotation.x = -0.5
	ball(0.019, Vector3(0, 0.066, 0.022), yellow, _bird)
	for side: float in [-1.0, 1.0]:
		ball(0.0035, Vector3(side * 0.013, 0.071, 0.034), "#0a0a0a r0.1", _bird)
		var wing := ball(0.022, Vector3(side * 0.024, 0.03, -0.008), "#b8902a r0.35 m0.5", _bird)
		wing.scale = Vector3(0.25, 0.7, 1.3)
		tube([Vector3(side * 0.009, 0.008, 0.004), Vector3(side * 0.01, -0.008, 0.004)], 0.0016, "haunted_brass", _bird)
	_beak = pivot(Vector3(0, 0.064, 0.04), _bird)
	var tip := lathe([Vector2(0.006, 0), Vector2(0, 0.016)], Vector3.ZERO, "#c86a20 r0.4", _beak)
	tip.rotation.x = PI / 2.0
	_tail = pivot(Vector3(0, 0.02, -0.03), _bird)
	box(Vector3(0.018, 0.004, 0.05), Vector3(0, -0.006, -0.022), "#b8902a r0.35 m0.5", _tail)
	cylinder(0.003, 0.03, Vector3(0, 0.04, -0.045), "haunted_brass", _bird).rotation.x = PI / 2.0
	rounded(Vector3(0.022, 0.012, 0.003), 0.001, Vector3(0, 0.04, -0.062), "haunted_brass", _bird)
	handle("Wind the canary", Vector3(0.36, 0.5, 0.36), PERCH + Vector3(0, 0.05, 0), func(_by: Player) -> void: wind())


func wind() -> void:
	wound = minf(wound + 32.0, 60.0)
	_next = 1.1
	sound("haunted_under_wind_key", PERCH, -8.0)
	fact("haunted_canary")


## What it can feel: a ghost that shows, or the spirit lantern's light on something hidden.
func feels() -> Vector3:
	for ghost: Node in get_parent().find_children("*", "Node3D", true, false):
		if ghost is HauntedGhost and (ghost as HauntedGhost).is_here() and (ghost as Node3D).global_position.distance_to(global_position) < SENSES:
			return (ghost as Node3D).global_position
	var held := Hands.carried(self) as HauntedLantern
	if held != null and held.is_spirit and held.global_position.distance_to(global_position) < 5.0:
		# Behind the one who holds the light. That is all it will say.
		var house := HauntedHouse.of(self)
		return house.player().global_position + house.player().camera.global_basis.z * 1.5
	return Vector3.INF


func _process(delta: float) -> void:
	if wound <= 0.0 or not HauntedUnder.near(self, 12.0):
		return
	wound -= delta
	_late -= delta
	if _late <= 0.0:
		_late = 0.4
		var there := feels()
		if there.is_finite() != is_afraid:
			is_afraid = there.is_finite()
			if is_afraid:
				Captions.say(self, "The canary stops. It is looking behind you.")
				_next = 1.5
		if is_afraid:
			var way := to_local(there)
			create_tween().tween_property(_bird, ^"rotation:y", atan2(way.x, way.z), 0.12)
	if is_afraid:
		return
	_next -= delta
	if _next <= 0.0 and wound > SONG:
		_next = SONG + randf_range(0.4, 1.6)
		sound("haunted_under_canary", PERCH, -8.0, randf_range(0.97, 1.03))
	var t := Time.get_ticks_msec() / 1000.0
	var is_singing := _next > 1.0
	_beak.scale = Vector3.ONE * (1.0 + 0.5 * maxf(sin(t * 26.0), 0.0) * (1.0 if is_singing else 0.0))
	_tail.rotation.x = 0.35 * sin(t * 9.0) * (1.0 if is_singing else 0.15)
	_bird.rotation.y = lerp_angle(_bird.rotation.y, 0.7 * signf(sin(t * 0.9)), 1.0 - exp(-12.0 * delta))
