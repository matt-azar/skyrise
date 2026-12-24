extends Prop
## An ordinary folding chair, with something under the slipcover.

const Novelty := preload("res://game/props/mall/magic/novelty.gd")

var _cushion: MeshInstance3D


func _ready() -> void:
	_cushion = part(Novelty.whoopee_mesh(), Vector3(0, 0.465, 0))
	for seat: Node in find_children("*", "Seat", true, false):
		(seat as Seat).used.connect(func(_player: Player) -> void:
			sound("mall_magic_whoopee", Vector3(0, 0.5, 0), -1.0, randf_range(0.85, 1.15))
			var tween := create_tween()
			tween.tween_property(_cushion, "scale:y", 0.2, 0.6)
			tween.tween_interval(3.0)
			tween.tween_property(_cushion, "scale:y", 1.0, 1.2))
