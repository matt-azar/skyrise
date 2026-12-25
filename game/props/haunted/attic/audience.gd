extends HauntedAtticProp
## People behind the benches show in the spirit lantern's
## light.

@export var places: Array = [[-1.3, 0.0], [-0.4, 0.1], [0.5, 0.0], [1.3, 0.12]]

const WHO: Array[String] = ["stranger", "adelaide", "josiah", "odile"]

var _ghosts: Array[HauntedGhost] = []


func _ready() -> void:
	for i: int in places.size():
		_ghosts.append(HauntedGhost.add_to(self, WHO[i % 4], Vector3(places[i][0], -0.1, places[i][1]), 0.0))
	var timer := Timer.new()
	timer.wait_time = 0.3
	timer.autostart = true
	timer.timeout.connect(_look)
	add_child(timer)


func _look() -> void:
	if not is_near(12.0):
		return
	for i: int in _ghosts.size():
		var ghost := _ghosts[i]
		var shone := HauntedLantern.shining_on(self, ghost.global_position + Vector3.UP * 1.2)
		var wanted := shone > 0.2
		if wanted and not ghost.has_meta(&"here"):
			ghost.set_meta(&"here", true)
			ghost.appear(1.6, 0.4)
		elif not wanted and ghost.has_meta(&"here"):
			ghost.remove_meta(&"here")
			ghost.fade(1.2)
