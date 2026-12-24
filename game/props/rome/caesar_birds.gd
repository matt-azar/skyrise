class_name RomeCaesarBirds
extends Prop
## Reading the flight of birds. The augur's crooked staff marks out a piece of the sky; three
## flights cross it, and the reader says how many there were.

const SIDES: Array[String] = ["from the left", "from the right"]
const NUMBERS: Array[String] = ["None", "One", "Two", "Three", "Four", "Five", "Six", "Seven", "Eight", "Nine"]

var readings := 0
var birds := 0 # In the flight now overhead.
var side := 0
var flight := -1
var right := 0

var _station: PropStation
var _flock: MultiMeshInstance3D
var _look: ShaderMaterial
var _frame: Node3D
var _across := 2.0 # How far the flight has come, 0 to 1.
var _clock := 0.0
var _asking := false
var _spots: Array[Vector3] = []
var _turn: float
var _pause := 0.0


func _ready() -> void:
	_station = station("Read the flight of birds", "", Vector3(0.34, 1.5, 0.34), Vector3(0, 0.85, 0), Vector3(-1.1, 1.45, 0.4), Vector3(-1.25, 3.7, -0.35))
	_station.field_of_view = 78.0
	_station.pressed.connect(_press)
	_station.began.connect(_start)
	_station.finished.connect(_stop)
	_look = RomeCaesarHouse.painted("bird")
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = _bird()
	many.instance_count = 9
	_flock = MultiMeshInstance3D.new()
	_flock.multimesh = many
	_flock.material_override = _look
	_flock.position = Vector3(-1.25, 3.45, -0.35)
	_flock.custom_aabb = AABB(Vector3(-4, -0.4, -4), Vector3(8, 0.8, 8))
	_flock.visible = false
	add_child(_flock)
	_frame = pivot(Vector3(-1.25, 3.5, -0.35)) # The quarter of the sky that counts.
	for line: Array in [[Vector3(2.4, 0.004, 0.012), Vector3(0, 0, 0)], [Vector3(0.012, 0.004, 2.0), Vector3(0, 0, 0)], [Vector3(2.4, 0.004, 0.018), Vector3(0, 0, -1.0)], [Vector3(2.4, 0.004, 0.018), Vector3(0, 0, 1.0)], [Vector3(0.018, 0.004, 2.0), Vector3(-1.2, 0, 0)], [Vector3(0.018, 0.004, 2.0), Vector3(1.2, 0, 0)]]:
		box(line[0], line[1], "#8fa3cf g0.35 a0.35", _frame)
	_frame.visible = false
	remember()
	set_process(false)


func _bird() -> Mesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for half: float in [-1.0, 1.0]: # It flies toward -Z.
		for corner: Vector3 in [Vector3(0, 0, -0.012), Vector3(half * 0.035, 0, -0.02), Vector3(0, 0, 0.014), Vector3(half * 0.035, 0, -0.02), Vector3(half * 0.085, 0, 0.016), Vector3(0, 0, 0.014)]:
			tool.add_vertex(corner)
		for corner: Vector3 in [Vector3(0, 0, -0.045), Vector3(half * 0.009, 0, 0), Vector3(half * 0.013, 0, 0.055)]:
			tool.add_vertex(corner)
		for corner: Vector3 in [Vector3(0, 0, -0.045), Vector3(half * 0.013, 0, 0.055), Vector3(0, 0, 0.045)]:
			tool.add_vertex(corner)
	return tool.commit()


func _start() -> void:
	flight = -1
	right = 0
	_frame.visible = true
	_station.say_hint("Three flights will cross the frame. Count each one.      [Esc]  Leave")
	_pause = 1.2
	_across = 2.0
	_asking = false
	set_process(true)


func _stop() -> void:
	_frame.visible = false
	_flock.visible = false
	set_process(false)


func _next() -> void:
	flight += 1
	birds = randi_range(3, 5) + flight * 2 - (1 if flight == 2 else 0)
	birds = mini(birds, 9)
	side = randi() % 2
	_turn = randf_range(-0.5, 0.5)
	_spots.clear()
	for i: int in birds:
		@warning_ignore("integer_division")
		var row := (i + 1) / 2
		_spots.append(Vector3((row if i % 2 else -row) * 0.15 + randf_range(-0.03, 0.03), 0, row * 0.17 + randf_range(-0.05, 0.05)))
	_across = 0.0
	_flock.visible = true
	_flock.multimesh.visible_instance_count = birds
	sound("rome_caesar_wings", Vector3(-1.25, 3.2, -0.35), -12.0, randf_range(0.9, 1.1))


func _process(delta: float) -> void:
	_clock += delta
	_look.set_shader_parameter(&"clock", _clock)
	if _asking:
		return
	if _across >= 1.0:
		_flock.visible = false
		_pause -= delta
		if _pause <= 0.0:
			_next()
		return
	_across += delta / (3.8 - flight * 0.6)
	var way := Basis(Vector3.UP, _turn + (PI / 2.0 if side == 1 else -PI / 2.0))
	var middle := way * Vector3(0, 0, lerpf(2.7, -3.3, _across))
	for i: int in birds:
		_flock.multimesh.set_instance_transform(i, Transform3D(way, middle + way * _spots[i] + Vector3(0, 0, 0.02 * sin(_clock * 2.0 + i))))
	if _across >= 1.0:
		_asking = true
		_station.say_hint("[1] to [9]  How many birds?      [Esc]  Leave")
		Captions.say(self, "How many?", 3.0)


func _press(event: InputEvent) -> void:
	var said := Captions.picked(event) + 1
	if not _asking or said < 1:
		return
	_asking = false
	var where: String = SIDES[side]
	if said == birds:
		right += 1
		Captions.say(self, "%s, %s. %s" % [NUMBERS[birds], where, "Left is good. The Greeks say right. The birds have not been told." if side == 0 else "Right is bad, unless it was a raven."], 4.6)
	elif absi(said - birds) == 1:
		Captions.say(self, "It was %s. The college of augurs will accept %s." % [NUMBERS[birds].to_lower(), NUMBERS[said].to_lower()], 4.0)
	else:
		Captions.say(self, "It was %s. An omen is only as good as the man counting." % NUMBERS[birds].to_lower(), 4.0)
	_station.say_hint("Three flights will cross the frame. Count each one.      [Esc]  Leave")
	_pause = 3.4
	if flight >= 2:
		_finish()


func _finish() -> void:
	readings += 1
	set_process(false)
	_flock.visible = false
	RomeCaesarHouse.omen(self, "birds", "%s, %s. %s" % [NUMBERS[birds], SIDES[side], "Hm." if side == 1 else "Better."])
	_station.say_hint("The last flight is written on the board.      [Esc]  Leave")
	fact("rome_birds_read")


func capture() -> Dictionary:
	return {"readings": readings}


func restore(state: Dictionary) -> void:
	readings = int(state.get("readings", 0))
