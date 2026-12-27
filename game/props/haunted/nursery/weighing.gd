class_name HauntedWeighing
extends HauntedNursery
## A tall platform scale with a dial. When the visitor has stepped off, it goes on weighing Pip
## for a few seconds.

const HER := 47.0
const STAYS := 6.0 # Seconds that she stands there by herself.
const MOST := 300.0
const MIDDLE := Vector3(0, 1.5, 0.02)

var _needle: Node3D
var _plate: Node3D
var _station: PropStation
var _goal := 0.0
var _shown := 0.0
var _swing := 0.0
var _on := 0.0
var _said := false
var _alone_for := 0.0


func _ready() -> void:
	var root := pivot(Vector3.ZERO)
	rounded(Vector3(0.44, 0.09, 0.5), 0.02, Vector3(0, 0.05, 0.12), "#26201e r0.4", root)
	lathe([Vector2(0.12, 0), Vector2(0.12, 0.02), Vector2(0.07, 0.06), Vector2(0.05, 0.1), Vector2(0.045, 1.05), Vector2(0.065, 1.1), Vector2(0.07, 1.14), Vector2(0.05, 1.18), Vector2(0, 1.19)], Vector3(0, 0.09, -0.06), "#26201e r0.4", root)
	for ring: float in [0.2, 1.2]:
		part(HauntedShapes.lathe(PackedVector2Array([Vector2(0.046, 0), Vector2(0.056, 0.008), Vector2(0.046, 0.016)]), Blocks.material("haunted_brass"), 24), Vector3(0, ring, -0.06), root)
	part(HauntedShapes.lathe(PackedVector2Array([Vector2(0, -0.05), Vector2(0.2, -0.05), Vector2(0.215, -0.03), Vector2(0.215, 0.0), Vector2(0.2, 0.014), Vector2(0.186, 0.006), Vector2(0.186, 0.0), Vector2(0, 0.0)]), Blocks.material("haunted_brass"), 40), MIDDLE, root).rotation.x = PI / 2.0
	part(HauntedShapes.lathe(PackedVector2Array([Vector2(0.186, 0.001), Vector2(0, 0.001)]), Blocks.material("#ebe3cd r0.6"), 40), MIDDLE, root).rotation.x = PI / 2.0
	for i: int in 61:
		var angle := _angle(i * 5.0)
		var long := 0.022 if i % 10 == 0 else (0.014 if i % 2 == 0 else 0.008)
		var tick := box(Vector3(0.0016, long, 0.0006), MIDDLE + Vector3(sin(angle), cos(angle), 0) * (0.176 - long / 2.0) + Vector3(0, 0, 0.0014), "#2a201a r0.8", root)
		tick.rotation.z = -angle
	fuse(root)
	for i: int in 7:
		var angle := _angle(i * 50.0)
		words(str(i * 50), 0.026, MIDDLE + Vector3(sin(angle), cos(angle), 0) * 0.132 + Vector3(0, 0, 0.002), Color("2a201a"), "serif_bold")
	words("HONEST WEIGHT", 0.013, MIDDLE + Vector3(0, 0.055, 0.002), Color("6a1f1c"), "serif_bold")
	words("one person at a time", 0.012, MIDDLE + Vector3(0, -0.075, 0.002), Color("2a201a"), "script")
	_needle = pivot(MIDDLE + Vector3(0, 0, 0.006))
	part(HauntedShapes.prism(PackedVector2Array([Vector2(-0.004, -0.04), Vector2(0.004, -0.04), Vector2(0.0025, 0.15), Vector2(0, 0.162), Vector2(-0.0025, 0.15)]), 0.002, Blocks.material("#14100e r0.4")), Vector3.ZERO, _needle)
	cylinder(0.011, 0.008, Vector3.ZERO, "haunted_brass", _needle).rotation.x = PI / 2.0
	_plate = pivot(Vector3(0, 0.1, 0.16))
	rounded(Vector3(0.38, 0.02, 0.36), 0.006, Vector3.ZERO, "haunted_brass", _plate)
	for i: int in 5:
		box(Vector3(0.34, 0.002, 0.012), Vector3(0, 0.0105, (i - 2) * 0.06), "#26201e r0.7", _plate)
	fuse(_plate)
	_station = station("Step on the scale", "", Vector3(0.46, 1.6, 0.5), Vector3(0, 0.85, 0.05), MIDDLE + Vector3(0, 0.12, 0.62), MIDDLE)
	_station.began.connect(func() -> void:
		_goal = Player.POUNDS
		_on = 0.0
		_said = false
		sound(N + "clunk", Vector3(0, 0.1, 0.1), -8.0, 0.7)
		set_process(true))
	_station.finished.connect(_step_off)
	set_process(false)
	_turn()


func _process(delta: float) -> void:
	_swing += ((_goal - _shown) * 60.0 - _swing * 6.0) * delta
	_shown += _swing * delta
	_turn()
	_plate.position.y = 0.1 - 0.008 * clampf(_shown / Player.POUNDS, 0.0, 1.5)
	if not _station.in_use():
		_alone_for = maxf(_alone_for - delta, 0.0)
		if _alone_for == 0.0:
			_goal = 0.0
		if _goal == 0.0 and absf(_shown) < 0.2 and absf(_swing) < 0.5:
			set_process(false)
		return
	_on += delta
	if not _said and _on > 2.0:
		_said = true
		say("%d pounds." % Player.POUNDS, 2.0)


func _step_off() -> void:
	_goal = 0.0
	if not is_inside_tree():
		return
	var there := house()
	if not _said or there == null or there.is_rested("pip") or there.is_at_peace():
		return
	_goal = HER
	_alone_for = STAYS
	there.tell(&"weighed")


func _turn() -> void:
	_needle.rotation.z = -_angle(_shown)


static func _angle(pounds: float) -> float:
	return deg_to_rad(lerpf(-150.0, 150.0, pounds / MOST))
