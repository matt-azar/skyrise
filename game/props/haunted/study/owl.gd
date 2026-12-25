class_name HauntedStudyOwl
extends HauntedProp
## A stuffed owl on a perch. The bird is a scan, placed by study.py.

const HEAD := Vector3(0, 1.3, 0.0)


func _ready() -> void:
	handle("Stroke the owl", Vector3(0.3, 0.5, 0.3), Vector3(0, 1.22, 0), func(_player: Player) -> void: _stroke())


func _stroke() -> void:
	sound("haunted_study_slide", HEAD, -20.0, 1.6)
	Captions.say(self, "A barn owl, stuffed in 1890.")
