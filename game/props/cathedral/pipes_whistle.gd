class_name CathedralPipesWhistle
extends Prop
## The smallest pipe in the workshop, to pocket and blow anywhere. It is always back in its tray.

const NOTES: Array[int] = [12, 14, 16, 19, 21, 24]

@export var at := Vector3(0, 0.9, 0)

var _blown := 0


func _ready() -> void:
	_make(self, at)
	handle("Take the little pipe", Vector3(0.2, 0.08, 0.12), at + Vector3(0, 0.02, 0), func(player: Player) -> void:
		if Hands.has(self, "organ_pipe"):
			return
		var held := Held.new(&"organ_pipe", "Little organ pipe", Vector3(0.16, 0.03, 0.03))
		held.verb = "Blow"
		held.pose = Transform3D(Basis.from_euler(Vector3(0.2, 0.9, 0.5)), Vector3(0.2, -0.2, -0.42))
		_make(held, Vector3.ZERO)
		held.on_use = func(by: Player) -> void:
			Sounds.play(by, "cathedral_pipes_blow_flute", Vector3(0, 1.5, 0), -8.0, pow(2.0, NOTES[_blown % NOTES.size()] / 12.0))
			_blown += 1
		Hands.of(player).take(held))


func _make(parent: Node3D, place: Vector3) -> void:
	var lying := pivot(place + Vector3(-0.07, 0.012, 0), parent)
	lying.rotation = Vector3(0, 0, -PI / 2.0)
	lathe([Vector2(0.003, 0), Vector2(0.011, 0.045), Vector2(0.011, 0.15), Vector2(0.0, 0.149)], Vector3.ZERO, "cathedral_pipes_metal", lying)
	box(Vector3(0.012, 0.005, 0.004), Vector3(0, 0.048, 0.01), "#080706 r1", lying)
