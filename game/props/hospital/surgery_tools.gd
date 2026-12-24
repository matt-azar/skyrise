class_name HospitalSurgeryTools
## The instruments, by id. Each lies on its back along x, with its handle at -x,
## its working end at +x and its top toward +y. They are safe, blunt and polished.

## Name, and what the card in the cabinet says.
const ABOUT: Dictionary[String, Array] = {
	"retractor": ["Retractor", "Holds things open politely."],
	"towel_clip": ["Towel clip", "For towels. Only ever for towels."],
	"needle_holder": ["Needle holder", "For stitching canvas without pricking a thumb."],
	"mallet": ["Bone mallet", "Mostly used on the radiator."],
	"forceps": ["Dressing forceps", "Two fingers, longer and thinner."],
	"scissors": ["Bandage scissors", "The blunt end goes first. That is the whole secret."],
	"mirror": ["Throat mirror", "Warm it first, or he will cough."],
	"spoon": ["Soup spoon", "Dr. Amsel's. Return it."],
	"fork": ["Tuning fork", "For ears, and for settling arguments about A."],
	"funnel": ["Funnel", "It has also been a hat."],
	"kidney": ["Kidney dish", "Named for its shape."],
	"hammer": ["Reflex hammer", "On loan from Consulting since 1949."],
	"clamp": ["Clamp", "Holds on until told otherwise."],
	"calipers": ["Calipers", "He is exactly as wide as he was last year."],
	"shoehorn": ["Shoehorn", "For theater clogs. Do not boil."],
	"syringe": ["Ear syringe", "Warm water only. Everybody hears better after."],
	"corkscrew": ["Corkscrew", "Dr. Farrow's. For corks."],
	"candle": ["Birthday candle", "Mr. Pemberton's. He is seventy-one again in May."],
}


static func title(id: String) -> String:
	return String(ABOUT[id][0])


