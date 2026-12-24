class_name MobyWorksThings
## Things from the Pequod's deck that can be carried off.

const WAX := "#e2d8bd r0.38"
const IRON := "#2b2c2d r0.5 m0.65"
const EDGE := "#8d9092 r0.3 m0.8"
const ASH := "#8a7350 r0.8"
const HEMP := "#8f7a55 r0.95"
const FRITTER := "#4b2f18 r0.6"


## Makes one by its name, as racks and other things ask for them.
static func make(id: String) -> Held:
	match id:
		"harpoon":
			return _long(&"harpoon", "Harpoon", harpoon_mesh(), 2.3)
		"lance":
			return _long(&"lance", "Lance", lance_mesh(), 2.5)
		"musket":
			return _musket()
		"belaying_pin":
			return _pin()
		"bible_leaves":
			return _armful(&"bible_leaves", "Bible leaves", leaves_mesh())
		"shavings":
			return _fuel("Shavings and kindling", 0.4, shavings_mesh())
		"cordwood":
			return _fuel("Cordwood", 0.5, wood_mesh())
		"fritters":
			return _fuel("Fritters", 0.65, fritters_mesh())
	return null


static func _long(id: StringName, title: String, mesh: Mesh, length: float) -> Held:
	var held := Held.new(id, title, Vector3(0.07, 0.06, length))
	held.pose = Transform3D(Basis.from_euler(Vector3(deg_to_rad(5), deg_to_rad(5), 0)), Vector3(0.27, -0.2, -0.75))
	held.mass = 3.0
	_show(held, mesh, 0.03)
	held.verb = "Dart"
	held.on_use = func(_player: Player) -> void:
		if held.data.get("busy", false):
			return
		held.data["busy"] = true
		Sounds.play(held, "moby_works_slice", Vector3.ZERO, -10.0, 1.5)
		var arm := held.get_child(0) as Node3D
		var throw := held.create_tween()
		throw.tween_property(arm, "position:z", 0.35, 0.22).set_trans(Tween.TRANS_SINE)
		throw.tween_property(arm, "position:z", -0.75, 0.1).set_trans(Tween.TRANS_EXPO)
		throw.tween_property(arm, "position:z", 0.0, 0.45).set_trans(Tween.TRANS_SINE)
		throw.tween_callback(func() -> void: held.data["busy"] = false)
		if not held.data.get("said", false):
			held.data["said"] = true
			Captions.say(held, "Good arm. Nothing here to dart at but New York.")
	return held


static func _musket() -> Held:
	var held := Held.new(&"musket", "Musket", Vector3(0.07, 0.15, 1.3))
	held.pose = Transform3D(Basis.from_euler(Vector3(deg_to_rad(3), deg_to_rad(4), 0)), Vector3(0.2, -0.24, -0.5))
	held.mass = 4.0
	_show(held, musket_mesh(), 0.09)
	held.verb = "Pull the trigger"
	held.on_use = func(_player: Player) -> void:
		Sounds.play(held, "moby_works_lock", Vector3.ZERO, -4.0)
		Captions.say(held, "Click. Somebody has drawn the charge, and thought about it first.")
	return held


static func _pin() -> Held:
	var held := Held.new(&"belaying_pin", "Belaying pin", Vector3(0.05, 0.05, 0.4))
	_show(held, pin_mesh(), 0.025)
	held.pose = Transform3D(Basis.from_euler(Vector3(0.5, 0.3, 0)), Vector3(0.2, -0.22, -0.45))
	return held


static func _armful(id: StringName, title: String, mesh: Mesh) -> Held:
	var held := Held.new(id, title, Vector3(0.4, 0.18, 0.3))
	held.pose = Transform3D(Basis.from_euler(Vector3(0.12, 0.1, 0)), Vector3(0.02, -0.42, -0.52))
	held.mass = 2.0
	_show(held, mesh, 0.0)
	return held


static func _fuel(title: String, worth: float, mesh: Mesh) -> Held:
	var held := _armful(&"try_fuel", title, mesh)
	held.data["worth"] = worth
	return held


static func _show(held: Held, mesh: Mesh, lift: float) -> void:
	var arm := Node3D.new()
	held.add_child(arm)
	var look := MeshInstance3D.new()
	look.mesh = mesh
	look.position.y = lift
	look.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	arm.add_child(look)


