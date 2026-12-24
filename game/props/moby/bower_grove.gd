extends Prop
## The bower itself: the skeleton, the vines over it, the palms and the walls of
## leaves. Its origin is on the ground under the whale's breast, and it hums.

const HUM := "loop_moby_bower_hum"
const LONG_ENOUGH := 20.0 # Seconds before the ear is full of it.
const WEST := -7.9
const EAST := 7.9
const NORTH := -3.6
const SOUTH := 6.4

var inside := 0.0 ## Seconds the visitor has been in here.

var _hum: AudioStreamPlayer3D


func _ready() -> void:
	var bone := MobyBower.bone(self)
	MobyBower.add(self, "skeleton/skull", bone)
	MobyBower.add(self, "skeleton/bones", bone)
	MobyBower.add(self, "skeleton/annals", MobyBower.bone(self, {"carved": 1.0, "carving": MobyBower.picture("annals.png")}))
	var wood := MobyBower.sunny("leaf", self)
	MobyBower.add(self, "skeleton/work", MobyBower.timber())
	MobyBower.add(self, "skeleton/trophies", MobyBower.timber(0.12))
	for id: String in ["vines", "trunks", "fronds", "ferns", "creepers"]:
		MobyBower.add(self, "green/" + id, wood)
	MobyBower.add(self, "green/canoe", MobyBower.timber(0.1), Vector3(-0.1, 0, -2.45)).rotation.y = PI
	MobyBower.add(self, "green/walls", MobyBower.sunny("thicket", self, {"leaves": MobyBower.picture("thicket.jpg")}))
	MobyBower.add(self, "green/sky", MobyBower.sunny("roof", self, {"roof": MobyBower.picture("roof.jpg")}))
	_twine()
	_hum = loop(HUM, Vector3(0, 2.0, 1.0), -17.0, 13.0)
	MobyBower.every(self, 0.25, _listen)


## The ball of twine that found the way in and out again.
func _twine() -> void:
	var cord := "#a08a60 r0.95"
	var path: Array[Vector3] = [Vector3(-7.4, 0.02, 2.7), Vector3(-5.4, 0.02, 2.0), Vector3(-2.4, 0.02, 2.05), Vector3(0.4, 0.02, 1.9), Vector3(2.1, 0.02, 1.2), Vector3(2.0, 0.02, 0.2),
			Vector3(1.0, 0.02, -0.3), Vector3(0.2, 0.02, 0.35), Vector3(-0.7, 0.02, -0.45), Vector3(-1.5, 0.02, 0.4), Vector3(-2.3, 0.02, -0.1), Vector3(-2.75, 0.05, 0.12)]
	var smooth: Array[Vector3] = []
	for i: int in path.size() - 1:
		for k: int in 5:
			smooth.append(path[i].cubic_interpolate(path[i + 1], path[maxi(i - 1, 0)], path[mini(i + 2, path.size() - 1)], k / 5.0))
	smooth.append(path[-1])
	tube(smooth, 0.004, cord)
	ball(0.055, Vector3(-2.78, 0.055, 0.14), cord)
	for k: int in 5:
		var ring: Array[Vector3] = []
		for i: int in 13:
			ring.append(Vector3(-2.78, 0.055, 0.14) + Basis(Vector3(sin(k * 1.9), cos(k * 1.9), 0.3 * k - 0.6).normalized(), TAU * i / 12.0) * Vector3(sin(k * 2.0), 0.2, cos(k * 2.0)).cross(Vector3(sin(k * 1.9), cos(k * 1.9), 0.3 * k - 0.6)).normalized() * 0.055)
		tube(ring, 0.004, "#8f7a55 r0.95")


func holds(at: Vector3) -> bool:
	return at.x > WEST and at.x < EAST and at.z > NORTH and at.z < SOUTH and at.y > -1.0 and at.y < 5.0


## "By that humming, we, too, who look on the loom are deafened; and only when we
## escape it shall we hear the thousand voices that speak through it."
func _listen() -> void:
	var player := MobyBower.player_of(self)
	if player == null:
		return
	var at := to_local(player.global_position)
	if holds(at):
		inside += 0.25
		if not _hum.playing:
			_hum.play(randf() * 3.0)
	elif inside > 0.0:
		_hum.stop()
		if inside > LONG_ENOUGH:
			sound("moby_bower_voices", Vector3(clampf(at.x, WEST, EAST), 1.6, 2.9), -9.0)
		inside = 0.0
