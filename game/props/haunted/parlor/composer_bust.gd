extends Prop
## Anselm Quill in marble. He can be turned round, and turns back to watch
## whoever is in the room when they are not watching him.

const HEAD := "res://art/models/marble_bust_01/marble_bust_01.gltf"
const TOP := 1.1

@export var strip := 1

var _head: Node3D
var _turning: Tween


func _ready() -> void:
	_head = pivot(Vector3(0, TOP, 0))
	var bust := (load(HEAD) as PackedScene).instantiate() as Node3D
	bust.scale = Vector3.ONE * 1.1
	_head.add_child(bust)
	HauntedWaltzStrip.add_to(self, strip, Vector3(0.02, TOP + 0.004, 0.125), Vector3(-PI / 2.0 + 0.02, 0.0, 0.12))
	handle("Turn the bust round", Vector3(0.36, 0.5, 0.3), Vector3(0, TOP + 0.32, 0), func(_by: Player) -> void: _turn())
	HauntedHouse.behind_back(self, 3.0, Vector3(0, TOP + 0.35, 0), _watch)
	Blocks.light_from_probes(self)


func _turn() -> void:
	if _turning != null:
		_turning.kill()
	sound("creak", Vector3(0, TOP, 0), -14.0, 0.6)
	_turning = create_tween()
	_turning.tween_property(_head, ^"rotation:y", _head.rotation.y + PI, 0.9).set_trans(Tween.TRANS_SINE)


func _watch() -> void:
	var house := HauntedHouse.of(self)
	if house == null or house.player_place() != "music" or (_turning != null and _turning.is_running()):
		return
	var away := to_local(house.player().global_position)
	_head.rotation.y = clampf(atan2(away.x, away.z), -1.3, 1.3)
