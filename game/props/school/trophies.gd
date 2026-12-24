extends Prop
## The trophies behind the glass, opposite the elevator. The case is in the
## prop's data, with shelves at these heights.

const SHELVES: Array[float] = [0.5, 0.97, 1.44]
## Shelf, how far across, which shape, its size, and what the plate says.
const CUPS: Array[Array] = [
	[2, -0.75, 0, 1.0, "Spelling Bee, 1961. First Place."], [2, 0.0, 1, 1.15, "Perfect Attendance, Room 12, 1958."], [2, 0.75, 0, 0.9, "Spelling Bee, 1962. First Place."],
	[1, -0.78, 2, 1.0, "Walkathon, 1979. First Place."], [1, -0.3, 1, 0.8, "Clean Room Award, 1983. Room 27."], [1, 0.28, 0, 1.05, "County Quiz Finals, 1986. Runner-Up."], [1, 0.78, 2, 0.9, "Walkathon, 1980. First Place."],
	[0, -0.5, 1, 0.9, "Science Fair, 1990. Third Place."], [0, 0.45, 1, 0.9, "Science Fair, 1994. Second Place."],
]
const GOLD := "#d9ae4c r0.25 m0.7"
const WOOD := "#4a2c1c r0.35"


func _ready() -> void:
	var made: Array[Array] = []
	for cup: Array in CUPS:
		var at := Vector3(cup[1], SHELVES[cup[0]], 0.0)
		for piece: Array in _cup(cup[2], cup[3]):
			made.append([piece[0], Transform3D(Basis.IDENTITY, at) * (piece[1] as Transform3D)])
		handle("Read the plate", Vector3(0.24, 0.4, 0.05), at + Vector3(0, 0.2, 0.17), func(_player: Player) -> void: Captions.say(self, cup[4]))
	part(SchoolKit.join(made), Vector3.ZERO)
	var glow := lamp(Vector3(0, 1.85, 0.12), Color("ffdf9e"), 0.55, 2.6)
	glow.light_specular = 0.8


func _cup(kind: int, big: float) -> Array[Array]:
	var made: Array[Array] = [
		[Blocks.box_mesh(Vector3(0.13, 0.07, 0.1) * big, WOOD), SchoolKit.at(0, 0.035 * big, 0)],
		[Blocks.box_mesh(Vector3(0.08, 0.03, 0.002) * big, GOLD), SchoolKit.at(0, 0.035 * big, 0.051 * big)]]
	var gold := Blocks.material(GOLD)
	var up := 0.07 * big
	match kind:
		0:
			made.append([Shapes.lathe(PackedVector2Array([Vector2(0.045, 0), Vector2(0.012, 0.02), Vector2(0.009, 0.07), Vector2(0.02, 0.085), Vector2(0.058, 0.14), Vector2(0.066, 0.21), Vector2(0.06, 0.212), Vector2(0.05, 0.14), Vector2(0, 0.1)]), gold, 18), SchoolKit.at(0, up, 0).scaled_local(Vector3.ONE * big)])
			for side: float in [-1.0, 1.0]:
				made.append([SchoolKit.bar([Vector3(side * 0.062, 0.19, 0), Vector3(side * 0.098, 0.19, 0), Vector3(side * 0.095, 0.14, 0), Vector3(side * 0.045, 0.115, 0)], 0.005, GOLD, 6), SchoolKit.at(0, up, 0).scaled_local(Vector3.ONE * big)])
		1:
			made.append([Shapes.lathe(PackedVector2Array([Vector2(0.03, 0), Vector2(0.022, 0.02), Vector2(0.022, 0.2), Vector2(0.034, 0.215), Vector2(0, 0.22)]), Blocks.material("#2f5f86 r0.15 m0.6"), 14), SchoolKit.at(0, up, 0).scaled_local(Vector3.ONE * big)])
			made.append([Shapes.sphere(Vector3.ONE * 0.05, gold, 12), SchoolKit.at(0, up + 0.245 * big, 0).scaled_local(Vector3.ONE * big)])
		_: # Somebody walking.
			var body := SchoolKit.at(0, up, 0).scaled_local(Vector3.ONE * big)
			made.append([Shapes.sphere(Vector3.ONE * 0.04, gold, 12), body * SchoolKit.at(0, 0.215, 0)])
			for limb: Array in [[Vector3(0, 0.19, 0), Vector3(0, 0.1, 0), 0.016], [Vector3(0, 0.105, 0), Vector3(0.04, 0.0, 0), 0.009], [Vector3(0, 0.105, 0), Vector3(-0.035, 0.0, 0), 0.009], [Vector3(0, 0.18, 0), Vector3(-0.045, 0.12, 0), 0.007], [Vector3(0, 0.18, 0), Vector3(0.045, 0.125, 0), 0.007]]:
				made.append([SchoolKit.bar([limb[0], limb[1]], limb[2], GOLD, 7), body])
	return made
