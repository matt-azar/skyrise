class_name StandInAct
extends FinaleAct
## Stands in for the act of a level that has none yet.


func _build() -> void:
	handle("Touch the stone", Vector3(0.8, 0.4, 0.8), Vector3(0, 1.0, 0), func(_player: Player) -> void: finish())
