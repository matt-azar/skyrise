extends Prop
## A rod on the quay. Cast, watch the cork, and pull when it goes under. What the Tiber
## gives up is set out on the ledge beside it.

enum { RESTING, WAITING, BITING, REELING }

## What is down there, in the order it comes: name, what is said of it.
const CATCH: Array[Array] = [
	["fish", "A fish. It looks as surprised as anyone in the first act."],
	["sandal", "A sandal, for the left foot. A cobbler would weep."],
	["dice", "A die. It is cast. It says six."],
	["cap", "A night-cap, sweaty."],
	["letter", "A letter, sealed. The ink has run. It may have said beware."],
	["crown", "A paper crown. Somebody has put it by."],
]
const TIP := Vector3(0.35, 1.55, -1.35)
const SHELF := Vector3(-1.85, 0.44, 0.02)
const FLOAT_AT := Vector3(0.75, 0.0, -2.35)

var line: PropStation
var state := RESTING
var caught := 0

var _rod: Node3D
var _cork: Node3D
var _string: MeshInstance3D
var _shown: Array[Node3D] = []
var _time := 0.0
var _next := 0.0
var _hung: Node3D


func _ready() -> void:
	line = station("Fish the Tiber", "[Space]  Cast      [Esc]  Stop fishing", Vector3(0.8, 0.6, 0.4), Vector3(0, 0.75, 0.05), Vector3(0.05, 1.62, 0.55), Vector3(0.6, 0.15, -2.2))
	line.pressed.connect(_on_pressed)
	line.began.connect(func() -> void: set_process(true))
	line.finished.connect(_rest)
	_rod = pivot(Vector3(0.05, 0.62, 0.1))
	var cane: Array[Vector3] = [Vector3(0, 0, 0.5), Vector3(0.08, 0.28, -0.3), Vector3(0.18, 0.62, -0.95), TIP - Vector3(0.05, 0.62, 0.1)]
	tube(cane, 0.011, "#8a6a3a r0.6", _rod)
	cylinder(0.02, 0.3, Vector3(0.03, 0.08, 0.36), "#3b271a r0.7", _rod).rotation.x = PI / 2.0 - 0.32
	_cork = pivot(FLOAT_AT)
	ball(0.03, Vector3.ZERO, "#a88454 r0.9", _cork)
	cylinder(0.005, 0.09, Vector3(0, 0.05, 0), "#8a2a20 r0.4", _cork)
	_string = part(ImmediateMesh.new(), Vector3.ZERO)
	_string.visibility_range_end = 0.0
	for i: int in CATCH.size():
		var thing := _thing(i)
		thing.position = SHELF + Vector3(0.24 * i, 0, 0)
		thing.rotation.y = 0.5 - 0.17 * i
		add_child(thing)
		_shown.append(thing)
	_show()
	_rest()
	remember()


func _on_pressed(event: InputEvent) -> void:
	if not event.is_action_pressed(&"fire") or event.is_echo():
		return
	match state:
		RESTING:
			state = WAITING
			_time = 0.0
			_next = randf_range(2.6, 6.0)
			sound("rome_tiber_plink", FLOAT_AT, -6.0)
			_ring(0.7)
			line.say_hint("Wait for the cork to go under")
		WAITING:
			sound("rome_tiber_reel", Vector3.ZERO, -10.0)
			Captions.say(self, "Nothing yet. Patience is a Stoic virtue.")
			_time = 0.0
			_next = randf_range(2.0, 4.0)
		BITING:
			state = REELING
			_time = 0.0
			sound("rome_tiber_stroke_1", FLOAT_AT, -7.0, 1.2)
			_ring(1.2)
			_hung = _thing(caught % CATCH.size())
			add_child(_hung)


func _process(delta: float) -> void:
	_time += delta
	var river := RomeTiberRiver.of(self)
	var water := river.surface() - global_position.y if river != null else -0.2
	var at := FLOAT_AT + Vector3(0, water, 0)
	match state:
		RESTING:
			at = TIP + Vector3(0.05, -0.75, 0.1) + Vector3(sin(_time * 1.3), 0, cos(_time)) * 0.03
		WAITING:
			at += Vector3(sin(_time * 0.7) * 0.05, sin(_time * 2.1) * 0.008, 0)
			at = (TIP + Vector3.UP * 0.3).lerp(at, minf(_time * 2.2, 1.0))
			if _time > _next:
				state = BITING
				_time = 0.0
				_next = 1.7
				sound("rome_tiber_plink", FLOAT_AT, 0.0, 0.7)
				_ring(1.0)
				line.say_hint("[Space]  Pull!")
		BITING:
			at.y -= 0.09 + 0.05 * sin(_time * 21.0)
			_rod.rotation.x = -0.05 - 0.03 * sin(_time * 19.0)
			if _time > _next:
				state = WAITING
				_time = 1.0
				_next = _time + randf_range(2.0, 4.0)
				Captions.say(self, "It has changed its mind.")
				line.say_hint("Wait for the cork to go under")
		REELING:
			var part_way := minf(_time / 1.5, 1.0)
			at = at.lerp(Vector3(0.12, 1.42, -0.35), smoothstep(0.0, 1.0, part_way))
			if fmod(_time, 0.3) < delta and part_way < 1.0:
				sound("rome_tiber_reel", Vector3.ZERO, -8.0)
			_hung.position = at + Vector3(0, -0.22, 0)
			_hung.rotation.y = sin(_time * 2.0) * 0.7
			if part_way >= 1.0 and _time - delta < 1.5:
				Captions.say(self, String(CATCH[caught % CATCH.size()][1]), 4.0)
			if _time > 4.2:
				_keep()
	if state != BITING:
		_rod.rotation.x = lerpf(_rod.rotation.x, 0.12 if state == REELING else 0.0, 1.0 - exp(-6.0 * delta))
	_cork.position = at
	_draw_string(_rod.transform * (TIP - Vector3(0.05, 0.62, 0.1)), at)