static func make(id: String) -> Node3D:
	var root := Node3D.new()
	match id:
		"retractor":
			HospitalSurgery.cut(root, [Vector2(-0.1, -0.012), Vector2(0.06, -0.008), Vector2(0.06, 0.008), Vector2(-0.1, 0.012)], 0.003, HospitalSurgery.STEEL, Vector3(0, 0.0015, 0), Vector3(PI / 2, 0, 0))
			for i: int in 3:
				HospitalSurgery.add(root, Blocks.cylinder_mesh(Vector3(0.011, 0.0036, 0.011), HospitalSurgery.RUBBER), Vector3(-0.085 + i * 0.022, 0.0016, 0))
			HospitalSurgery.bar(root, [Vector3(0.058, 0.0025, 0), Vector3(0.075, 0.006, 0), Vector3(0.082, 0.016, 0), Vector3(0.083, 0.04, 0)], 0.0045, HospitalSurgery.STEEL)
			HospitalSurgery.add(root, Blocks.rounded_mesh(Vector3(0.004, 0.034, 0.034), 0.0018, HospitalSurgery.STEEL), Vector3(0.084, 0.046, 0))
			HospitalSurgery.add(root, Blocks.rounded_mesh(Vector3(0.018, 0.004, 0.034), 0.0018, HospitalSurgery.STEEL), Vector3(0.091, 0.062, 0))
		"towel_clip", "needle_holder", "clamp", "scissors":
			_ringed(root, id)
		"mallet":
			HospitalSurgery.bar(root, [Vector3(-0.1, 0.014, 0), Vector3(-0.02, 0.014, 0)], 0.009, HospitalSurgery.WOOD, 12)
			HospitalSurgery.bar(root, [Vector3(-0.02, 0.014, 0), Vector3(0.07, 0.014, 0)], 0.0055, HospitalSurgery.STEEL, 10)
			HospitalSurgery.add(root, Blocks.cylinder_mesh(Vector3(0.034, 0.062, 0.034), HospitalSurgery.STEEL), Vector3(0.082, 0.017, 0), Vector3(PI / 2, 0, 0))
			for side: float in [-1.0, 1.0]:
				HospitalSurgery.add(root, Blocks.cylinder_mesh(Vector3(0.037, 0.008, 0.037), HospitalSurgery.BRASS), Vector3(0.082, 0.0185, side * 0.031), Vector3(PI / 2, 0, 0))
		"forceps":
			for side: float in [-1.0, 1.0]:
				HospitalSurgery.bar(root, [Vector3(-0.095, 0.004, 0), Vector3(-0.05, 0.004, side * 0.007), Vector3(0.02, 0.004, side * 0.0085), Vector3(0.095, 0.004, side * 0.0022)], 0.0028, HospitalSurgery.STEEL)
				for i: int in 5:
					HospitalSurgery.add(root, Blocks.box_mesh(Vector3(0.0016, 0.0062, 0.003), HospitalSurgery.STEEL_DARK), Vector3(-0.03 + i * 0.006, 0.0045, side * 0.0092))
			HospitalSurgery.add(root, Blocks.rounded_mesh(Vector3(0.016, 0.007, 0.007), 0.002, HospitalSurgery.STEEL), Vector3(-0.092, 0.004, 0))
		"mirror":
			HospitalSurgery.bar(root, [Vector3(-0.1, 0.005, 0), Vector3(-0.03, 0.005, 0)], 0.0045, HospitalSurgery.STEEL_DARK, 10)
			HospitalSurgery.bar(root, [Vector3(-0.03, 0.005, 0), Vector3(0.07, 0.005, 0), Vector3(0.084, 0.012, 0)], 0.0018, HospitalSurgery.STEEL)
			HospitalSurgery.add(root, Blocks.cylinder_mesh(Vector3(0.03, 0.003, 0.03), HospitalSurgery.STEEL_DARK), Vector3(0.094, 0.017, 0), Vector3(0, 0, 0.5))
			HospitalSurgery.add(root, Blocks.cylinder_mesh(Vector3(0.026, 0.0034, 0.026), "#dfe9ee r0.03 m0.95"), Vector3(0.0938, 0.0174, 0), Vector3(0, 0, 0.5))
		"spoon":
			HospitalSurgery.cut(root, [Vector2(-0.1, -0.009), Vector2(-0.095, -0.011), Vector2(-0.06, -0.006), Vector2(0.045, -0.0035), Vector2(0.045, 0.0035), Vector2(-0.06, 0.006), Vector2(-0.095, 0.011), Vector2(-0.1, 0.009)], 0.0025, HospitalSurgery.STEEL, Vector3(0, 0.006, 0), Vector3(PI / 2, 0, 0))
			HospitalSurgery.add(root, Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.4, 0.05), Vector2(0.8, 0.3), Vector2(1.0, 0.62), Vector2(0.94, 0.62), Vector2(0.72, 0.36), Vector2(0.35, 0.14), Vector2(0, 0.1)]), Blocks.material(HospitalSurgery.STEEL), 28), Vector3(0.071, 0, 0)).scale = Vector3(0.031, 0.013, 0.0215)
		"fork":
			for side: float in [-1.0, 1.0]:
				HospitalSurgery.bar(root, [Vector3(-0.015, 0.005, 0), Vector3(-0.004, 0.005, side * 0.008), Vector3(0.008, 0.005, side * 0.011), Vector3(0.09, 0.005, side * 0.011)], 0.0042, HospitalSurgery.STEEL, 6)
			HospitalSurgery.bar(root, [Vector3(-0.07, 0.005, 0), Vector3(-0.012, 0.005, 0)], 0.0042, HospitalSurgery.STEEL)
			HospitalSurgery.add(root, Shapes.sphere(Vector3.ONE * 0.013, Blocks.material(HospitalSurgery.STEEL), 12), Vector3(-0.073, 0.0065, 0))
		"funnel":
			HospitalSurgery.add(root, Shapes.lathe(PackedVector2Array([Vector2(0.046, 0), Vector2(0.049, 0.003), Vector2(0.046, 0.006), Vector2(0.01, 0.05), Vector2(0.0065, 0.09)]), Blocks.material(HospitalSurgery.ENAMEL), 28))
			HospitalSurgery.add(root, Shapes.lathe(PackedVector2Array([Vector2(0.0495, 0), Vector2(0.0505, 0.003), Vector2(0.0495, 0.006)]), Blocks.material(HospitalSurgery.COBALT), 28))
		"kidney":
			for layer: Array in [[1.0, 0.0, HospitalSurgery.ENAMEL], [1.08, 0.008, HospitalSurgery.ENAMEL], [1.14, 0.016, HospitalSurgery.ENAMEL], [1.2, 0.022, HospitalSurgery.COBALT], [1.1, 0.0235, "#d9d5c6 r0.3"]]:
				HospitalSurgery.cut(root, _bean(0.075 * float(layer[0]), 0.034 * float(layer[0])), 0.008 if layer[2] != HospitalSurgery.COBALT else 0.003, layer[2], Vector3(0, float(layer[1]) + 0.004, 0), Vector3(PI / 2, 0, 0))
		"hammer":
			HospitalSurgery.bar(root, [Vector3(-0.1, 0.008, 0), Vector3(0.08, 0.008, 0)], 0.0034, HospitalSurgery.STEEL)
			HospitalSurgery.bar(root, [Vector3(-0.1, 0.008, 0), Vector3(-0.04, 0.008, 0)], 0.006, HospitalSurgery.RUBBER, 10)
			HospitalSurgery.cut(root, [Vector2(-0.012, -0.022), Vector2(0.012, -0.022), Vector2(0.004, 0.026), Vector2(-0.004, 0.026)], 0.014, "#8a2a1c r0.85", Vector3(0.082, 0.008, 0), Vector3(PI / 2, 0, 0))
		"calipers":
			HospitalSurgery.add(root, Blocks.cylinder_mesh(Vector3(0.016, 0.007, 0.016), HospitalSurgery.BRASS), Vector3(-0.08, 0.005, 0))
			for side: float in [-1.0, 1.0]:
				HospitalSurgery.bar(root, [Vector3(-0.08, 0.004, 0), Vector3(-0.045, 0.004, side * 0.034), Vector3(0.0, 0.004, side * 0.046), Vector3(0.05, 0.004, side * 0.036), Vector3(0.08, 0.004, side * 0.012)], 0.0032, HospitalSurgery.STEEL)
			HospitalSurgery.cut(root, [Vector2(-0.003, -0.035), Vector2(0.003, -0.035), Vector2(0.004, 0.052), Vector2(-0.004, 0.052)], 0.002, HospitalSurgery.BRASS, Vector3(-0.01, 0.0075, 0), Vector3(PI / 2, 0, 0))
		"shoehorn":
			HospitalSurgery.cut(root, [Vector2(-0.095, -0.006), Vector2(0.0, -0.01), Vector2(0.06, -0.022), Vector2(0.092, -0.018), Vector2(0.1, 0.0), Vector2(0.092, 0.018), Vector2(0.06, 0.022), Vector2(0.0, 0.01), Vector2(-0.095, 0.006), Vector2(-0.103, 0)], 0.003, "#d8c49a r0.35", Vector3(0, 0.0025, 0), Vector3(PI / 2, 0, 0))
			HospitalSurgery.add(root, Blocks.cylinder_mesh(Vector3(0.006, 0.0036, 0.006), HospitalSurgery.RUBBER), Vector3(-0.09, 0.0025, 0))
		"syringe":
			HospitalSurgery.add(root, Shapes.sphere(Vector3(0.062, 0.05, 0.05), Blocks.material(HospitalSurgery.LEATHER), 20), Vector3(-0.045, 0.025, 0))
			HospitalSurgery.bar(root, [Vector3(-0.02, 0.025, 0), Vector3(0.0, 0.025, 0)], 0.008, HospitalSurgery.ENAMEL, 12)
			HospitalSurgery.bar(root, [Vector3(0.0, 0.025, 0), Vector3(0.04, 0.025, 0)], 0.0035, HospitalSurgery.ENAMEL, 10)
		"corkscrew":
			HospitalSurgery.bar(root, [Vector3(-0.045, 0.012, -0.036), Vector3(-0.045, 0.012, 0.036)], 0.01, HospitalSurgery.WOOD_DARK, 12)
			var twist: Array[Vector3] = []
			for i: int in 41:
				twist.append(Vector3(0.01 + i * 0.0016, 0.012 + sin(i * 0.78) * 0.005, cos(i * 0.78) * 0.005))
			HospitalSurgery.bar(root, [Vector3(-0.045, 0.012, 0), Vector3(0.008, 0.012, 0)], 0.003, HospitalSurgery.STEEL)
			HospitalSurgery.bar(root, twist, 0.0017, HospitalSurgery.STEEL, 6)
		"candle":
			for i: int in 6:
				HospitalSurgery.bar(root, [Vector3(-0.05 + i * 0.014, 0.004, 0), Vector3(-0.036 + i * 0.014, 0.004, 0)], 0.0036, HospitalSurgery.COBALT if i % 2 == 0 else HospitalSurgery.LINEN, 10)
			HospitalSurgery.bar(root, [Vector3(0.034, 0.004, 0), Vector3(0.042, 0.005, 0.001)], 0.0008, HospitalSurgery.RUBBER, 5)
	HospitalSurgery.weld(root)
	return root


