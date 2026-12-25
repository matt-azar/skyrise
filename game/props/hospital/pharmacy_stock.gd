extends Prop
## Rows of bottles and jars that nobody has to sort, on shelves from the data. The
## front is +Z.

@export var wide := 5.1
@export var shelves: Array = [2.0, 2.5]
@export var deep := 0.0 ## Where the bottles stand, from the prop's middle.
@export var bays := 5
@export var seed_number := 7


func _ready() -> void:
	collision_layer = 0
	var dice := RandomNumberGenerator.new()
	dice.seed = seed_number
	var glass := HospitalGlassware.new()
	add_child(glass)
	for shelf: int in shelves.size():
		for bay: int in bays:
			var middle := (bay - (bays - 1) / 2.0) * wide / bays
			var color := HospitalPharmacy.GLASS[(bay * 2 + shelf * 3) % 5]
			var shape := (bay * 3 + shelf * 2) % 5
			var count := 6
			for i: int in count:
				var odd := (i + shelf) % 2 == 1
				var size := (1.22 if not odd else 0.9) * dice.randf_range(0.97, 1.03)
				var at := Vector3(middle + (i - (count - 1) / 2.0) * (wide / bays - 0.16) / count, float(shelves[shelf]), deep + (0.025 if odd else -0.015))
				glass.add(shape if not odd else 3, Transform3D(Basis(Vector3.UP, dice.randf_range(-0.2, 0.2)).scaled(Vector3.ONE * size), at), color, 0.2, dice.randf_range(0.35, 0.92), 1.0)
	glass.finish()
