class_name HauntedCuttingTable
extends HauntedSleep
## The table where a shroud is being made to the visitor's measure. Stand still
## and the tape comes up off the table by itself. The table is data.

const TOP := 0.9
const MEASURED: Array[String] = ["Height, five feet and some. The tape goes over your head to be sure.", "Across the shoulders, seventeen. It writes nothing down.", "Around the heart: it waits there longer than it needs to.", "Then it rolls itself up. It will be ready when you are."]
const AGAIN: Array[String] = ["The same as last time. A little less around the heart.", "The tape rolls itself up again. \"No change,\" somebody writes."]

var _tape: Node3D
var _use: Interactable
var _busy := false
var _shears: Node3D
var _snips := 0


func _ready() -> void:
	# The shroud, cut out and pinned over brown paper.
	part(draped(Vector2(1.9, 0.72), 0.0, 0.0, 0.003, Blocks.material("#8a7050 r0.95"), 3.0, 20), Vector3(-0.05, TOP + 0.004, 0))
	var shroud := part(draped(Vector2(1.72, 0.54), 0.0, 0.0, 0.006, cloth("#d2cabb r0.95"), 7.0, 36), Vector3(-0.02, TOP + 0.016, 0))
	shroud.name = "Shroud"
	var trim := pivot(Vector3.ZERO)
	for side: float in [-1.0, 1.0]:
		for i: int in 17:
			ball(0.0045, Vector3(-0.83 + i * 0.1, TOP + 0.028, side * 0.245), "#1a161c r0.1" if i % 4 else "#a02028 r0.2", trim)
		box(Vector3(1.6, 0.002, 0.004), Vector3(-0.02, TOP + 0.0255, side * 0.215), "#8a8478 r1", trim)
	fuse(trim)
	var card := words("For the visitor\nMade to measure", 0.03, Vector3(0.62, TOP + 0.034, 0.05), Color("2a2030"), "hand")
	card.rotation = Vector3(-PI / 2.0, 0.12, 0)
	box(Vector3(0.26, 0.002, 0.11), Vector3(0.62, TOP + 0.03, 0.055), "#e6dcc0 r0.9").rotation.y = 0.12
	_tape = pivot(Vector3(-0.72, TOP + 0.03, 0.34))
	var roll := pivot(Vector3.ZERO, _tape)
	lathe([Vector2(0.008, 0), Vector2(0.034, 0), Vector2(0.034, 0.016), Vector2(0.008, 0.016), Vector2(0.008, 0)] as Array[Vector2], Vector3.ZERO, "#c8a84a r0.7", roll)
	tube([Vector3(0.034, 0.008, 0), Vector3(0.09, 0.006, 0.03), Vector3(0.14, 0.003, 0.01)] as Array[Vector3], 0.004, "#c8a84a r0.7", roll)
	fuse(_tape)
	_use = handle("Stand still and be measured", Vector3(0.3, 0.16, 0.24), _tape.position + Vector3(0.05, 0.05, 0), _measure)
	_shears = pivot(Vector3(0.93, TOP + 0.02, 0.33))
	for side: float in [-1.0, 1.0]:
		var blade := pivot(Vector3.ZERO, _shears)
		blade.rotation.y = 2.2 + side * 0.16
		box(Vector3(0.014, 0.004, 0.15), Vector3(side * 0.004, 0.002 * side, -0.08), "haunted_silver", blade)
		tube([Vector3(0, 0, 0), Vector3(side * 0.012, 0, 0.05), Vector3(side * 0.034, 0, 0.09), Vector3(side * 0.022, 0, 0.13), Vector3(side * -0.002, 0, 0.11), Vector3(0, 0, 0.05)] as Array[Vector3], 0.0055, "haunted_iron", blade)
	handle("Use the shears", Vector3(0.26, 0.1, 0.24), _shears.position + Vector3(0, 0.04, 0), func(_player: Player) -> void:
		sound(A + "shears", _shears.position, -6.0)
		for side: int in 2:
			var blade := _shears.get_child(side) as Node3D
			var turn := create_tween().set_trans(Tween.TRANS_SINE)
			for wide: float in [0.34, 0.03, 0.34, 0.16]:
				turn.tween_property(blade, "rotation:y", 2.2 + (-1.0 if side == 0 else 1.0) * wide, 0.16)
		Captions.say(self, ["Somewhere on the floor below, a thread goes slack.", "You cut the air. The air closes again.", "That was not your thread. You hope."][mini(_snips, 2)])
		_snips += 1)


func _measure(player: Player) -> void:
	if _busy:
		return
	_busy = true
	allow(_use, false)
	var lines := AGAIN if house() != null and house().memory.has("sleep_measured") else MEASURED
	var home := _tape.transform
	for i: int in lines.size():
		var eye := to_local(player.camera.global_position)
		var ahead := (global_basis.inverse() * -player.camera.global_basis.z) * Vector3(1, 0, 1)
		ahead = ahead.normalized()
		var across := ahead.cross(Vector3.UP)
		var to: Vector3 = [eye + ahead * 0.55 + Vector3(0, 0.12, 0), eye + ahead * 0.5 + across * 0.26 - Vector3(0, 0.2, 0), eye + ahead * 0.42 - Vector3(0, 0.33, 0), home.origin][i if lines.size() > 2 else i * 3]
		var fly := create_tween().set_trans(Tween.TRANS_SINE)
		fly.tween_property(_tape, "position", to, 1.1)
		fly.parallel().tween_property(_tape, "rotation", Vector3(1.2, i * 2.0, 0.3) if to != home.origin else Vector3.ZERO, 1.1)
		sound(A + "tape", to, -10.0, randf_range(0.95, 1.06))
		Captions.say(self, lines[i], 3.4)
		if not await pause(3.4):
			return
	_tape.transform = home
	if house() != null:
		house().memory["sleep_measured"] = true
		house().tell(&"measured")
	allow(_use, true)
	_busy = false