# --- Meshes. Long things point along -Z with their middle at the origin.

static func harpoon_mesh() -> ArrayMesh:
	var mold := MobyWorksMold.new()
	mold.rod(0.019, 1.45, Vector3(0, 0, 0.42), ASH, Vector3(90, 0, 0), 8)
	mold.lathe([Vector2(0.0, 0), Vector2(0.023, 0), Vector2(0.021, 0.16), Vector2(0.009, 0.24), Vector2(0.0075, 0.8), Vector2(0, 0.8)], Vector3(0, 0, -0.26), IRON, Vector3(-90, 0, 0), 8)
	# Two flues, and the shank between them.
	mold.prism([Vector2(0, 0.13), Vector2(0.052, -0.01), Vector2(0.045, -0.035), Vector2(0.008, 0.005), Vector2(-0.008, 0.005), Vector2(-0.045, -0.035), Vector2(-0.052, -0.01)], 0.007, Vector3(0, 0, -1.05), EDGE, Vector3(-90, 0, 0))
	# The strap of tow-line, seized to the pole.
	for at: float in [-0.2, -0.02, 0.28]:
		mold.rod(0.026, 0.045, Vector3(0, 0, at), HEMP, Vector3(90, 0, 0), 8)
	var line: Array[Vector3] = []
	for i: int in 13:
		line.append(Vector3(0.022 + 0.006 * sin(i), -0.012 - 0.018 * absf(sin(i * 0.5)), -0.2 + i * 0.075))
	mold.tube(line, 0.008, HEMP, 5)
	return mold.mesh()


static func lance_mesh() -> ArrayMesh:
	var mold := MobyWorksMold.new()
	mold.rod(0.017, 1.4, Vector3(0, 0, 0.55), ASH, Vector3(90, 0, 0), 8)
	mold.lathe([Vector2(0.0, 0), Vector2(0.021, 0), Vector2(0.019, 0.14), Vector2(0.008, 0.2), Vector2(0.007, 1.05), Vector2(0, 1.05)], Vector3(0, 0, -0.1), IRON, Vector3(-90, 0, 0), 8)
	var leaf: Array[Vector2] = []
	for i: int in 12:
		var angle := TAU * i / 12.0
		leaf.append(Vector2(sin(angle) * 0.026, cos(angle) * 0.07))
	mold.prism(leaf, 0.006, Vector3(0, 0, -1.18), EDGE, Vector3(-90, 0, 0))
	return mold.mesh()


static func pin_mesh() -> ArrayMesh:
	var mold := MobyWorksMold.new()
	mold.lathe([Vector2(0, -0.2), Vector2(0.012, -0.2), Vector2(0.0145, -0.02), Vector2(0.0145, 0.0), Vector2(0.024, 0.012), Vector2(0.022, 0.07), Vector2(0.018, 0.12), Vector2(0.025, 0.17), Vector2(0.018, 0.195), Vector2(0, 0.2)], Vector3.ZERO, "#5a4329 r0.6", Vector3(90, 0, 0), 12)
	return mold.mesh()


