extends Prop
## A lit sign hanging from the ceiling, read from both sides (or one, on a wall).
## It goes dark with the power.

@export var text := "EXIT"
@export var small := ""
@export var back := "d8782a"
@export var ink := "fff1d0"
@export var wide := 1.8
@export var tall := 0.36
@export var hangs := 0.5 ## Length of its rods. 0 on a wall.

var _panel: MeshInstance3D
var _labels: Array[Label3D] = []


func _ready() -> void:
	box(Vector3(wide + 0.05, tall + 0.05, 0.12), Vector3.ZERO, "#22211f r0.6")
	_panel = box(Vector3(wide, tall, 0.13), Vector3.ZERO, "#%s r0.5" % back)
	if hangs > 0.0:
		for side: float in [-1.0, 1.0]:
			box(Vector3(0.015, hangs, 0.015), Vector3(side * wide * 0.38, tall / 2.0 + hangs / 2.0, 0), "steel")
	for side: int in (2 if hangs > 0.0 else 1):
		var face := pivot(Vector3.ZERO)
		face.rotation.y = PI * side
		var raise := 0.045 if not small.is_empty() else 0.0
		_labels.append(words(text, tall * (0.52 if not small.is_empty() else 0.62), Vector3(0, raise, 0.068), Color(ink), "bold", face))
		if not small.is_empty():
			_labels.append(words(small, tall * 0.2, Vector3(0, -tall * 0.33, 0.068), Color(ink), "sign", face))
	Blocks.light_from_probes(self)
	var basement := Basement.of(self)
	basement.power_changed.connect(_show)
	_show(basement.power())


func _show(on: bool) -> void:
	_panel.material_override = Blocks.material("#%s r0.5 g0.9" % back) if on else null
	for label: Label3D in _labels:
		label.modulate = Color(ink) * (1.6 if on else 0.8)
