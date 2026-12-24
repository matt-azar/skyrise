extends Prop
## The guillotine. It is locked, and stays locked.

const SAID: Array[String] = ["Locked. Good.", "Still locked.", "It is a very good lock.", "Somewhere in the map room, Dr. Halloran looks up."]

var _wheel: Node3D
var _tries := 0


func _ready() -> void:
	_wheel = pivot(Vector3(0, 1.55, -0.06))
	var rim := PackedVector3Array()
	for i: int in 25:
		rim.append(Vector3(cos(TAU * i / 24.0), 0, sin(TAU * i / 24.0)) * 0.22)
	var pieces: Array[Array] = [[Shapes.tube(rim, 0.015, Blocks.material("#1f2226 r0.42 m0.35"), 8), Vector3.ZERO], [Ironwork.spun([Vector2(0, -0.08), Vector2(0.03, -0.08), Vector2(0.04, 0), Vector2(0.03, 0.03), Vector2(0, 0.035)], "lib_brass_loose"), Vector3.ZERO]]
	for i: int in 4:
		pieces.append([Ironwork.rod(Vector3.ZERO, Vector3(cos(TAU * i / 4.0), 0, sin(TAU * i / 4.0)) * 0.215, 0.011, "#1f2226 r0.42 m0.35"), Vector3.ZERO])
	part(Ironwork.join(pieces), Vector3.ZERO, _wheel)
	handle("Try the wheel", Vector3(0.5, 0.16, 0.5), Vector3(0, 1.55, -0.02), func(_player: Player) -> void:
		sound("lib_bindery_latch", Vector3(0, 1.5, 0), -3.0)
		Captions.say(self, SAID[mini(_tries, SAID.size() - 1)], 2.5)
		_tries = (_tries + 1) % (SAID.size() + 1)
		var tween := create_tween()
		tween.tween_property(_wheel, "rotation:y", 0.13, 0.08)
		tween.tween_property(_wheel, "rotation:y", 0.0, 0.16))
