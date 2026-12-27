extends Prop
## The grass between the paths. The prop's origin is on the garden's long path, at the floor's own z = 0.

const WEST := -1.68
const EAST := 1.68
const NORTH := -12.82
const SOUTH := -1.05
const PATH := 0.45
const CROSS := Vector2(-9.9, -8.55) # The path from the stairs
const GREEN := Color(0.66, 0.95, 0.72)
const TO_WELL := -10.68 # Where the path goes on to the well
const BARE: Array[Vector3] = [Vector3(0, -6.75, 0.5), Vector3(-1.08, -10.62, 0.3), Vector3(1.09, -12.45, 0.7), Vector3(0, -11.4, 0.72), Vector3(-1.13, -1.86, 0.66), Vector3(1.13, -1.86, 0.66),
		Vector3(-1.13, -3.18, 0.66), Vector3(1.13, -3.18, 0.66), Vector3(-1.13, -4.5, 0.66), Vector3(1.13, -4.5, 0.66)] # x, z and how far


func _ready() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 76
	var short: Array[Transform3D] = []
	var long: Array[Transform3D] = []
	var size := Vector3(0.44, 1, 0.44)
	var z := NORTH + 0.24
	while z < SOUTH - 0.2:
		var x := WEST + 0.24
		while x < EAST - 0.2:
			var at := Vector2(x + dice.randf_range(-0.05, 0.05), z + dice.randf_range(-0.05, 0.05))
			if _is_grass(at):
				var turned := Basis(Vector3.UP, dice.randi_range(0, 3) * PI / 2.0).scaled(Vector3(size.x, dice.randf_range(0.7, 1.1), size.z))
				var edge := absf(at.x) > 1.35 or at.y < NORTH + 0.5
				(long if edge and dice.randf() < 0.6 else short).append(Transform3D(turned, Vector3(at.x, 0.025, at.y)))
			x += 0.42
		z += 0.42
	CathedralCloister.grow_many(self, "grass_short", short, GREEN)
	CathedralCloister.grow_many(self, "grass_mid", long, GREEN)


func _is_grass(at: Vector2) -> bool:
	if at.y > CROSS.x - 0.18 and at.y < CROSS.y + 0.18 or (at.y > CROSS.y and absf(at.x) < PATH + 0.18) or (at.y > TO_WELL and at.y < CROSS.x and absf(at.x) < PATH + 0.18):
		return false
	for spot: Vector3 in BARE:
		if maxf(absf(at.x - spot.x), absf(at.y - spot.y)) < spot.z + 0.1:
			return false
	return true
