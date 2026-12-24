class_name MobyHoldLamp
extends Prop
## A whale-oil lamp hung from a deck beam. It swings with the ship while anybody is near,
## and can be snuffed and lit. The light it gives is in the floor's data.
##
## The origin is the hook it hangs from.

const NEAR := 13.0

@export var drop := 0.62 ## From the hook to the flame.
@export var lit := true
@export var luck := 0.0

var _swing: Node3D
var _flame: MeshInstance3D
var _use: Interactable


func _ready() -> void:
	remember()
	_swing = pivot(Vector3.ZERO)
	_swing.add_child(MobyHoldKit.show(MobyHoldKit.shared("hanging lamp %.2f" % drop, _build)))
	_flame = MobyHoldKit.show(MobyHoldKit.shared("lamp flames", func(kit: MobyHoldKit) -> void:
		for x: float in [-0.062, 0.062]:
			kit.from(Transform3D(Basis.IDENTITY, Vector3(x, 0, 0)))
			flame(kit)))
	_flame.position.y = -drop
	_swing.add_child(_flame)
	_use = handle("", Vector3(0.26, 0.34, 0.26), Vector3(0, -drop, 0), func(_player: Player) -> void:
		_light(not lit)
		sound("moby_hold_match" if lit else "moby_hold_snuff", Vector3(0, -drop, 0), -8.0), _swing)
	_light(lit)
	set_process(false)
	var seen := VisibleOnScreenNotifier3D.new()
	seen.aabb = AABB(Vector3(-0.4, -drop - 0.3, -0.4), Vector3(0.8, drop + 0.4, 0.8))
	add_child(seen)
	seen.screen_entered.connect(set_process.bind(true))
	seen.screen_exited.connect(set_process.bind(false))


## How far the ship leans just now, in radians. Everything that hangs in her agrees.
static func roll(luck_now := 0.0) -> float:
	var time := Time.get_ticks_msec() / 1000.0
	return 0.05 * sin(time * 0.62 + luck_now * 0.15) + 0.018 * sin(time * 1.07 + 1.0 + luck_now)


func _process(_delta: float) -> void:
	_swing.rotation.x = roll(luck)
	_swing.rotation.z = roll(luck + 4.0) * 0.4
	var flicker := 1.0 + 0.09 * sin(Time.get_ticks_msec() * 0.011 + luck * 9.0) * sin(Time.get_ticks_msec() * 0.0047)
	_flame.scale = Vector3(1, flicker, 1)


func _light(now: bool) -> void:
	lit = now
	_flame.visible = now
	_use.prompt = "Snuff the lamp" if now else "Light the lamp"


func capture() -> Variant:
	return lit


func restore(state: Variant) -> void:
	_light(bool(state))


static func flame(kit: MobyHoldKit) -> void:
	kit.turned([Vector2(0.0, -0.004), Vector2(0.0062, 0.004), Vector2(0.0074, 0.012), Vector2(0.0045, 0.026), Vector2(0.0, 0.042)], Vector3.ZERO, "flame", Vector3.UP, 8)


func _build(kit: MobyHoldKit) -> void:
	# A shallow iron pan with two spouts under a smoke bell, on a rod.
	kit.rod([Vector3(0, 0, 0), Vector3(0, -drop + 0.2, 0)], 0.006, "iron", 6)
	kit.rod([Vector3(0, 0.0, 0.015), Vector3(0, 0.025, 0), Vector3(0, 0.0, -0.015)], 0.006, "iron", 5)
	kit.turned([Vector2(0.115, 0.0), Vector2(0.085, 0.035), Vector2(0.03, 0.062), Vector2(0.0, 0.066)], Vector3(0, -drop + 0.15, 0), "tin", Vector3.UP, 18)
	kit.turned([Vector2(0.0, 0.055), Vector2(0.028, 0.052), Vector2(0.083, 0.028), Vector2(0.113, 0.0)], Vector3(0, -drop + 0.148, 0), "tarred", Vector3.UP, 18)
	for z: float in [-1.0, 1.0]:
		kit.rod([Vector3(0, -drop + 0.21, 0), Vector3(0, -drop + 0.13, z * 0.1), Vector3(0, -drop + 0.0, z * 0.088), Vector3(0, -drop - 0.03, z * 0.05)], 0.004, "iron", 5)
	kit.turned([Vector2(0, -0.085), Vector2(0.03, -0.085), Vector2(0.034, -0.075), Vector2(0.058, -0.06), Vector2(0.064, -0.035), Vector2(0.05, -0.02), Vector2(0, -0.016)], Vector3(0, -drop, 0), "pewter", Vector3.UP, 18)
	for x: float in [-1.0, 1.0]:
		kit.rod([Vector3(x * 0.045, -drop - 0.035, 0), Vector3(x * 0.062, -drop - 0.016, 0), Vector3(x * 0.062, -drop + 0.001, 0)], 0.007, "pewter", 7)


## A tin lantern to carry, its middle at the origin.
static func hand_lamp(kit: MobyHoldKit) -> void:
	kit.turned([Vector2(0, -0.13), Vector2(0.055, -0.13), Vector2(0.055, -0.115), Vector2(0.048, -0.11), Vector2(0, -0.11)], Vector3.ZERO, "tin", Vector3.UP, 14)
	kit.turned([Vector2(0.026, -0.11), Vector2(0.03, -0.085), Vector2(0.02, -0.07), Vector2(0.006, -0.066), Vector2(0.006, -0.05)], Vector3.ZERO, "pewter", Vector3.UP, 12)
	kit.turned([Vector2(0.06, 0.055), Vector2(0.03, 0.095), Vector2(0.014, 0.1), Vector2(0.014, 0.115), Vector2(0, 0.118)], Vector3.ZERO, "tin", Vector3.UP, 14)
	for i: int in 6:
		var angle := TAU * i / 6.0
		kit.rod([Vector3(cos(angle) * 0.05, -0.115, sin(angle) * 0.05), Vector3(cos(angle) * 0.05, 0.06, sin(angle) * 0.05)], 0.0025, "tin", 5)
	for y: float in [-0.06, 0.0]:
		var ring: Array[Vector3] = []
		for i: int in 17:
			ring.append(Vector3(cos(TAU * i / 16.0) * 0.053, y, sin(TAU * i / 16.0) * 0.053))
		kit.rod(ring, 0.002, "tin", 4)
	kit.rod([Vector3(0.05, 0.07, 0), Vector3(0.05, 0.14, 0), Vector3(0.025, 0.17, 0), Vector3(-0.025, 0.17, 0), Vector3(-0.05, 0.14, 0), Vector3(-0.05, 0.07, 0)], 0.003, "iron", 5)
	kit.turned([Vector2(0.0, -0.052), Vector2(0.0075, -0.044), Vector2(0.009, -0.034), Vector2(0.005, -0.016), Vector2(0.0, 0.002)], Vector3.ZERO, "flame", Vector3.UP, 8)
