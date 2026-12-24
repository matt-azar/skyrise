class_name PlantTubes
extends Prop
## Speaking tubes with a whistle in each. Pull one out, blow, and put it to your ear.

## Name, what answers, and a sound.
const TUBES: Array[Array] = [
	["BOILERS", "Fire, and a shovel set down.", "plant_shovel", 1.0],
	["GENERATORS", "The wheels, quite close.", "plant_detent", 0.7],
	["WORKSHOP", "Somebody is filing something, slowly. It stops when you listen.", "plant_vise", 0.8],
	["HOISTS", "\"Six,\" somebody says. \"There were always six.\"", "plant_murmur", 0.95],
	["LOBBY", "Footsteps on marble. They stop beside the other end.", "step_hard_2", 0.9],
	["", "Breathing. It was there before you pulled the stopper.", "", 1.0],
]

var _stoppers: Array[Node3D] = []
var _ear: AudioStreamPlayer3D
var _breath: AudioStreamPlayer3D
var _open := -1


func _ready() -> void:
	var made := BowlingAssembly.new()
	made.box(Vector3(1.9, 0.7, 0.03), Vector3(0, 1.45, 0.015), "#5b3a22 r0.5")
	for i: int in TUBES.size():
		var x := (i - 2.5) * 0.3
		made.tube([Vector3(x, 3.3, 0.06), Vector3(x, 1.8, 0.06), Vector3(x, 1.58, 0.1), Vector3(x, 1.5, 0.17)], 0.028, PlantKit.BRASS, 10)
		made.lathe([Vector2(0.028, 0), Vector2(0.034, 0.03), Vector2(0.065, 0.07), Vector2(0.058, 0.07), Vector2(0.02, 0.02)], Vector3(x, 1.5, 0.17), PlantKit.BRASS, Vector3(65, 0, 0))
		made.box(Vector3(0.26, 0.06, 0.008), Vector3(x, 1.22, 0.033), "#151716 r0.42")
		if not String(TUBES[i][0]).is_empty():
			made.text(TUBES[i][0], 0.034, Vector3(x, 1.22, 0.038), "#e0bf74 r0.5", "sign")
		handle("Listen to the %s tube" % (String(TUBES[i][0]).to_lower() if not String(TUBES[i][0]).is_empty() else "unmarked"), Vector3(0.26, 0.5, 0.26), Vector3(x, 1.45, 0.14), func(_player: Player) -> void: listen(i))
		var stopper := pivot(Vector3(x, 1.53, 0.235))
		var plug := BowlingAssembly.new()
		plug.lathe([Vector2(0, 0), Vector2(0.05, 0), Vector2(0.05, 0.02), Vector2(0.018, 0.03), Vector2(0.018, 0.07), Vector2(0, 0.07)], Vector3.ZERO, "#e9e2cf r0.3", Vector3(65, 0, 0))
		part(plug.build(), Vector3.ZERO, stopper)
		_stoppers.append(stopper)
	part(made.build(), Vector3.ZERO)
	_ear = loop("loop_plant_tube", Vector3(0, 1.5, 0.3), -8.0, 6.0)
	_breath = loop("loop_plant_breath", Vector3(0, 1.5, 0.3), -4.0, 6.0)


func listen(i: int) -> void:
	if _open >= 0:
		return
	_open = i
	var plug := _stoppers[i]
	var home := plug.position
	create_tween().tween_property(plug, "position", home + Vector3(0, -0.26, 0), 0.3)
	sound("plant_blow", home, -8.0)
	fact("plant_tube")
	await get_tree().create_timer(1.1, false).timeout
	var odd := i == TUBES.size() - 1
	(_breath if odd else _ear).play()
	await get_tree().create_timer(1.0, false).timeout
	if not odd:
		Sounds.play(self, TUBES[i][2], home, -14.0, TUBES[i][3])
	Captions.say(self, TUBES[i][1], 4.0)
	await get_tree().create_timer(4.2, false).timeout
	_ear.stop()
	_breath.stop()
	create_tween().tween_property(plug, "position", home, 0.3)
	sound("plant_receiver", home, -12.0, 1.4)
	_open = -1
