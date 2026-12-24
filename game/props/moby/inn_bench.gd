extends Prop
## The bench Peter Coffin tried to plane into a bed, with "an indestructible knot"
## in it. Plane it, gather the shavings, and lie down on what is left.

const TOP := 0.42
const KNOT := 0.17 # Where it is along the bench.
const ENOUGH := 7

var strokes := 0
var has_hit_knot := false
var shavings := 0 ## Handfuls lying on the floor.

var _plane: Node3D
var _smooth: MeshInstance3D
var _heap: MeshInstance3D
var _curl: MeshInstance3D
var _gather: Interactable
var _station: PropStation
var _seat: Seat
var _at := -0.45
var _pushing := 0.0
var _lying := 0.0
var _line := 0


func _ready() -> void:
	remember()
	_smooth = box(Vector3(1.0, 0.002, 0.24), Vector3(-0.2, TOP + 0.0005, 0), "#a98a5c r0.6")
	lathe([Vector2(0, 0), Vector2(0.05, 0.0), Vector2(0.034, 0.007), Vector2(0, 0.009)], Vector3(KNOT, TOP, 0.02), "#2a170d r0.45")
	lathe([Vector2(0.05, 0), Vector2(0.066, 0.0015), Vector2(0.05, 0.003)], Vector3(KNOT, TOP, 0.02), "#4a2c18 r0.6")
	_plane = pivot(Vector3(_at, TOP, 0))
	part(HotelParts.shared("moby_inn_plane", func() -> Array:
		return [HotelParts.box(0.30, 0.055, 0.075, 0, 0, 0, "#7a5530 r0.5", 0.008), HotelParts.turned(HotelParts.box(0.012, 0.13, 0.05, 0.0, 0.03, 0, MobyInnParts.IRON), Vector3(0, 0, 38)), HotelParts.turned(HotelParts.box(0.03, 0.10, 0.045, 0.025, 0.035, 0, "#5a3a20 r0.6", 0.006), Vector3(0, 0, 30)),
			HotelParts.tube([Vector3(-0.09, 0.05, 0), Vector3(-0.115, 0.10, 0), Vector3(-0.10, 0.13, 0), Vector3(-0.075, 0.12, 0)] as Array[Vector3], 0.011, "#5a3a20 r0.5"), HotelParts.lathe([Vector2(0, 0), Vector2(0.012, 0), Vector2(0.009, 0.015), Vector2(0.017, 0.03), Vector2(0, 0.04)] as Array[Vector2], 0.11, 0.053, 0, "#5a3a20 r0.5")]), Vector3.ZERO, _plane)
	_curl = part(HotelParts.shared("moby_inn_curl", func() -> Array:
		var spiral: Array[Vector3] = []
		for i: int in 26:
			var a := i * 0.55
			spiral.append(Vector3(cos(a), sin(a), 0) * (0.012 + i * 0.0009) + Vector3(0, 0.02, 0))
		return [HotelParts.tube(spiral, 0.0022, "#d9bb86 r0.7")]), Vector3(0.02, 0.07, 0), _plane)
	_curl.scale.z = 9.0
	_curl.hide()
	_heap = MobyInnParts.add(self, "shavings", Vector3(-0.1, 0, 0.36))
	_station = station("Plane the bench", "[D]  Push the plane      [A]  Draw it back", Vector3(0.9, 0.22, 0.34), Vector3(0.05, TOP + 0.10, 0), Vector3(-0.1, 1.28, 0.80), Vector3(-0.02, TOP, 0))
	_station.began.connect(func() -> void:
		set_process(true)
		if strokes == 0:
			Captions.say(self, "“Wait, I say, and I’ll make ye snug enough.”"))
	_gather = handle("Gather the shavings", Vector3(0.7, 0.16, 0.45), Vector3(-0.1, 0.08, 0.40), _on_gather)
	_seat = Seat.new()
	_seat.name = "Bed"
	_seat.prompt = "Lie down on it"
	_seat.rotation.y = PI / 2.0
	_seat.position = Vector3(-0.60, TOP - 0.44, 0)
	_seat.size = Vector3(0.34, 0.75, 0.42)
	add_child(_seat)
	_seat.used.connect(func(player: Player) -> void:
		_lying = 1.6
		_line = 0
		set_process(true)
		sound("creak", Vector3(0, TOP, 0), -12.0)
		(func() -> void: player.pitch = 0.05).call_deferred())
	set_process(false)
	_show()


func capture() -> Variant:
	return {"strokes": strokes, "knot": has_hit_knot, "shavings": shavings}


func restore(state: Variant) -> void:
	var saved := state as Dictionary
	strokes = int(saved.get("strokes", 0))
	has_hit_knot = bool(saved.get("knot", false))
	shavings = int(saved.get("shavings", 0))
	_show()


func _process(delta: float) -> void:
	if _station.in_use():
		_push(delta)
	elif _seat.sitter != null:
		_lying -= delta
		if _lying <= 0.0 and _line < 4:
			Captions.say(self, ["“A foot too short.” Your heels are on a stool that isn't there.", "“A foot too narrow.” The other bench is four inches higher, so there is no yoking them.", "“Such a draught of cold air over me from under the sill of the window.” Here is another, from the door. They have met.", "“All the planing in the world” could not “make eider down of a pine plank.”"][_line] as String, 4.4)
			_line += 1
			_lying = 5.0
	else:
		set_process(false)


func _push(delta: float) -> void:
	var before := _at
	var stop := KNOT - 0.21 if strokes >= ENOUGH else 0.42
	_at = clampf(_at + _station.stick().x * delta * (1.3 if _station.stick().x > 0.0 else 1.8), -0.52, stop)
	_plane.position = Vector3(_at, TOP + 0.002, 0.02 * sin(strokes * 2.0))
	var forward := _at > before + 0.0001
	_curl.visible = forward
	if forward:
		if _pushing <= 0.0:
			sound("moby_inn_plane", Vector3(_at, TOP, 0), -6.0, randf_range(0.92, 1.08))
		_pushing += _at - before
		if _at >= stop - 0.001 and _pushing > 0.25:
			_pushing = 0.0
			if strokes >= ENOUGH:
				if not has_hit_knot:
					Captions.say(self, "“The plane-iron came bump against an indestructible knot.” The landlord nearly sprained his wrist on it.")
					fact("moby_inn_bench")
				has_hit_knot = true
				sound("moby_inn_knot", Vector3(KNOT, TOP, 0), -4.0)
				var jolt := create_tween()
				jolt.tween_property(_plane, "rotation:z", 0.10, 0.05)
				jolt.tween_property(_plane, "rotation:z", 0.0, 0.18)
				_at -= 0.03
			else:
				strokes += 1
				shavings = mini(shavings + 1, 6)
				if strokes == 3:
					Captions.say(self, "“The shavings flew right and left.”")
				_show()
	elif _at < before:
		_pushing = 0.0


func _show() -> void:
	_smooth.visible = strokes > 0
	_smooth.scale.z = clampf(float(strokes) / ENOUGH, 0.2, 1.0)
	_heap.visible = shavings > 0
	_heap.scale = Vector3(1, 1.4, 1) * lerpf(0.45, 1.15, shavings / 6.0)
	MobyInnParts.allow(_gather, shavings > 0)


func _on_gather(player: Player) -> void:
	shavings = maxi(shavings - 3, 0)
	MobyInnParts.give_shavings(player)
	sound("hotel_sheets", Vector3(0, 0.1, 0.4), -14.0, 1.4)
	_show()
