class_name HauntedBoneChandelier
extends Prop
## Skulls for cups and a candle in each.

const RADIUS := 0.66


func _ready() -> void:
	for i: int in 8:
		var way := Vector3(cos(TAU * i / 8.0), 0, sin(TAU * i / 8.0))
		var skull := HauntedUnder.statue(self, "skull", "haunted_bone", way * RADIUS + Vector3(0, 2.13, 0))
		skull.material_override = HauntedBones.bone()
		skull.rotation.y = atan2(way.x, way.z)
		var top := way * RADIUS + Vector3(0, 2.32, 0)
		cylinder(0.014, 0.08, top + Vector3(0, 0.035, 0), "haunted_wax")
		HauntedFlame.add_to(self, top + Vector3(0, 0.075, 0), 1.0)
	handle("Set it swinging", Vector3(1.4, 0.3, 1.4), Vector3(0, 2.2, 0), func(_by: Player) -> void:
		sound("haunted_under_rattle", Vector3(0, 2.2, 0), -8.0, 0.8)
		var house := HauntedHouse.of(self)
		if house != null:
			house.gutter(global_position + Vector3.UP * 2.0, 2.5, 1.5)
		var swing := create_tween()
		for turn: float in [0.03, -0.025, 0.018, -0.012, 0.0]:
			swing.tween_property(self, ^"rotation:z", turn, 0.75).set_trans(Tween.TRANS_SINE))
