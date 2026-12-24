extends Prop
## The bumper cars' scoreboard: numbers on tin flaps for the hits, the best and the clock.

const INK := Color("e2d2aa")

var _ride: PierBumpersRide
var _shown: Dictionary[String, String] = {}
var _faces: Dictionary[String, Array] = {}


func _ready() -> void:
	_row("hits", 3, Vector3(-0.98, 0.42, 0.075), 0.3)
	_row("best", 3, Vector3(0.0, 0.42, 0.075), 0.3)
	_row("time", 3, Vector3(0.98, 0.42, 0.075), 0.3)
	for spec: Array in [["HITS", -0.98], ["BEST", 0.0], ["TIME", 0.98]]:
		words(spec[0], 0.13, Vector3(spec[1], 0.69, 0.056), Color("d8c9a2"), "sign")
	words(":", 0.24, Vector3(0.851, 0.43, 0.077), INK, "sign") # Between the minutes and the seconds
	words("KEEP BOTH HANDS ON THE WHEEL", 0.07, Vector3(0, 0.1, 0.056), Color("c9a05a"), "sign_light")
	FloorManager.when_complete(_find)


func _find() -> void:
	_ride = get_tree().get_first_node_in_group(PierBumpersRide.GROUP) as PierBumpersRide
	if _ride != null:
		_ride.changed.connect(_update)
	_update()


func _row(id: String, count: int, middle: Vector3, tall: float) -> void:
	var faces: Array[Label3D] = []
	for i: int in count:
		var x := middle.x + (i - (count - 1) / 2.0) * tall * 0.86
		faces.append(words("0", tall, Vector3(x, middle.y, middle.z), INK, "sign"))
	_faces[id] = faces


func _update() -> void:
	var left := ceili(_ride.time_left) if _ride != null else 0
	_show("hits", "%03d" % (_ride.hits if _ride != null else 0))
	_show("best", "%03d" % (_ride.best if _ride != null else 0))
	_show("time", "%d%02d" % [left / 60, left % 60])


func _show(id: String, text: String) -> void:
	if _shown.get(id, "") == text:
		return
	var is_first := not _shown.has(id)
	_shown[id] = text
	for i: int in text.length():
		var face: Label3D = _faces[id][i]
		if face.text == text[i]:
			continue
		face.text = text[i]
		if not is_first:
			face.scale.y = 0.05
			create_tween().tween_property(face, "scale:y", 1.0, 0.12)
	if not is_first and id != "time":
		sound("pier_bumpers_flip", Vector3(0, 0.4, 0.1), -10.0, randf_range(0.9, 1.1))


## What the flaps say, for tests.
func reading(id: String) -> String:
	return _shown[id]
