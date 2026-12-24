class_name HotelBellCase
extends HotelStory
## Mr. Pell's sample case: eight doorbells that work and a ninth button with no
## bell.

const NAMES: Array[String] = ["The Regent", "The Cathedral", "The Attention", "The Quarter Turn",
		"The Aviary", "The Arrival", "The Nursery", "The Discretion"]
const COLUMN := 0.2


func _ready() -> void:
	for i: int in 8:
		var at := Vector3(-0.3 + (i % 4) * COLUMN, 1.27 - (i / 4) * 0.21, -0.115)
		_make_bell(i, at)
		await FloorManager.breathe(self)
	# The ninth lies on the table on a coil of wire.
	var ninth := pivot(Vector3(0.3, 0.765, 0.17))
	cylinder(0.034, 0.016, Vector3(0, 0.008, 0), "marble_black", ninth)
	var knob := cylinder(0.013, 0.014, Vector3(0, 0.021, 0), "hotel_velvet_red", ninth)
	var coil: Array[Vector3] = []
	for i: int in 30:
		coil.append(Vector3(cos(i * 0.62) * (0.03 + i * 0.0012), 0.004 + 0.002 * (i % 3), sin(i * 0.62) * (0.03 + i * 0.0012)) + Vector3(0.02 + i * 0.001, 0, 0.01))
	tube(coil, 0.0016, "#8a5a30 r0.4 m1", ninth)
	await FloorManager.breathe(self)
	handle("Press the one with no bell", Vector3(0.12, 0.07, 0.12), Vector3(0, 0.025, 0), func(_player: Player) -> void:
		_push(knob, Vector3(0, -0.006, 0))
		sound("button", Vector3(0.3, 0.8, 0.17), -14.0)
		tally("far"), ninth)
	var orders := HotelStoryPaper.new()
	orders.text = "hotel_stories/orders"
	orders.position = Vector3(-0.23, 0.785, 0.16)
	orders.rotation.y = 0.12
	add_child(orders)
	begin_story()


func _make_bell(i: int, at: Vector3) -> void:
	var home := pivot(at)
	var knob: MeshInstance3D
	match i:
		0:
			rounded(Vector3(0.09, 0.09, 0.016), 0.012, Vector3(0, 0, 0.008), "hotel_brass", home)
			knob = _knob(0.017, "hotel_china", home)
		1:
			var arch := PackedVector2Array([Vector2(-0.045, -0.055), Vector2(0.045, -0.055), Vector2(0.045, 0.02), Vector2(0.026, 0.05), Vector2(0, 0.066), Vector2(-0.026, 0.05), Vector2(-0.045, 0.02)])
			part(Shapes.prism(arch, 0.016, Blocks.material("hotel_gold")), Vector3(0, 0, 0.008), home)
			knob = _knob(0.014, "marble_black", home)
		2:
			rounded(Vector3(0.075, 0.075, 0.02), 0.004, Vector3(0, 0, 0.01), "marble_black", home)
			knob = _knob(0.024, "#b02020 r0.35", home)
		3:
			_plate(0.048, "chrome", home)
			knob = rounded(Vector3(0.056, 0.016, 0.02), 0.006, Vector3(0, 0, 0.026), "chrome", home)
		4:
			_plate(0.046, "#2c5c54 r0.35", home)
			knob = _knob(0.014, "hotel_gold", home)
			for side: float in [-1.0, 1.0]:
				part(Shapes.sphere(Vector3(0.05, 0.016, 0.01), Blocks.material("hotel_gold")), Vector3(side * 0.028, 0.026, 0.018), home).rotation.z = side * 0.5
		5:
			_plate(0.056, "hotel_gold", home)
			_plate(0.044, "hotel_brass", home, 0.018)
			knob = _knob(0.02, "hotel_gold", home, 0.024)
		6:
			rounded(Vector3(0.085, 0.085, 0.016), 0.03, Vector3(0, 0, 0.008), "#d8a8a8 r0.5", home)
			knob = _knob(0.014, "#e8dcb0 r0.4", home)
		7:
			rounded(Vector3(0.03, 0.08, 0.012), 0.005, Vector3(0, 0, 0.006), "hotel_walnut", home)
			knob = _knob(0.006, "hotel_china", home, 0.015)
	var label := words(NAMES[i], 0.016, Vector3(0, -0.086, 0.004), Color("e9cf94"), "deco", home)
	label.name = "Name"
	handle("Turn it" if i == 3 else "Ring " + NAMES[i], Vector3(0.14, 0.15, 0.06), Vector3(0, 0, 0.02), func(_player: Player) -> void: _ring(i, knob), home)


func _plate(radius: float, material: String, home: Node3D, deep := 0.012) -> void:
	cylinder(radius, deep, Vector3(0, 0, deep / 2.0), material, home).rotation.x = PI / 2.0


func _knob(radius: float, material: String, home: Node3D, at := 0.019) -> MeshInstance3D:
	var knob := cylinder(radius, 0.012, Vector3(0, 0, at), material, home)
	knob.rotation.x = PI / 2.0
	return knob


func _push(knob: MeshInstance3D, way: Vector3) -> void:
	var tween := create_tween()
	tween.tween_property(knob, "position", way, 0.06).as_relative()
	tween.tween_property(knob, "position", -way, 0.15).as_relative()


func _ring(i: int, knob: MeshInstance3D) -> void:
	if i == 3:
		create_tween().tween_property(knob, "rotation:z", TAU, 0.9).as_relative().set_trans(Tween.TRANS_SINE)
	else:
		_push(knob, Vector3(0, 0, -0.005))
	sound("hotel_bell_%d" % (i + 1), Vector3(0, 1.1, -0.1), -5.0)
	var rung: Array = kept.get_or_add("rung", [])
	if not rung.has(i):
		rung.append(i)
	Facts.put("hotel.bells")
