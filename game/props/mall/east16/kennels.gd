extends Prop
## Five kennels with doors that open. One of them prefers to be shut.

const Stock := preload("res://game/props/mall/east16/stock.gd")
const SHY := 3
const INSIDE: Array[String] = ["A blanket, turned around three times.", "A chewed slipper. Only the left.", "Straw. It is still settling.", "Somebody would like some privacy.", "A bowl, and a photograph of a different dog."]

## Each door's middle, width and height.
@export var doors: Array = []

var open: Array = []

var _hinges: Array[Node3D] = []
var _handles: Array[Interactable] = []
var _patience := 2.5


func _ready() -> void:
	remember()
	for i: int in doors.size():
		var at := Vector3(doors[i][0], doors[i][1], doors[i][2])
		var wide := float(doors[i][3])
		var tall := float(doors[i][4])
		var hinge := pivot(at - Vector3(wide / 2, 0, 0))
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		tool.set_material(Blocks.material("chrome"))
		for side: float in [-1.0, 1.0]:
			_bar(tool, Vector3(wide / 2, side * (tall / 2 - 0.012), 0), Vector3(wide - 0.01, 0.018, 0.014))
			_bar(tool, Vector3(wide / 2 + side * (wide / 2 - 0.012), 0, 0), Vector3(0.016, tall, 0.014))
		for k: int in 9:
			_bar(tool, Vector3(wide * (k + 1) / 10.0, 0, 0), Vector3(0.006, tall, 0.006))
		part(tool.commit(), Vector3.ZERO, hinge).visibility_range_end = 0.0
		_hinges.append(hinge)
		open.append(false)
		_handles.append(handle("Open the kennel", Vector3(wide, tall, 0.08), Vector3(wide / 2, 0, 0.02), func(_player: Player) -> void: _swing(i, not open[i]), hinge))


func capture() -> Array:
	return open


func restore(state: Variant) -> void:
	for i: int in mini((state as Array).size(), open.size()):
		open[i] = bool(state[i])
		_hinges[i].rotation.y = -1.9 if open[i] else 0.0
		_handles[i].prompt = "Close the kennel" if open[i] else "Open the kennel"


func _swing(i: int, now: bool, softly := false) -> void:
	open[i] = now
	_handles[i].prompt = "Close the kennel" if now else "Open the kennel"
	sound("mall_latch", _hinges[i].position, -16.0 if softly else -7.0)
	create_tween().set_trans(Tween.TRANS_SINE).tween_property(_hinges[i], "rotation:y", -1.9 if now else 0.0, 1.4 if softly else 0.45)
	if now:
		Captions.say(self, INSIDE[i % INSIDE.size()])


func _process(delta: float) -> void:
	if open.size() <= SHY or not open[SHY]:
		return
	if Stock.watched(self, _hinges[SHY].global_position, 40.0, 10.0):
		_patience = 2.0
	else:
		_patience -= delta
		if _patience < 0.0:
			_swing(SHY, false, true)


func _bar(tool: SurfaceTool, at: Vector3, size: Vector3) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	tool.append_from(mesh, 0, Transform3D(Basis.IDENTITY, at))
