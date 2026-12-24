class_name HauntedEffigy
extends HauntedTomb
## A tomb with its owner carved on the lid. Adelaide's hands move when nobody
## is looking. Josiah lifts his hat.

const TOP := 0.86
const POSES: Array[String] = ["pray", "crossed", "lily", "point"]

var pose := 0

var _hands: MeshInstance3D


func _ready() -> void:
	super()
	HauntedUnder.statue(self, "effigy_" + who, "haunted_under_carved", Vector3(0, TOP + 0.13, 0))
	if who != "adelaide":
		return
	_hands = HauntedUnder.statue(self, "hands_pray", "haunted_under_carved", Vector3(0, TOP + 0.13, 0))
	HauntedHouse.behind_back(self, 7.0, Vector3(0, TOP + 0.3, 0), _change_hands)


## Any pose but the one she had.
func _change_hands() -> void:
	if not HauntedUnder.near(self, 12.0):
		return
	set_pose((pose + 1 + randi() % (POSES.size() - 1)) % POSES.size())
	sound("haunted_under_rattle", Vector3(0, 1, 0), -18.0, 0.6)


func set_pose(now: int) -> void:
	pose = now
	_hands.mesh = HauntedUnder.sculpted("hands_" + POSES[now])
