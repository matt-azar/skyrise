extends WhiteRoomBathFitting
## It flushes. The other one, across the room, was only made to match.

@export var solid := false

var flushes := 0

var _water: MeshInstance3D
var _lever: Node3D
var _busy := false


func _ready() -> void:
	middle = Vector3(0, 0.5, 0.1)
	var lid := pivot(Vector3(0, 0.44, -0.17))
	var shape: Array[Vector2] = [Vector2(0.0, 0.0), Vector2(0.188, 0.0), Vector2(0.195, 0.012), Vector2(0.18, 0.024), Vector2(0.0, 0.03)]
	part(Shapes.lathe(PackedVector2Array(shape), Blocks.material(CHINA), 32, Vector2(1, 1.22)), Vector3(0, 0, 0.23), lid)
	_lever = pivot(Vector3(0.14, 0.86, -0.075))
	tube([Vector3.ZERO, Vector3(0, 0, 0.03), Vector3(0.09, -0.012, 0.035)], 0.009, GOLD, _lever)
	ball(0.014, Vector3(0.095, -0.012, 0.035), GOLD, _lever)
	merge_parts(_lever)
	handle("Flush", Vector3(0.46, 0.34, 0.24), Vector3(0, 0.8, -0.13), _flush)
	var seat := get_node_or_null(^"Seat1") as Seat
	if solid:
		handle("Lift the lid", Vector3(0.4, 0.09, 0.44), Vector3(0, 0.46, 0.06), func(_player: Player) -> void:
			sound(S + "knock", Vector3(0, 0.45, 0.1), -8.0)
			Captions.say(self, "The lid is carved on. This one is for the other side of the room."))
	else:
		_water = part(Shapes.lathe(PackedVector2Array([Vector2(0.115, 0), Vector2(0, 0)]), Blocks.material("#a8cbd8 r0.03"), 24, Vector2(1, 1.2)), Vector3(0, 0.3, 0.06))
		opens(lid, ^"rotation:x", -1.75, "the lid", Vector3(0.42, 0.07, 0.12), Vector3(0, 0.02, 0.44)).sounds = [S + "lid", S + "lid"]
		remember()
	if seat != null:
		seat.prompt = "Sit down"
	live()


func _flush(_player: Player) -> void:
	if _busy:
		return
	_busy = true
	if solid:
		sound(S + "knock", _lever.position, -8.0, 1.2)
		Captions.say(self, "The handle does not move. Nor does anything else.")
		await get_tree().create_timer(0.6, false).timeout
		_busy = false
		return
	flushes += 1
	sound("flush", Vector3(0, 0.4, 0), -6.0)
	if flushes == 1:
		Captions.say(self, "The water leaves. This is correct.")
	var press := create_tween()
	press.tween_property(_lever, "rotation:z", -0.5, 0.15)
	press.tween_property(_lever, "rotation:z", 0.0, 0.5)
	var tween := create_tween()
	tween.tween_property(_water, "position:y", 0.2, 1.2)
	tween.tween_interval(1.4)
	tween.tween_property(_water, "position:y", 0.3, 1.8)
	tween.tween_callback(func() -> void: _busy = false)
