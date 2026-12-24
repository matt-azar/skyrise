class_name LullCameraLine
extends LullCameraPlaces
## The line over the darkroom's counter, with wooden pegs. Prints drip and dry on it.

const PEGS := 5
const STEP := 0.36
const DRY_SECONDS := 24.0

var _drip := 2.0


func _ready() -> void:
	var cord: Array[Vector3] = []
	for i: int in 17:
		var t := i / 16.0 * 2.0 - 1.0
		cord.append(Vector3(t * 0.98, _sag(t * 0.98), 0))
	tube(cord, 0.0022, "#cfc6b0 r0.9")
	for x: float in [-1.0, 1.0]:
		tube([Vector3(x * 0.98, 0, 0), Vector3(x * 1.0, 0.0, -0.05), Vector3(x * 1.0, -0.015, -0.14)], 0.004, "#8f8f8c r0.35 m0.9")
		lathe([Vector2(0, 0), Vector2(0.018, 0), Vector2(0.014, 0.008), Vector2(0, 0.01)], Vector3(x * 1.0, -0.015, -0.14), "#8f8f8c r0.35 m0.9").rotation.x = PI / 2.0
	for i: int in PEGS:
		var x := (i - (PEGS - 1) / 2.0) * STEP
		var peg := pivot(Vector3(x, _sag(x), 0))
		for side: float in [-1.0, 1.0]:
			var leg := box(Vector3(0.011, 0.066, 0.006), Vector3(0, -0.012, side * 0.0045), "#b08a5a r0.8", peg)
			leg.rotation.x = side * 0.05
		cylinder(0.004, 0.013, Vector3(0, 0.002, 0), LullCameraKit.STEEL, peg).rotation.z = PI / 2.0
		add_place(Vector3(x, _sag(x) - 0.142, 0.0), Vector3(0.32, 0.34, 0.1))


func _sag(x: float) -> float:
	return -0.035 * (1.0 - x * x)


func _kind() -> String:
	return "line"


func _empty_words() -> String:
	return "Wet prints go here to dry."


func _offer(carries: bool) -> String:
	return "Peg it on the line" if carries else "Look at the line"


func _dress(home: Node3D, print_: Dictionary, i: int) -> void:
	var paper := LullCameraPhoto.sheet(album, print_)
	paper.rotation.z = [0.02, -0.015, 0.01, -0.025, 0.015][i]
	paper.position.y = -0.004
	home.add_child(paper)


func _process(delta: float) -> void:
	super(delta)
	if album == null:
		return
	var dried := false
	for i: int in PEGS:
		var print_ := album.at(place(i))
		if print_.is_empty() or not bool(print_.wet):
			continue
		var left := float(print_.get("drying", DRY_SECONDS)) - delta
		print_["drying"] = left
		_drip -= delta
		if _drip <= 0.0:
			_drip = lerpf(4.5, 1.2, left / DRY_SECONDS)
			sound("suburb_drip", _spots[i].position + Vector3.DOWN * 0.6, -22.0, randf_range(0.9, 1.15))
		if left <= 0.0:
			print_.erase("drying")
			print_["wet"] = false
			dried = true
	if dried:
		album.changed.emit()