func _keep() -> void:
	_hung.queue_free()
	_hung = null
	caught += 1
	_show()
	state = RESTING
	_time = 0.0
	line.say_hint("[Space]  Cast      [Esc]  Stop fishing")
	if caught == CATCH.size():
		Captions.say(self, "That is all of it. From now on they come round again.")


func _rest() -> void:
	if _hung != null:
		_hung.queue_free()
		_hung = null
		caught += 1
		_show()
	state = RESTING
	line.hint = "[Space]  Cast      [Esc]  Stop fishing"
	_rod.rotation.x = 0.0
	_cork.position = TIP + Vector3(0.05, -0.75, 0.1)
	_draw_string(TIP, _cork.position)
	set_process(false)


func _ring(big: float) -> void:
	var river := RomeTiberRiver.of(self)
	if river != null:
		river.ring(to_global(FLOAT_AT), big)


func _draw_string(from: Vector3, to: Vector3) -> void:
	var drawn := _string.mesh as ImmediateMesh
	drawn.clear_surfaces()
	drawn.surface_begin(Mesh.PRIMITIVE_LINE_STRIP, Blocks.material("#b9b09a r1"))
	for i: int in 9:
		var part_way := i / 8.0
		drawn.surface_add_vertex(from.lerp(to, part_way) - Vector3.UP * sin(part_way * PI) * (0.10 if state == WAITING else 0.0))
	drawn.surface_end()


func _show() -> void:
	for i: int in _shown.size():
		_shown[i].visible = i < caught


## One of the six, hanging or lying: its origin is where it would stand.
func _thing(which: int) -> Node3D:
	var made := Node3D.new()
	match String(CATCH[which][0]):
		"fish":
			ball(0.05, Vector3(0, 0.03, 0), "#7c8a90 r0.25 m0.5", made).scale = Vector3(0.45, 0.6, 1.9)
			var tail: Array[Vector2] = [Vector2(0.0, 0.0), Vector2(0.045, 0.045), Vector2(0.03, 0.0), Vector2(0.045, -0.045)]
			var fin := part(Shapes.prism(PackedVector2Array(tail), 0.006, Blocks.material("#66757c r0.3 m0.4")), Vector3(0, 0.03, -0.09), made)
			fin.rotation.y = PI / 2.0
			ball(0.007, Vector3(0.017, 0.042, 0.066), "#0c0c0c r0.2", made)
		"sandal":
			rounded(Vector3(0.09, 0.016, 0.24), 0.007, Vector3(0, 0.01, 0), "#6b4a2f r0.9", made)
			var strap: Array[Vector3] = [Vector3(-0.045, 0.015, 0.03), Vector3(-0.02, 0.06, 0.03), Vector3(0.02, 0.06, 0.03), Vector3(0.045, 0.015, 0.03)]
			tube(strap, 0.006, "#4a2f1c r0.9", made)
			var heel: Array[Vector3] = [Vector3(-0.042, 0.015, -0.07), Vector3(-0.03, 0.06, -0.11), Vector3(0.03, 0.06, -0.11), Vector3(0.042, 0.015, -0.07)]
			tube(heel, 0.006, "#4a2f1c r0.9", made)
		"dice":
			rounded(Vector3.ONE * 0.05, 0.007, Vector3(0, 0.026, 0), "#d8cdb0 r0.5", made)
			for x: float in [-0.012, 0.012]:
				for z: float in [-0.014, 0.0, 0.014]:
					cylinder(0.0042, 0.002, Vector3(x, 0.0515, z), "#1b1613 r0.9", made)
		"cap":
			lathe([Vector2(0.085, 0.0), Vector2(0.09, 0.02), Vector2(0.075, 0.07), Vector2(0.03, 0.11), Vector2(0.0, 0.115)], Vector3.ZERO, "#cfc6b0 r1", made)
		"letter":
			rounded(Vector3(0.13, 0.008, 0.10), 0.003, Vector3(0, 0.005, 0), "#cdbd96 r0.95", made)
			cylinder(0.016, 0.006, Vector3(0, 0.012, 0), "#8a2a20 r0.4", made)
		"crown":
			var points: Array[Vector2] = []
			for i: int in 5:
				points.append(Vector2(-0.10 + i * 0.05, 0.09))
				points.append(Vector2(-0.075 + i * 0.05, 0.04))
			points.resize(9)
			points.append(Vector2(0.10, 0.0))
			points.append(Vector2(-0.10, 0.0))
			for turned: float in [0.0, TAU / 3.0, TAU / 3.0 * 2.0]:
				var side := pivot(Vector3.ZERO, made)
				side.rotation.y = turned
				part(Shapes.prism(PackedVector2Array(points), 0.003, Blocks.material("#c9a34a r0.8")), Vector3(0, 0, 0.055), side)
	return made


func capture() -> Dictionary:
	return {"caught": caught}


func restore(state_was: Dictionary) -> void:
	caught = int(state_was.get("caught", caught))
	_show()
