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
const SHAPES: Array[String] = ["Cup", "Column", "Walker"]


func _ready() -> void:
	var made: Array[Array] = []
	for cup: Array in CUPS:
		var at := Vector3(cup[1], SHELVES[cup[0]], 0.0)
		made.append([SchoolKit.shape("furniture/small", SHAPES[cup[2]]), Transform3D(Basis.from_scale(Vector3.ONE * float(cup[3])), at)])
		handle("Read the plate", Vector3(0.24, 0.4, 0.05), at + Vector3(0, 0.2, 0.17), func(_player: Player) -> void: Captions.say(self, cup[4]))
	part(SchoolKit.join(made), Vector3.ZERO)
	var glow := lamp(Vector3(0, 1.85, 0.12), Color("ffdf9e"), 0.55, 2.6)
	glow.light_specular = 0.8
