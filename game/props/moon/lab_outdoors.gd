extends Prop
## Something that only stands outside. The central station of the instruments: it hums into the boots.


func _ready() -> void:
	words("CENTRAL STATION", 0.032, Vector3(0, 0.45, 0.263), Color("2a2d2e"), "sign")
	words("HANDS OFF.  E.P.", 0.026, Vector3(0, 0.36, 0.263), Color("a8371f"), "typed")
	handle("Hands off", Vector3(0.7, 0.5, 0.5), Vector3(0, 0.4, 0), func(_player: Player) -> void: Captions.say(self, "It says hands off."))
	# The ribbon cables that lie about on the ground.
	var here := global_position
	for goal: Vector3 in [Vector3(-16.4, 0, 60.4), Vector3(-11.6, 0, 64.0), Vector3(-9.0, 0, 48.0)]:
		var path: Array[Vector3] = []
		var to := MoonBase.middle + goal
		for i: int in 13:
			var t := i / 12.0
			var at := here.lerp(to, t) + global_basis.x * sin(t * 9.0) * 0.16
			at.y = MoonGround.height(at) + 0.012
			path.append(to_local(at))
		tube(path, 0.012, "#d2571e r0.6")
	MoonBase.outdoors(self)
