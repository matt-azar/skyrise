extends Prop
## Writing that only shows under the black light from the counter. It stands at
## the middle of the floor, like the course.

## Words, place, yaw, height of a letter. A pitch of -90 is on the floor.
const WRITING: Array[Array] = [
	["aim past the third star,\nnot at it", Vector3(-15.6, 1.35, 14.66), 180.0, 0.12, 0.0],
	["GO WHEN THE BLADE\nLEAVES", Vector3(-15.25, 0.1, 10.5), 0.0, 0.1, -90.0],
	["everybody misses\nthe first time around", Vector3(-19.62, 1.3, 4.2), 90.0, 0.12, 0.0],
	["HIT IT HARD.\nBRIDGES ARE RAMPS.", Vector3(-17.6, 0.1, -1.0), 90.0, 0.09, -90.0],
	["you have been here\nbefore", Vector3(-10.33, 1.6, 2.2), -90.0, 0.11, 0.0],
	["LOOK UP AFTER NINE", Vector3(-13.0, 1.7, -14.78), 0.0, 0.17, 0.0],
	["eight of eight\nstill lit", Vector3(-16.0, 3.7, -8.1), 0.0, 0.13, 90.0],
	["6 ft. of dark.\nno refunds.", Vector3(-19.62, 1.2, 11.2), 90.0, 0.12, 0.0],
]

var _found := 0
var _labels: Array[Label3D] = []


func _ready() -> void:
	for line: Array in WRITING:
		var label := words(line[0], line[3], line[1], Color(0.75, 0.55, 1.0, 0.0), "hand")
		label.rotation_degrees = Vector3(line[4], line[2], 0)
		label.hide()
		_labels.append(label)


func _process(delta: float) -> void:
	var held := Hands.carried(self)
	var lit: bool = held != null and held.id == &"golf_torch" and held.data.on
	var camera := get_viewport().get_camera_3d()
	for i: int in _labels.size():
		var label := _labels[i]
		var goal := 0.0
		if lit and camera != null:
			var away := label.global_position - camera.global_position
			var off := rad_to_deg(away.angle_to(-camera.global_basis.z))
			goal = smoothstep(30.0, 14.0, off) * smoothstep(5.5, 3.0, away.length())
		if goal == 0.0 and not label.visible:
			continue
		var shown := lerpf(label.modulate.a, goal, 1.0 - exp(-7.0 * delta))
		label.modulate = Color(1.1, 0.8, 1.6, shown)
		label.visible = shown > 0.01
		if shown > 0.6 and not Facts.has("golf_hidden_%d" % i):
			Facts.put("golf_hidden_%d" % i)
			_found += 1


## For tests: how clearly a line shows.
func showing(which: int) -> float:
	return _labels[which].modulate.a if _labels[which].visible else 0.0