static func musket_mesh() -> ArrayMesh:
	const STOCK := "#4b2d1a r0.45"
	const BRASS := "#8f6f38 r0.4 m0.85"
	var mold := MobyWorksMold.new()
	mold.prism([Vector2(-0.66, -0.075), Vector2(-0.655, 0.035), Vector2(-0.36, 0.022), Vector2(-0.27, 0.0), Vector2(-0.16, 0.02), Vector2(0.55, 0.015), Vector2(0.55, -0.012), Vector2(-0.12, -0.03), Vector2(-0.27, -0.045), Vector2(-0.38, -0.045)], 0.036, Vector3.ZERO, STOCK, Vector3(0, 90, 0))
	mold.rod(0.0125, 0.86, Vector3(0, 0.024, -0.27), IRON, Vector3(90, 0, 0), 10)
	mold.rod(0.004, 0.72, Vector3(0, -0.016, -0.34), IRON, Vector3(90, 0, 0), 6)
	for at: float in [-0.52, -0.25]:
		mold.rod(0.021, 0.022, Vector3(0, 0.01, at), BRASS, Vector3(90, 0, 0), 10)
	# Lock, cock, frizzen and guard.
	mold.box(Vector3(0.006, 0.03, 0.12), Vector3(0.02, 0.004, 0.17), IRON)
	mold.box(Vector3(0.008, 0.05, 0.014), Vector3(0.024, 0.035, 0.2), IRON, Vector3(24, 0, 0))
	mold.box(Vector3(0.012, 0.012, 0.03), Vector3(0.024, 0.055, 0.195), "#5c5a52 r0.7")
	mold.box(Vector3(0.012, 0.035, 0.006), Vector3(0.024, 0.034, 0.135), IRON, Vector3(-14, 0, 0))
	mold.tube([Vector3(0, -0.035, 0.12), Vector3(0, -0.066, 0.15), Vector3(0, -0.068, 0.2), Vector3(0, -0.046, 0.24)], 0.0035, BRASS, 6)
	mold.box(Vector3(0.004, 0.022, 0.005), Vector3(0, -0.046, 0.185), IRON)
	mold.box(Vector3(0.037, 0.1, 0.006), Vector3(0, -0.02, 0.662), BRASS)
	# "that one with the studded stock"
	for i: int in 9:
		for side: float in [-1.0, 1.0]:
			mold.ball(Vector3(0.004, 0.008, 0.008), Vector3(0.018 * side, -0.02 + 0.026 * sin(i * TAU / 9.0), 0.54 + 0.05 * cos(i * TAU / 9.0)), BRASS, Vector3.ZERO, 6)
	return mold.mesh()


## A sheet of blubber minced to the thickness of a page.
static func leaf_mesh(material: String) -> ArrayMesh:
	var mold := MobyWorksMold.new()
	mold.rounded(Vector3(0.24, 0.012, 0.15), 0.005, Vector3.ZERO, material)
	return mold.mesh()


static func leaves_mesh() -> ArrayMesh:
	var mold := MobyWorksMold.new()
	for i: int in 13:
		mold.rounded(Vector3(0.36, 0.0095, 0.22), 0.004, Vector3(0.012 * sin(i * 2.3), 0.008 + i * 0.0115, 0.01 * cos(i * 1.7)), WAX if i % 4 != 2 else "#d6c6a2 r0.4", Vector3(3.0 * sin(i * 1.3), 5.0 * sin(i * 3.1), 2.0 * cos(i)))
	return mold.mesh()


static func wood_mesh() -> ArrayMesh:
	var mold := MobyWorksMold.new()
	for i: int in 5:
		mold.rod(0.035, 0.4, Vector3(-0.1 + (i % 3) * 0.085, 0.04 + 0.062 * (i / 3), 0.012 * sin(i * 2.0)), "moby_beam_loose", Vector3(8.0 * sin(i * 1.7), 90 + 6.0 * sin(i * 3.0), 90), 6)
	return mold.mesh()


static func shavings_mesh() -> ArrayMesh:
	var mold := MobyWorksMold.new()
	mold.rod(0.02, 0.36, Vector3(0.05, 0.03, 0.03), "moby_beam_loose", Vector3(0, 0, 80), 6)
	mold.rod(0.018, 0.33, Vector3(-0.03, 0.04, -0.04), "moby_beam_loose", Vector3(0, 30, 95), 6)
	for i: int in 16:
		var curl: Array[Vector3] = []
		var middle := Vector3(0.14 * sin(i * 2.4), 0.07 + 0.03 * sin(i * 1.1), 0.1 * cos(i * 2.4))
		for step: int in 7:
			curl.append(middle + Vector3(0.022 * cos(step * 1.1), 0.022 * sin(step * 1.1), step * 0.008 - 0.024).rotated(Vector3.UP, i))
		mold.tube(curl, 0.005, "#b39a70 r0.8", 4)
	return mold.mesh()


static func fritters_mesh() -> ArrayMesh:
	var mold := MobyWorksMold.new()
	for i: int in 22:
		var angle := i * 2.4
		var out := 0.15 * sqrt(i / 22.0)
		mold.rounded(Vector3(0.1, 0.014, 0.07), 0.006, Vector3(sin(angle) * out, 0.03 + 0.09 * (1.0 - out * 5.0) + 0.012 * (i % 3), cos(angle) * out * 0.8), FRITTER if i % 3 else "#6b4521 r0.55", Vector3(35.0 * sin(i * 1.9), 50.0 * i, 30.0 * cos(i * 1.3)))
	return mold.mesh()
