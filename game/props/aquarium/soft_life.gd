class_name SoftLife
## Puts the octopus and the deep-sea animals into their tanks.


static func fill(tank: Tank) -> void:
	match tank.tank_id:
		"den":
			tank.add_child(Prospera.new(tank))
		"anglerfish":
			tank.add_child(Anglerfish.new(tank))
		"gulper_eel":
			tank.add_child(GulperEel.new(tank))
		"vampire_squid":
			tank.add_child(VampireSquid.new(tank))
