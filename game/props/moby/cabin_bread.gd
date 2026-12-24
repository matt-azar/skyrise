class_name MobyCabinBread
extends Prop
## The bread barge. Its biscuits have been to sea before, and have passengers.
## The barge is the prop's boxes.

@export var top := 1.08

var _taken := 0


func _ready() -> void:
	part(HotelParts.shared("moby_barge_bread", func() -> Array:
		var parts: Array = []
		for i: int in 11:
			parts.append(HotelParts.turned(biscuit(Vector3(-0.12 + 0.08 * (i % 4), 0.012 * (i % 3) + 0.012 * floorf(i / 4.0), -0.05 + 0.05 * floorf(i / 4.0)))[0], Vector3(9.0 * (i % 3 - 1), i * 40.0, 7.0 * (i % 2))))
		return parts), Vector3(0, top - 0.06, 0))
	handle("Take a ship's biscuit", Vector3(0.42, 0.14, 0.26), Vector3(0, top, 0), _take)


static func biscuit(at := Vector3.ZERO) -> Array:
	return [HotelParts.lathe([Vector2(0, 0), Vector2(0.042, 0.0005), Vector2(0.046, 0.005), Vector2(0.044, 0.011), Vector2(0.03, 0.0125), Vector2(0, 0.0118)], at.x, at.y, at.z, "#ab8a58 r0.95")]


func _take(player: Player) -> void:
	var held := Held.new(&"moby_biscuit", "Ship's biscuit", Vector3(0.1, 0.02, 0.1))
	var mesh := MeshInstance3D.new()
	mesh.mesh = HotelParts.shared("moby_biscuit", biscuit)
	held.add_child(mesh)
	held.pose = Transform3D(Basis.from_euler(Vector3(1.0, 0.2, 0.1)), Vector3(0.14, -0.17, -0.38))
	held.verb = "Tap it on the table"
	held.data = {"bites": 0, "tapped": false}
	held.on_use = _use.bind(held)
	Hands.of(player).take(held)
	_taken += 1
	sound("moby_cabin_plate", Vector3(0, top, 0), -14.0, 0.8)
	if _taken == 1:
		Captions.say(self, "It is heavier than it was. Something in it leans to one side.")


func _use(player: Player, held: Held) -> void:
	if not held.data.tapped:
		held.data.tapped = true
		held.verb = "Eat"
		Hands.of(player).describe()
		Sounds.play(player, "moby_cabin_biscuit", Vector3.UP * 1.2, -4.0)
		await get_tree().create_timer(0.6, false).timeout
		if is_inside_tree() and is_instance_valid(player):
			Sounds.play(player, "moby_cabin_weevils", Vector3.UP * 0.9, -6.0)
			Captions.say(self, ["Eleven weevils leave, in order of rank.", "Four weevils leave. The rest have paid through to Spring.", "One weevil comes out, looks at you, and goes back in."][(_taken - 1) % 3])
		return
	held.data.bites += 1
	Sounds.play(player, "bite", Vector3.UP * 1.5, -6.0, 0.7)
	held.scale = Vector3.ONE * (1.0 - 0.22 * int(held.data.bites))
	if int(held.data.bites) >= 3:
		Hands.of(player).discard()
		Captions.say(self, "That was a year old, and is now yours.")
