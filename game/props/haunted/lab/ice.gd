class_name HauntedIceBlock
extends HauntedProp
## A block of ice with something ticking in it, and a pick. The origin is the
## top of the table it stands on.

const HITS := 9

var left := HITS

var _ice: Node3D
var _watch: Node3D
var _hand: Node3D
var _pick: Node3D
var _use: Interactable
var _tick := 0.0


func _ready() -> void:
	remember()
	_ice = pivot(Vector3(0, 0.17, 0))
	rounded(Vector3(0.43, 0.33, 0.29), 0.035, Vector3.ZERO, "#bfe0f0 r0.03 a0.45", _ice)
	for lump: Array in [[Vector3(-0.19, 0.13, 0.11), 0.4], [Vector3(0.18, 0.14, -0.1), -0.6], [Vector3(0.2, -0.08, 0.12), 0.9], [Vector3(-0.17, -0.1, -0.11), 0.2], [Vector3(0.02, 0.155, 0.1), -0.3]]:
		var chunk := rounded(Vector3(0.1, 0.07, 0.085), 0.02, lump[0], "#cfe8f4 r0.08 a0.4", _ice)
		chunk.rotation = Vector3(lump[1] * 0.4, lump[1], lump[1] * 0.3)
	for crack: Array in [[Vector3(-0.08, 0.05, 0.02), 0.6], [Vector3(0.09, -0.03, -0.04), -0.9], [Vector3(0.1, 0.08, 0.06), 0.2], [Vector3(-0.11, -0.08, 0.04), -0.4]]:
		var seam := box(Vector3(0.002, 0.12, 0.05), crack[0], "#eef8fc r0.2 a0.5", _ice)
		seam.rotation = Vector3(0.3, crack[1], crack[1] * 0.7)
	_watch = pivot(Vector3(0.02, 0.1, 0.02))
	_watch.rotation = Vector3(-0.5, 0.3, 0.2)
	cylinder(0.034, 0.012, Vector3.ZERO, "#c8a050 r0.25 m1", _watch).rotation.x = PI / 2.0
	cylinder(0.03, 0.002, Vector3(0, 0, 0.0065), "#f4eeda r0.4", _watch).rotation.x = PI / 2.0
	tube([Vector3(0, 0.034, 0), Vector3(0, 0.044, 0), Vector3(0.06, 0.05, 0.01), Vector3(0.1, 0.02, 0.02), Vector3(0.13, -0.04, 0)] as Array[Vector3], 0.0022, "#c8a050 r0.25 m1", _watch)
	_hand = pivot(Vector3(0, 0, 0.0085), _watch)
	box(Vector3(0.0018, 0.024, 0.001), Vector3(0, 0.01, 0), "#1a1410", _hand)
	_pick = pivot(Vector3(0.34, 0.012, 0.1))
	_pick.rotation = Vector3(0, 0.4, PI / 2.0)
	lathe([Vector2(0, -0.1), Vector2(0.004, -0.07), Vector2(0.004, 0), Vector2(0.012, 0.005), Vector2(0.015, 0.05), Vector2(0.012, 0.1), Vector2(0, 0.105)], Vector3.ZERO, "haunted_wood", _pick)
	_use = handle("", Vector3(0.5, 0.42, 0.36), Vector3(0, 0.18, 0), _chip)
	_show()


func _chip(_by: Player) -> void:
	if left <= 0:
		sound("clock_tick", _watch.position, -6.0)
		var now := Time.get_datetime_dict_from_system()
		Captions.say(self, "It says %d:%02d. Engraved on the back: J. from E., 1874." % [posmod(int(now.hour) - 1, 12) + 1, now.minute])
		return
	left -= 1
	sound("haunted_lab_ice", Vector3(0, 0.3, 0.1), -7.0, randf_range(0.9, 1.15))
	HauntedLab.puff(self, Vector3(randf_range(-0.1, 0.1), 0.2, 0.15), Color(0.9, 0.97, 1.0, 0.9), 18, 0.022, 0.9, 5.0, 0.7)
	var stab := create_tween()
	stab.tween_property(_pick, ^"position", Vector3(0.05, 0.42, 0.18), 0.07)
	stab.parallel().tween_property(_pick, ^"rotation", Vector3(0.6, 0, 0.0), 0.07)
	stab.tween_property(_pick, ^"position", Vector3(0.03, 0.34, 0.12), 0.05)
	stab.tween_property(_pick, ^"position", Vector3(0.34, 0.012, 0.1), 0.25)
	stab.parallel().tween_property(_pick, ^"rotation", Vector3(0, 0.4, PI / 2.0), 0.25)
	if left == 0:
		sound("haunted_lab_freeze", Vector3(0, 0.1, 0), -6.0)
		Captions.say(self, "The watch is out of the ice. It is running.")
		fact("haunted_lab_watch")
	elif left == HITS - 1:
		Captions.say(self, "There is a gold watch in the ice.")
	_show()


func _show() -> void:
	var t := float(left) / HITS
	_ice.scale = Vector3(0.35 + 0.65 * t, 0.3 + 0.7 * t, 0.42 + 0.58 * t)
	_ice.position.y = 0.17 * _ice.scale.y
	_ice.rotation.y = 0.13 * (HITS - left)
	_ice.visible = left > 0
	_watch.position.y = 0.1 if left > 0 else 0.014
	_watch.rotation = Vector3(-0.5, 0.3, 0.2) if left > 0 else Vector3(-PI / 2.0, 0, 0.3)
	_use.prompt = "Chip the ice" if left > 0 else "Look at the watch"


func _process(delta: float) -> void:
	_tick += delta
	if _tick < 1.0:
		return
	_tick = 0.0
	if HauntedLab.is_near(self, 4.0):
		_hand.rotation.z -= TAU / 60.0
		sound("clock_tick", _watch.position, -26.0 + 1.4 * (HITS - left), 1.3)


func capture() -> Variant:
	return left


func restore(state: Variant) -> void:
	left = int(state)
	_show()
