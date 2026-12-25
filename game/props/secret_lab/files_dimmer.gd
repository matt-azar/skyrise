extends Prop
## The dimmer by the briefing room's door.

var _knob: Node3D
var _use: Interactable


func _ready() -> void:
	ready.connect(LabFilesKit.letters.bind(self), CONNECT_ONE_SHOT)
	var art := LabFilesArt.new()
	art.cylinder(0.03, 0.02, Vector3(0, 0, 0.01), "#26282a r0.4", Vector3(90, 0, 0), 24)
	art.box(Vector3(0.004, 0.024, 0.003), Vector3(0, 0.014, 0.021), "#e4dfcd r0.5")
	_knob = pivot(Vector3(0, -0.015, 0.022))
	part(art.build(), Vector3.ZERO, _knob)
	var marks := LabFilesArt.new()
	marks.text("ROOM", 0.018, Vector3(0, 0.062, 0.0212), "#26282a r0.6")
	marks.text("DIM", 0.012, Vector3(-0.038, -0.062, 0.0212), "#26282a r0.6")
	marks.text("FULL", 0.012, Vector3(0.038, -0.062, 0.0212), "#26282a r0.6")
	part(marks.build(), Vector3.ZERO)
	_use = handle("Turn down the room lights", Vector3(0.14, 0.2, 0.08), Vector3(0, 0, 0.04), func(_player: Player) -> void:
		var screen := LabFilesScreen.of(self)
		if screen != null:
			screen.dim(not screen.is_dim))
	_show(false)
	FloorManager.when_complete(func() -> void:
		var screen := LabFilesScreen.of(self)
		if screen != null:
			screen.dimmed.connect(_show))


func _show(on: bool) -> void:
	_use.prompt = "Turn up the room lights" if on else "Turn down the room lights"
	create_tween().tween_property(_knob, "rotation:z", 2.1 if on else -2.1, 0.5)
