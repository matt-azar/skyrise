class_name MobyCabinOpens
extends Prop
## A lid, door or drawer that opens, and what is said the first times it does.
## The still parts and whatever is inside are the prop's boxes.

@export_enum("lid", "door", "drawer") var style := "lid"
## The size of the moving part, and the middle of its hinged edge (for a drawer, its middle).
@export var size := Vector3(0.9, 0.04, 0.5)
@export var at := Vector3(0, 0.5, -0.25)
@export var material := "moby_timber_loose"
@export var trim := "#26282a r0.6 m0.6"
@export var title := "chest"
@export var angle := 82.0
@export var right := false
## Said in turn, each time it opens.
@export var lines: PackedStringArray = []
@export var opening := "moby_cabin_lid"
@export var closing := "moby_cabin_lid"
@export var louvers := false

var is_open := false

var _moving: Node3D
var _handle: Interactable
var _said := 0


func _ready() -> void:
	remember()
	_moving = pivot(at)
	var middle := Vector3(0, 0, size.z / 2.0)
	if style == "door":
		middle = Vector3((-1.0 if right else 1.0) * size.x / 2.0, 0, 0)
	elif style == "drawer":
		middle = Vector3.ZERO
	part(HotelParts.merge(_parts()), middle, _moving)
	_handle = handle("", size + Vector3.ONE * 0.03, middle, func(_player: Player) -> void: swing(not is_open), _moving)
	swing(false, true)


func _parts() -> Array:
	var made: Array = []
	match style:
		"lid":
			made.append(HotelParts.box(size.x, size.y, size.z, 0, -size.y / 2.0, 0, material, 0.008))
			for side: float in [-1.0, 1.0]:
				made.append(HotelParts.box(0.035, 0.004, size.z + 0.004, side * size.x * 0.34, size.y / 2.0, 0, trim))
			made.append(HotelParts.box(0.05, 0.06, 0.008, 0, -0.045, size.z / 2.0 + 0.004, trim, 0.003))
		"door":
			var frame := 0.05
			for side: float in [-1.0, 1.0]:
				made.append(HotelParts.box(frame, size.y, size.z, side * (size.x - frame) / 2.0, -size.y / 2.0, 0, material, 0.003))
			for end: float in [-size.y / 2.0, size.y / 2.0 - frame]:
				made.append(HotelParts.box(size.x - 2.0 * frame, frame, size.z, 0, end, 0, material))
			if louvers:
				for i: int in floori((size.y - 2.0 * frame) / 0.032):
					made.append(HotelParts.turned(HotelParts.box(size.x - 2.0 * frame, 0.005, 0.03, 0, -size.y / 2.0 + frame + 0.012 + i * 0.032, 0, material), Vector3(38, 0, 0)))
			else:
				made.append(HotelParts.box(size.x - 2.0 * frame, size.y - 2.0 * frame, size.z * 0.4, 0, -size.y / 2.0 + frame, 0, material))
			made.append(_knob(Vector3((-1.0 if right else 1.0) * (size.x / 2.0 - frame / 2.0), 0, size.z / 2.0)))
		"drawer":
			made.append(HotelParts.box(size.x, size.y, 0.018, 0, -size.y / 2.0, 0, material, 0.004))
			made.append(HotelParts.box(size.x - 0.03, 0.008, size.z, 0, -size.y / 2.0 + 0.008, -size.z / 2.0, "moby_timber_loose"))
			for side: float in [-1.0, 1.0]:
				made.append(HotelParts.box(0.01, size.y * 0.75, size.z, side * (size.x / 2.0 - 0.02), -size.y / 2.0 + 0.01, -size.z / 2.0, "moby_timber_loose"))
				made.append(_knob(Vector3(side * size.x * 0.27, 0, 0.009)))
	return made


func _knob(where: Vector3) -> Array:
	var knob := HotelParts.lathe([Vector2(0.012, 0), Vector2(0.006, 0.006), Vector2(0.013, 0.016), Vector2(0.01, 0.024), Vector2(0, 0.026)], 0, 0, 0, trim)
	return [knob[0], Transform3D(Basis(Vector3.RIGHT, PI / 2.0), where)]


func capture() -> Variant:
	return is_open


func restore(state: Variant) -> void:
	swing(bool(state), true)


func swing(now: bool, instant := false) -> void:
	is_open = now
	_handle.prompt = ("Close the " if now else "Open the ") + title
	var axis := ^"rotation:x"
	var goal := deg_to_rad(-angle) if now else 0.0
	match style:
		"door":
			axis = ^"rotation:y"
			goal = deg_to_rad(angle * (1.0 if right else -1.0)) if now else 0.0
		"drawer":
			axis = ^"position:z"
			goal = at.z + (size.z * 0.72 if now else 0.0)
	if instant:
		_moving.set_indexed(axis, goal)
		return
	sound(opening if now else closing, at, -8.0, 1.0 if now else 1.12)
	create_tween().tween_property(_moving, axis, goal, 0.4).set_trans(Tween.TRANS_SINE)
	if now and not lines.is_empty():
		Captions.say(self, lines[_said % lines.size()])
		_said += 1
