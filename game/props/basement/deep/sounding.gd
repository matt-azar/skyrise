class_name DeepSounding
extends Prop
## A reel with a lead on a marked line. Hold Space to let it down until it touches,
## then let go to wind it in. The keeper's slate shows the last readings. No two
## are ever the same.

const RATE := 7.0 # Feet each second.
const KEPT := 5

var readings: Array = []
var depth := 0.0 # Feet of line out.
var bottom := 0.0
var station_here: PropStation

var _down := false
var _touched := false
var _drum: Node3D
var _line: MeshInstance3D
var _lead: Node3D
var _slate: Label3D
var _tick := 0.0


func _ready() -> void:
	remember()
	var iron := "#1c1f20 r0.55 m0.6"
	for side: float in [-1.0, 1.0]:
		tube([Vector3(side * 0.28, 0, 0.2), Vector3(side * 0.24, 1.0, 0), Vector3(side * 0.28, 0, -0.35)] as Array[Vector3], 0.025, iron)
	Blocks.add_shape(self, "Stand", Vector3(0.6, 1.1, 0.5), Vector3(0, 0.55, 0))
	_drum = pivot(Vector3(0, 1.0, 0))
	var core := cylinder(0.11, 0.4, Vector3.ZERO, "#8c7a55 r0.95", _drum)
	core.rotation.z = PI / 2.0
	for side: float in [-1.0, 1.0]:
		cylinder(0.19, 0.025, Vector3(side * 0.21, 0, 0), "deep_wood_own", _drum).rotation.z = PI / 2.0
	tube([Vector3(0.22, 0, 0), Vector3(0.36, 0, 0), Vector3(0.36, 0.16, 0), Vector3(0.46, 0.16, 0)] as Array[Vector3], 0.013, iron, _drum)
	tube([Vector3(0, 1.0, 0), Vector3(0, 1.45, -0.9), Vector3(0, 1.4, -1.35)] as Array[Vector3], 0.025, "deep_wood_own")
	_line = part(Blocks.cylinder_mesh(Vector3(0.008, 1, 0.008), "#c9b98c r0.9"), Vector3(0, 1.0, -1.35))
	_lead = pivot(Vector3(0, 1.0, -1.35))
	lathe([Vector2(0, -0.16), Vector2(0.035, -0.15), Vector2(0.03, -0.02), Vector2(0.01, 0.02), Vector2(0, 0.02)] as Array[Vector2], Vector3.ZERO, "#6d7072 r0.5 m0.6", _lead)
	box(Vector3(0.62, 0.5, 0.02), Vector3(-0.78, 1.25, 0.05), "#1d2422 r0.7").rotation.y = 0.35
	box(Vector3(0.05, 1.05, 0.05), Vector3(-0.78, 0.5, 0.03), "deep_wood_own")
	_slate = words("", 0.05, Vector3(-0.775, 1.25, 0.064), Color("d9d8cc"), "hand")
	_slate.rotation.y = 0.35
	station_here = station("Sound the depth", "Hold [Space]  Let the line down      [Esc]  Step away", Vector3(0.8, 1.1, 0.6), Vector3(0, 0.85, 0.05), Vector3(0.1, 1.72, 0.85), Vector3(-0.2, 0.55, -1.3))
	station_here.began.connect(func() -> void: _start())
	station_here.finished.connect(func() -> void: _down = false)
	_show()


func _start() -> void:
	_touched = false
	bottom = _new_bottom()


## A depth that isn't among those on record.
func _new_bottom() -> float:
	var found := 0.0
	while found == 0.0 or readings.any(func(old: Variant) -> bool: return absf(float(old) - found) < 0.5):
		found = 23.0 + randi() % 90 if readings.size() % 5 != 4 else 140.0 + randi() % 60
	return found


func _physics_process(delta: float) -> void:
	var using := station_here.in_use()
	if not using and depth <= 0.0:
		return
	var before := depth
	if using and station_here.is_held() and not _touched:
		depth += RATE * delta * (1.0 + depth * 0.03)
		if depth >= bottom:
			depth = bottom
			_touch()
	elif depth > 0.0 and (not station_here.is_held() or not using):
		depth = maxf(depth - RATE * 3.0 * delta, 0.0)
		if depth == 0.0 and _touched:
			_start()
	if depth != before:
		_drum.rotation.x += (depth - before) * 0.9
		_tick -= delta
		if _tick <= 0.0:
			_tick = 0.16
			sound("deep_ratchet", Vector3(0, 1, 0), -20.0, 1.2 if depth > before else 1.5)
		if before < 2.5 and depth >= 2.5:
			sound("deep_plop", Vector3(0, -0.3, -1.35), -10.0)
			var spot := to_global(Vector3(0, 0, -1.35))
			DeepWaters.of(self).ripple(Vector2(spot.x, spot.z), 1.0)
		_hang()


func _touch() -> void:
	_touched = true
	readings.append(bottom)
	var fathoms := int(bottom) / 6
	var feet := int(bottom) % 6
	var said := "%d fathoms%s." % [fathoms, ", %d feet" % feet if feet > 0 else ""]
	if readings.size() > 1:
		said += " It was %d last time." % (int(readings[-2]) / 6)
	if bottom >= 140.0:
		said = "The line runs out. No bottom."
	Captions.say(self, said, 4.0)
	sound("deep_tap", Vector3(0, 0, -1.35), -18.0, 0.6)
	DeepWaters.of(self).note("sounding", readings.size())
	while readings.size() > 12:
		readings.pop_front()
	_show()


func _hang() -> void:
	var out := 0.32 + minf(depth * 0.3, 7.0)
	_lead.position.y = 1.4 - out
	_line.position.y = 1.4 - out / 2.0
	_line.scale.y = out


func _show() -> void:
	var lines := PackedStringArray(["SOUNDINGS"])
	for one: Variant in readings.slice(-KEPT):
		lines.append("no bottom" if float(one) >= 140.0 else "%d fath. %d ft" % [int(one) / 6, int(one) % 6])
	if readings.is_empty():
		lines.append_array(["9 fath.", "9 fath.", "31 fath. ?"])
	_slate.text = "\n".join(lines)
	_hang()


func capture() -> Dictionary:
	return {"readings": readings.duplicate()}


func restore(state: Dictionary) -> void:
	readings = (state.readings as Array).duplicate()
	_show()
