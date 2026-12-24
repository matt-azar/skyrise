extends Prop
## Iron rungs up the side of a platform. The origin is on the track bed at the
## platform's edge, and the platform is toward -Z.


func _ready() -> void:
	for i: int in 3:
		tube([Vector3(-0.2, 0.25 + i * 0.27, 0), Vector3(-0.2, 0.25 + i * 0.27, 0.06), Vector3(0.2, 0.25 + i * 0.27, 0.06), Vector3(0.2, 0.25 + i * 0.27, 0)], 0.012, "#a08a5a r0.5 m0.4")
	handle("Climb up", Vector3(0.9, 1.0, 0.16), Vector3(0, 0.55, 0.04), func(player: Player) -> void:
		sound("subway_climb", Vector3(0, 0.6, 0), -6.0)
		var up := global_transform * Vector3(0, SubwayLine.PLATFORM - SubwayLine.BED + 0.03, -0.55)
		player.place(up))
