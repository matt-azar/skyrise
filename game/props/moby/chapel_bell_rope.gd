class_name MobyChapelBellRope
extends Prop
## The rope of the chapel's bell. It comes down through the ceiling into the
## gallery. The origin is on the floor under it.

const TOP := 5.0
const GRIP := 1.25
const PULL := 0.42

var _rope: Node3D
var _rest := 0.0
var _rung := 0


func _ready() -> void:
	_rope = pivot(Vector3.ZERO)
	var path: Array[Vector3] = [Vector3(0, TOP + PULL + 0.1, 0), Vector3(0.004, 3.2, 0.0), Vector3(-0.006, 1.6, 0.004), Vector3(0, 0.72, 0)]
	tube(path, 0.0115, "#8f7a55 r0.95", _rope)
	lathe([Vector2(0, 0), Vector2(0.017, 0.01), Vector2(0.024, 0.06), Vector2(0.026, 0.3), Vector2(0.024, 0.52), Vector2(0.016, 0.58), Vector2(0, 0.59)], Vector3(0, 1.0, 0), "#7c2620 r1", _rope) # The sally, of red wool
	lathe([Vector2(0, 0), Vector2(0.02, 0.012), Vector2(0.024, 0.035), Vector2(0.012, 0.06), Vector2(0, 0.06)], Vector3(0, 0.68, 0), "#8f7a55 r0.95", _rope)
	lathe([Vector2(0.016, 0), Vector2(0.06, 0), Vector2(0.06, 0.02), Vector2(0.016, 0.02)], Vector3(0, TOP - 0.021, 0), "#241812 r0.6")
	handle("Ring the bell", Vector3(0.22, 1.1, 0.22), Vector3(0, GRIP, 0), func(_player: Player) -> void: ring())


func ring() -> void:
	var now := Engine.get_physics_frames() / float(Engine.physics_ticks_per_second)
	if now < _rest:
		return
	_rest = now + 1.3
	_rung += 1
	sound("moby_chapel_rope", Vector3(0, 2.5, 0), -8.0, randf_range(0.95, 1.05))
	var pull := create_tween()
	pull.tween_property(_rope, ^"position:y", -PULL, 0.45).set_trans(Tween.TRANS_SINE)
	pull.tween_callback(_strike)
	pull.tween_property(_rope, ^"position:y", 0.06, 0.55).set_trans(Tween.TRANS_SINE)
	pull.tween_property(_rope, ^"position:y", 0.0, 0.25)


func _strike() -> void:
	var bell := AudioStreamPlayer3D.new() # Louder than Sounds.play allows: the whole wharf hears it.
	bell.stream = Sounds.stream("moby_chapel_bell")
	bell.bus = Sounds.ROOM_BUS
	bell.unit_size = 11.0
	bell.max_distance = 60.0
	bell.position = Vector3(0, TOP + 0.4, 0)
	bell.finished.connect(bell.queue_free)
	add_child(bell)
	bell.play()
	var pequod := Pequod.of(self)
	if pequod != null:
		pequod.tell(&"rang", {"bell": "chapel"})
