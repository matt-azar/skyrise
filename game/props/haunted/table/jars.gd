extends HauntedProp
## Shelves of preserves with odd labels. Some are lit from behind by a lamp
## that nobody filled, and two of them look back.
##
## In floor data, `row` picks a list in data/haunted_table.json.

const ROWS: Array[float] = [0.45, 0.88, 1.3, 1.7]
const GLOW := " r0.12 g%.2f a0.92"

@export var row := "plain"
@export var glows := false

var _eyes: Array[Node3D] = []


func _ready() -> void:
	var listed: Array = HauntedSupper.data().jars[row]
	for i: int in listed.size():
		var at := Vector3(-0.98 + 0.28 * (i % 4) + (0.26 if i % 4 > 1 else 0.0) + 0.03 * sin(i * 3.1), ROWS[3 - i / 4], 0.17)
		_add_jar(listed[i], at, 0.9 + 0.12 * sin(i * 1.9))
	# Plain ones behind and between, as one mesh for each kind.
	for kind: int in 3:
		var spots: Array[Transform3D] = []
		for i: int in 60:
			if i % 3 == kind and (i * 7) % 5 != 0:
				spots.append(Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * (0.55 + 0.1 * (i * 3 % 4))), Vector3(-1.05 + 0.15 * (i % 15) + (0.03 if i % 15 > 6 else 0.0), ROWS[i / 15], 0.065)))
		var crowd := MultiMeshInstance3D.new()
		crowd.multimesh = MultiMesh.new()
		crowd.multimesh.transform_format = MultiMesh.TRANSFORM_3D
		crowd.multimesh.mesh = HauntedShapes.lathe(_outline(0.0), Blocks.material(["#7a4a18", "#5a1424", "#6a6a30"][kind] + (GLOW % 0.3 if glows else " r0.15")), 10)
		crowd.multimesh.instance_count = spots.size()
		for i: int in spots.size():
			crowd.multimesh.set_instance_transform(i, spots[i])
		crowd.visibility_range_end = 12.0
		add_child(crowd)
	if glows:
		lamp(Vector3(0, 1.35, 0.7), Color(1.0, 0.62, 0.28), 0.55, 3.0)
		_add_lamp(Vector3(-0.02 - 0.22, 1.3, 0.17))
	set_process(not _eyes.is_empty())


static func _outline(inset: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(0, inset), Vector2(0.05 - inset, inset), Vector2(0.056 - inset, 0.01), Vector2(0.056 - inset, 0.13), Vector2(0.04 - inset, 0.155), Vector2(0.04 - inset, 0.17), Vector2(0, 0.17)])


func _add_jar(told: Array, at: Vector3, size: float) -> void:
	var jar := pivot(at)
	jar.scale = Vector3.ONE * size
	part(HauntedShapes.lathe(_outline(0.0), Blocks.material("#c8d4d0 r0.05 a0.1"), 18), Vector3.ZERO, jar)
	var filling := PackedVector2Array([Vector2(0, 0.004), Vector2(0.051, 0.004), Vector2(0.052, 0.12), Vector2(0, 0.124)])
	part(HauntedShapes.lathe(filling, Blocks.material(String(told[1]) + (GLOW % 0.35 if glows else " r0.2 a0.92")), 18), Vector3.ZERO, jar)
	part(HauntedShapes.lathe(PackedVector2Array([Vector2(0, 0.168), Vector2(0.044, 0.168), Vector2(0.052, 0.15), Vector2(0.056, 0.14), Vector2(0.046, 0.18), Vector2(0, 0.186)]), Blocks.material(["#7a3a34 r1", "#b8ac90 r1", "#3a4a34 r1"][int(at.x * 100.0) % 3]), 12), Vector3.ZERO, jar)
	box(Vector3(0.086, 0.04, 0.002), Vector3(0, 0.055, 0.0555), "#d8ceb0 r1", jar)
	var text: String = told[0]
	var label := words(text.replace(", ", ",\n") if text.length() > 11 else text, 0.0165 if text.length() < 10 else 0.0125, Vector3(0, 0.055, 0.0575), Color("2a1a14"), "serif_bold", jar)
	label.line_spacing = -8.0
	label.visibility_range_end = 5.0
	handle("Read the label", Vector3(0.13, 0.2, 0.13), Vector3(0, 0.09, 0), func(_by: Player) -> void:
		sound("aquarium_jar_twist", at, -18.0)
		Captions.say(self, told[2])
		var turn := create_tween()
		turn.tween_property(jar, ^"rotation:y", 0.5, 0.25)
		turn.tween_property(jar, ^"rotation:y", 0.0, 0.4), jar)
	if told.size() > 3:
		for i: int in 5:
			var eye := pivot(Vector3(cos(i * 2.5) * 0.026, 0.03 + 0.019 * i, sin(i * 2.5) * 0.026), jar)
			ball(0.0135, Vector3.ZERO, "#e8e0cc r0.15 g0.25", eye)
			ball(0.007, Vector3(0, 0, 0.0082), "#5a3a14 r0.1", eye)
			ball(0.0038, Vector3(0, 0, 0.0128), "#050505 r0.1", eye)
			_eyes.append(eye)


func _add_lamp(at: Vector3) -> void:
	HotelFood.turned(self, [0.0, 0.0, 0.03, 0.0, 0.03, 0.03, 0.012, 0.04, 0.0, 0.04], at, "haunted_brass", 12)
	HauntedFlame.add_to(self, at + Vector3(0, 0.04, 0), 1.3)


## The eyes follow whoever is in the pantry, a little behind.
func _process(delta: float) -> void:
	var house := HauntedHouse.of(self)
	if house == null or house.player() == null or house.distance(global_position) > 5.0:
		return
	var face := house.player().global_position + Vector3.UP * 1.55
	for i: int in _eyes.size():
		var wanted := _eyes[i].global_transform.looking_at(face, Vector3.UP, true).basis.get_rotation_quaternion()
		var now := _eyes[i].global_basis.get_rotation_quaternion()
		var size := _eyes[i].global_basis.get_scale()
		_eyes[i].global_basis = Basis(now.slerp(wanted, 1.0 - exp(-(2.0 + i % 3) * delta))).scaled(size)
