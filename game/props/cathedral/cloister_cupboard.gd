extends Prop
## A Gothic cupboard for what the altar needs: bread, wine, candles and linen. Both sides open.

const MODEL := "res://art/models/GothicCabinet_01/GothicCabinet_01.gltf"
const SCALE := 0.8
const DEEP := 0.37 # Where the cupboard's own middle stands from the wall
const INSIDE: Array[String] = ["Linen and candles for the altar.", "Altar bread and wine."]

var _doors: Array[Node3D] = []
var _open: Array[bool] = [false, false]
var _pulls: Array[Interactable] = []


func _ready() -> void:
	var whole := (load(MODEL) as PackedScene).instantiate()
	for i: int in 4:
		var found := whole.find_child("GothicCabinet_01_door%d" % (i + 1), true, false) as MeshInstance3D
		var door := pivot(found.position * SCALE + Vector3(0, 0, DEEP))
		var leaf := part(found.mesh, Vector3.ZERO, door)
		leaf.scale = Vector3.ONE * SCALE
		_doors.append(door)
	whole.free()
	for side: int in 2:
		_pulls.append(handle("", Vector3(0.62, 1.5, 0.12), Vector3(-0.32 if side == 0 else 0.32, 0.98, 0.76), _use.bind(side)))
	_ask()


func _use(_player: Player, side: int) -> void:
	_open[side] = not _open[side]
	sound("cupboard_open" if _open[side] else "cupboard_close", Vector3(0, 1.0, 0.7), -8.0, 0.8)
	if _open[side]:
		Captions.say(self, INSIDE[side])
	for i: int in 4:
		if (i % 2 == 0) == (side == 0):
			create_tween().tween_property(_doors[i], ^"rotation:y", (-1.9 if side == 0 else 1.9) if _open[side] else 0.0, 0.8).set_trans(Tween.TRANS_SINE)
	_ask()


func _ask() -> void:
	for side: int in 2:
		_pulls[side].prompt = ("Close" if _open[side] else "Open") + " the cupboard"