## Scissors and their cousins: two rings, two shanks, a rivet and jaws.
static func _ringed(root: Node3D, id: String) -> void:
	for side: float in [-1.0, 1.0]:
		var ring := Node3D.new()
		ring.position = Vector3(-0.083, 0.004, side * 0.0165)
		ring.rotation.x = PI / 2.0
		root.add_child(ring)
		HospitalSurgery.bar(ring, HospitalSurgery.hoop(0.0125 if id != "scissors" else 0.015, 20, 0.0, 0.85), 0.0027, HospitalSurgery.STEEL)
		HospitalSurgery.bar(root, [Vector3(-0.07, 0.004, side * 0.014), Vector3(-0.04, 0.004, side * 0.009), Vector3(0.018, 0.004, -side * 0.001)], 0.0032, HospitalSurgery.STEEL)
		match id:
			"towel_clip":
				HospitalSurgery.bar(root, [Vector3(0.018, 0.004, -side * 0.001), Vector3(0.04, 0.004, -side * 0.017), Vector3(0.062, 0.004, -side * 0.018), Vector3(0.079, 0.004, -side * 0.009), Vector3(0.084, 0.004, -side * 0.001)], 0.0026, HospitalSurgery.STEEL)
			"needle_holder":
				HospitalSurgery.cut(root, [Vector2(0.018, -side * 0.0005), Vector2(0.02, -side * 0.006), Vector2(0.05, -side * 0.0045), Vector2(0.056, -side * 0.0006)], 0.006, HospitalSurgery.STEEL, Vector3(0, 0.004, 0), Vector3(PI / 2, 0, 0))
				HospitalSurgery.add(root, Blocks.box_mesh(Vector3(0.028, 0.0064, 0.003), HospitalSurgery.BRASS), Vector3(0.037, 0.004, side * 0.0016))
			"clamp":
				HospitalSurgery.bar(root, [Vector3(0.018, 0.004, -side * 0.001), Vector3(0.05, 0.004, -side * 0.0036), Vector3(0.094, 0.004, -side * 0.0012)], 0.0022, HospitalSurgery.STEEL)
			"scissors": # Bent, with one flat, blunt tip.
				HospitalSurgery.cut(root, [Vector2(0.014, -side * 0.0005), Vector2(0.02, -side * 0.0085), Vector2(0.07, -side * 0.0075), Vector2(0.09, -side * 0.001)], 0.0026, HospitalSurgery.STEEL, Vector3(0, 0.004 + side * 0.0013, 0), Vector3(PI / 2, 0, 0))
	HospitalSurgery.add(root, Blocks.cylinder_mesh(Vector3(0.009, 0.0095, 0.009), HospitalSurgery.BRASS if id == "needle_holder" else HospitalSurgery.STEEL_DARK), Vector3(0.016, 0.005, 0))
	if id == "scissors":
		HospitalSurgery.add(root, Shapes.sphere(Vector3(0.022, 0.005, 0.012), Blocks.material(HospitalSurgery.STEEL), 14), Vector3(0.093, 0.0035, 0.002))
	else:
		HospitalSurgery.add(root, Blocks.box_mesh(Vector3(0.006, 0.005, 0.021), HospitalSurgery.STEEL_DARK), Vector3(-0.058, 0.004, 0))


static func _bean(long: float, wide: float) -> Array[Vector2]:
	var outline: Array[Vector2] = []
	for i: int in 28:
		var angle := TAU * i / 28.0
		var dent := maxf(0.0, -sin(angle)) ** 3 * wide * 0.75 * maxf(0.0, 1.0 - absf(cos(angle)) * 1.4)
		outline.append(Vector2(cos(angle) * long, sin(angle) * wide + dent - cos(angle) ** 2 * wide * 0.25))
	return outline
