extends Prop
## A tub of recorders. Look up to play higher.

const NOTES: Array[float] = [0.667, 0.749, 0.841, 0.891, 1.0, 1.122, 1.26, 1.335, 1.498]


func _ready() -> void:
	for i: int in 5:
		var one := part(SchoolThings.mesh("recorder"), Vector3(cos(i * 1.3) * 0.05, 0.02, sin(i * 1.3) * 0.05))
		one.rotation = Vector3(sin(i * 1.3) * 0.2, i * 2.0, -cos(i * 1.3) * 0.2)
	handle("Take a recorder", Vector3(0.24, 0.42, 0.24), Vector3(0, 0.2, 0), func(player: Player) -> void:
		var hands := Hands.of(player)
		if Hands.has(self, "school_recorder"):
			hands.discard()
			return
		var made := SchoolThings.held("recorder", "Recorder", "")
		made.verb = "Play. Look up for higher"
		made.pose = Transform3D(Basis.from_euler(Vector3(1.0, 0, 0)), Vector3(0.0, -0.34, -0.5))
		made.on_use = func(by: Player) -> void:
			var note := clampi(roundi(remap(by.pitch, -0.7, 0.7, 0, NOTES.size() - 1)), 0, NOTES.size() - 1)
			Sounds.play(made, "school_recorder", Vector3.ZERO, -8.0, NOTES[note] * randf_range(0.985, 1.015))
		hands.take(made))
