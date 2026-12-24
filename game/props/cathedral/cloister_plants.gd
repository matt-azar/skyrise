extends Prop
## What grows in the garden besides the herbs: a medlar, climbing roses and clipped box. The origin is
## the floor's own.


func _ready() -> void:
	var put := func(id: String, x: float, z: float, yaw := 0.0, scale_ := 1.0) -> void:
		CathedralCloister.grow(self, id, Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)).scaled(Vector3.ONE * scale_), Vector3(x, 0.02, z)))
	put.call("medlar", -16.75, -12.05, 40.0, 0.92)
	# Roses beside the ways into the garden and at the corners
	put.call("rose", -14.36, -9.98, -90.0)
	put.call("rose_b", -14.36, -7.70, -90.0)
	put.call("rose_b", -17.79, -9.98, 90.0)
	put.call("rose", -17.79, -7.70, 90.0)
	put.call("rose", -16.70, -1.06, 180.0)
	put.call("rose_b", -15.45, -1.06, 180.0)
	for side: float in [-1.0, 1.0]:
		put.call("box_tiers", -16.075 + side * 1.12, -8.15, side * 40.0)
		put.call("box_ball", -16.075 + side * 1.2, -5.62, side * 70.0, 0.9)
	Blocks.add_shape(self, "Trunk", Vector3(0.28, 1.6, 0.28), Vector3(-16.75, 0.8, -12.05))
	for side: float in [-1.0, 1.0]:
		Blocks.add_shape(self, "Box%d" % side, Vector3(0.36, 1.1, 0.36), Vector3(-16.075 + side * 1.12, 0.55, -8.15))
		Blocks.add_shape(self, "Ball%d" % side, Vector3(0.4, 0.5, 0.4), Vector3(-16.075 + side * 1.2, 0.25, -5.62))
	_talk("Smell the roses", Vector3(0.5, 1.4, 0.4), Vector3(-14.42, 1.75, -9.98), ["They smell of roses. It is a relief when things do.", "“St. Maren’s Blush.” It came over in a boot."])
	_talk("Smell the roses", Vector3(0.6, 1.3, 0.4), Vector3(-17.75, 1.6, -7.70), ["An old climber. It was here before the wall, if you ask it.", "One bloom has already opened toward the elevator."])
	_talk("Pick a medlar", Vector3(0.7, 0.7, 0.7), Vector3(-16.75, 1.95, -12.05), ["Hard as a doorknob. Medlars are eaten rotten, in November, by the patient.", "You put it back where nobody will notice.", "The tree has lost one limb and kept the grudge."])


func _talk(prompt: String, size: Vector3, at: Vector3, lines: Array[String]) -> void:
	var next := [0]
	handle(prompt, size, at, func(_player: Player) -> void:
		Captions.say(self, lines[next[0] % lines.size()])
		next[0] += 1
		sound("greenhouse_leaves", at, -16.0))
