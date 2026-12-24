extends Prop
## A bed of lilies that lean toward whoever is in the room.

var _stems: Array[Node3D] = []


func _ready() -> void:
	var petal := HauntedShapes.sphere(Vector3(0.05, 0.007, 0.15), Blocks.material("#d8d4cc r0.6"), 8)
	var blade := HauntedShapes.sphere(Vector3(0.05, 0.5, 0.008), Blocks.material("#26361e r0.7"), 8)
	for i: int in 9:
		var stem := pivot(Vector3(-0.95 + 0.235 * i, 0.35, 0.28 + 0.1 * (i % 2)))
		var high := 0.62 + 0.09 * (i * 3 % 4)
		HotelFood.bar(stem, [Vector3.ZERO, Vector3(0.0, high * 0.6, 0.02), Vector3(0, high, 0.08)], 0.007, "#2c3e22 r0.7")
		for k: int in 5:
			var leaf := part(blade, Vector3(cos(k * 1.26) * 0.05, 0.2, sin(k * 1.26) * 0.05), stem)
			leaf.rotation = Vector3(sin(k * 1.26) * 0.35, -k * 1.26, -cos(k * 1.26) * 0.35)
		var bloom := pivot(Vector3(0, high, 0.09), stem)
		bloom.rotation.x = 1.0
		for k: int in 6:
			var hinge := pivot(Vector3.ZERO, bloom)
			hinge.rotation.y = TAU * k / 6.0
			var leaf := part(petal, Vector3(0, 0.055, 0.045), hinge)
			leaf.rotation.x = -0.85
		for k: int in 3:
			HotelFood.bar(bloom, [Vector3.ZERO, Vector3(cos(k * 2.1) * 0.02, 0.1, sin(k * 2.1) * 0.02)], 0.002, "#b8701c r0.7")
		_stems.append(stem)
	handle("Smell the lilies", Vector3(2.1, 0.7, 0.5), Vector3(0, 0.85, 0.34), func(_by: Player) -> void:
		Captions.say(self, ["Sweet, and cold.", "They smell of every funeral the house ever gave.", "One of them smells you back."].pick_random()))


func _process(delta: float) -> void:
	var house := HauntedHouse.of(self)
	if house == null or house.player() == null or house.distance(global_position) > 8.0:
		return
	var toward := to_local(house.player().global_position)
	for i: int in _stems.size():
		var way := (toward - _stems[i].position) * Vector3(1, 0, 1)
		var lean := way.normalized() * 0.22
		var ease_ := 1.0 - exp(-(0.4 + 0.07 * i) * delta)
		_stems[i].rotation.x = lerpf(_stems[i].rotation.x, lean.z, ease_)
		_stems[i].rotation.z = lerpf(_stems[i].rotation.z, -lean.x, ease_)
