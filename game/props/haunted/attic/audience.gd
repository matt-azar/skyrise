extends HauntedAtticProp
## A full house. The people behind the benches show in the spirit lantern's
## light, and for a moment during the last scene of the show.

@export var places: Array = [[-1.3, 0.0], [-0.4, 0.1], [0.5, 0.0], [1.3, 0.12]]

const WHO: Array[String] = ["stranger", "adelaide", "josiah", "odile"]

var _ghosts: Array[HauntedGhost] = []
var _last_scene := 0.0


func _ready() -> void:
	for i: int in places.size():
		_ghosts.append(HauntedGhost.add_to(self, WHO[i % 4], Vector3(places[i][0], -0.1, places[i][1]), 0.0))
	if house() != null:
		house().news.connect(func(what: StringName, about: Dictionary) -> void:
			if what == &"show_scene":
				_last_scene = 9.0 if about.scene == 6 and house().is_restless() else 0.0)
	var timer := Timer.new()
	timer.wait_time = 0.3
	timer.autostart = true
	timer.timeout.connect(_look)
	add_child(timer)


func _look() -> void:
	if not is_near(12.0):
		return
	_last_scene = maxf(_last_scene - 0.3, 0.0)
	for i: int in _ghosts.size():
		var ghost := _ghosts[i]
		var shone := HauntedLantern.shining_on(self, ghost.global_position + Vector3.UP * 1.2)
		var wanted := shone > 0.2 or (_last_scene > 0.0 and _last_scene < 7.0)
		if wanted and not ghost.has_meta(&"here"):
			ghost.set_meta(&"here", true)
			ghost.appear(1.6, 0.7 if shone > 0.2 else 0.4)
		elif not wanted and ghost.has_meta(&"here"):
			ghost.remove_meta(&"here")
			ghost.fade(1.2)
