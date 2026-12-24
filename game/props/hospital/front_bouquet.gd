class_name HospitalFrontBouquet
## Cut flowers from the counter in the lobby. A bouquet is a `Held` with the id
## "hospital_front_bouquet", and its `data` is
##   {"stems": ["rose", ...], "ribbon": 0 to 3, "card": {"to": "moss", "design": 0, "words": 1}}
## with -1 for no ribbon and {} for no card. `make(data)` builds one again.

const ID := "hospital_front_bouquet"
const MOST := 12
const KINDS: Dictionary[String, Dictionary] = {
	"rose": {"title": "rose", "smell": "Roses, and a little cold water."},
	"delphinium": {"title": "delphinium", "smell": "Hardly anything. They do it all with the blue."},
	"daisy": {"title": "daisy", "smell": "Grass, faintly, and a long way off."},
	"tulip": {"title": "tulip", "smell": "Wax and pepper. A clean sort of smell."},
	"carnation": {"title": "carnation", "smell": "Cloves."},
	"fern": {"title": "fern", "smell": "The inside of a wood."},
}
const RIBBONS: Array[String] = ["#17307f r0.4", "#5a1a14 r0.4", "#e9e0c8 r0.4", "#b58a3e r0.4"]
const RIBBON_NAMES: Array[String] = ["cobalt", "oxblood", "cream", "gold"]
const STEM := "#3f6a35 r0.7"
const LEAF := "#4a7a3c r0.7"

static var _stems: Dictionary[String, Mesh] = {}


## One cut flower, standing on the end of its stem, about 0.36 m tall.
static func stem(kind: String) -> Mesh:
	if not _stems.has(kind):
		_stems[kind] = _grow(kind)
	return _stems[kind]


static func make(about: Dictionary) -> Held:
	var held := Held.new(ID, "Bouquet", Vector3(0.16, 0.12, 0.4))
	held.data = {"stems": (about.get("stems", []) as Array).duplicate(), "ribbon": int(about.get("ribbon", -1)), "card": (about.get("card", {}) as Dictionary).duplicate()}
	held.verb = "Smell"
	held.mass = 0.2
	held.pose = Transform3D(Basis.from_euler(Vector3(-0.25, 0.3, -0.12)), Vector3(0.2, -0.46, -0.5))
	held.on_use = func(player: Player) -> void:
		var stems: Array = held.data.stems
		if not stems.is_empty():
			Captions.say(player, KINDS[stems.pick_random()].smell)
			Sounds.play(player, "greenhouse_leaves", Vector3(0, 1.4, -0.3), -18.0, 1.2)
	refresh(held)
	return held


## Shows a bouquet's stems, ribbon and card as its data has them.
static func refresh(held: Held) -> void:
	for old: Node in held.get_children():
		held.remove_child(old)
		old.queue_free()
	var count := (held.data.stems as Array).size()
	held.title = "Bouquet" if count > 1 else "A " + String(KINDS[held.data.stems[0]].title) if count == 1 else "Bouquet"
	arrange(held.data.stems, held)
	var made := BowlingAssembly.new()
	var ribbon := int(held.data.ribbon)
	if ribbon >= 0:
		made.lathe([Vector2(0.022, 0.03), Vector2(0.03, 0.13), Vector2(0.075, 0.25), Vector2(0.0755, 0.251), Vector2(0.031, 0.13), Vector2(0.023, 0.03)], Vector3.ZERO, HospitalFront.PAPER, Vector3.ZERO, 14)
		made.lathe([Vector2(0.028, 0), Vector2(0.0335, 0.004), Vector2(0.0345, 0.02), Vector2(0.03, 0.024)], Vector3(0, 0.115, 0), RIBBONS[ribbon], Vector3.ZERO, 16)
		for side: float in [-1.0, 1.0]:
			made.tube([Vector3(0, 0.127, 0.034), Vector3(side * 0.03, 0.145, 0.045), Vector3(side * 0.045, 0.13, 0.045), Vector3(side * 0.028, 0.118, 0.042), Vector3(0, 0.127, 0.036)], 0.0035, RIBBONS[ribbon], 6)
			made.tube([Vector3(0, 0.127, 0.036), Vector3(side * 0.018, 0.09, 0.046), Vector3(side * 0.024, 0.055, 0.04)], 0.003, RIBBONS[ribbon], 6)
	if not (held.data.card as Dictionary).is_empty():
		var design: Dictionary = HospitalFront.data().cards[int(held.data.card.design)]
		made.rounded(Vector3(0.05, 0.07, 0.002), 0.0008, Vector3(0.03, 0.27, 0.075), HospitalFront.PAPER, Vector3(-12, 10, -8))
		made.rounded(Vector3(0.04, 0.02, 0.002), 0.0008, Vector3(0.031, 0.275, 0.0765), String(design.color) + " r0.8", Vector3(-12, 10, -8))
	if ribbon >= 0 or not (held.data.card as Dictionary).is_empty():
		HospitalFront.still(held, made)
	Blocks.light_from_probes(held)


## Stands stems together, spreading from `neck` meters up.
static func arrange(stems: Array, parent: Node3D, spread := 0.3, from := Vector3.ZERO) -> void:
	for i: int in stems.size():
		var node := MeshInstance3D.new()
		node.mesh = stem(stems[i])
		var heading := i * 2.4
		var lean := spread * sqrt(i / float(MOST)) * 1.25
		node.basis = Basis(Vector3(cos(heading), 0, -sin(heading)), lean) * Basis(Vector3.UP, i * 1.7)
		node.position = from + Vector3(sin(heading), 0, cos(heading)) * -0.012 * minf(i, 1) + Vector3(0, -0.012 * (i % 3), 0)
		node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		node.visibility_range_end = 18.0
		parent.add_child(node)


## Put into words: "3 roses, a fern".
static func describe(stems: Array) -> String:
	var counts: Dictionary[String, int] = {}
	for kind: String in stems:
		counts[kind] = counts.get(kind, 0) + 1
	var parts := PackedStringArray()
	for kind: String in counts:
		var name: String = KINDS[kind].title
		parts.append("%d %s" % [counts[kind], (name.trim_suffix("y") + "ies" if name.ends_with("y") else name + "s")] if counts[kind] > 1 else "a " + name)
	return ", ".join(parts)


static func _grow(kind: String) -> Mesh:
	var made := BowlingAssembly.new()
	match kind:
		"fern":
			made.tube([Vector3.ZERO, Vector3(0.004, 0.16, 0), Vector3(0.02, 0.3, 0.01), Vector3(0.05, 0.38, 0.02)], 0.0018, STEM, 5)
			for i: int in 9:
				var t := i / 8.0
				var at := Vector3(0.004 + 0.04 * t * t, 0.15 + 0.22 * t, 0.018 * t)
				for side: float in [-1.0, 1.0]:
					var long := 0.052 * sin(PI * (0.25 + 0.7 * t))
					made.ball(Vector3(long * 2.0, 0.003, 0.014), at + Vector3(0, 0.004, side * long * 0.85), LEAF, Vector3(0, side * 62.0, 14), 7)
			return made.build()
		_:
			made.tube([Vector3.ZERO, Vector3(0.002, 0.15, 0.001), Vector3(0, 0.3, 0)], 0.0022, STEM, 5)
	for leaf: int in (2 if kind != "carnation" else 3):
		var turn := leaf * 170.0 + 20.0
		var wide := 0.02 if kind != "tulip" else 0.026
		var long := 0.075 if kind != "tulip" else 0.15
		var way := Vector3(sin(deg_to_rad(turn)), 0, cos(deg_to_rad(turn)))
		made.ball(Vector3(wide, long, 0.0025), Vector3(0, 0.13 + leaf * 0.045 + long * 0.1, 0) + way * long * 0.22, LEAF, Vector3(28, turn, 0), 7)
	var top := Vector3(0, 0.3, 0)
	match kind:
		"rose":
			made.ball(Vector3(0.024, 0.03, 0.024), top + Vector3(0, 0.016, 0), "#5e1014 r0.7", Vector3.ZERO, 9)
			for ring: int in 2:
				for i: int in 5:
					var turn := i * 72.0 + ring * 36.0
					var way := Vector3(sin(deg_to_rad(turn)), 0, cos(deg_to_rad(turn)))
					made.ball(Vector3(0.036 + ring * 0.008, 0.036, 0.009), top + way * (0.012 + ring * 0.011) + Vector3(0, 0.017 - ring * 0.005, 0), ["#7c161b r0.7", "#93202a r0.7"][ring], Vector3(8 + ring * 26, turn, 0), 8)
		"tulip":
			for i: int in 6:
				var turn := i * 60.0
				var way := Vector3(sin(deg_to_rad(turn)), 0, cos(deg_to_rad(turn)))
				made.ball(Vector3(0.03, 0.058, 0.01), top + way * (0.013 if i % 2 else 0.016) + Vector3(0, 0.026, 0), ["#e9b83a r0.6", "#f0c860 r0.6"][i % 2], Vector3(-3, turn, 0), 8)
		"daisy":
			made.ball(Vector3(0.02, 0.012, 0.02), top + Vector3(0, 0.004, 0), "#e2a92c r0.9", Vector3.ZERO, 9)
			for i: int in 11:
				var turn := i * 360.0 / 11.0
				var way := Vector3(sin(deg_to_rad(turn)), 0, cos(deg_to_rad(turn)))
				made.ball(Vector3(0.012, 0.0025, 0.036), top + way * 0.024 + Vector3(0, 0.003, 0), "#f4f1e6 r0.8", Vector3(-12, turn, 0), 6)
		"carnation":
			for ring: int in 3:
				for i: int in 7 - ring * 2:
					var turn := i * 360.0 / (7 - ring * 2) + ring * 25.0
					var way := Vector3(sin(deg_to_rad(turn)), 0, cos(deg_to_rad(turn)))
					made.ball(Vector3(0.026, 0.006, 0.024), top + way * (0.019 - ring * 0.006) + Vector3(0, 0.004 + ring * 0.009, 0), ["#d98488 r0.9", "#e39a9b r0.9", "#edb4b0 r0.9"][ring], Vector3(-34 - ring * 14, turn, i * 9.0), 6)
			made.cylinder(0.007, 0.022, top - Vector3(0, 0.008, 0), LEAF, Vector3.ZERO, 8)
		"delphinium":
			for i: int in 13:
				var turn := i * 137.5
				var way := Vector3(sin(deg_to_rad(turn)), 0, cos(deg_to_rad(turn)))
				var size := 0.03 * (1.0 - i * 0.045)
				var at := Vector3(0, 0.2 + i * 0.0145, 0) + way * (0.021 - i * 0.0009)
				made.ball(Vector3(size, size, 0.008), at, ["#2748b8 r0.7", "#3a5fd0 r0.7", "#1c349c r0.7"][i % 3], Vector3(-22, turn, 0), 7)
				if i % 2 == 0:
					made.ball(Vector3.ONE * 0.007, at + way * 0.004, "#eef0fa r0.8", Vector3.ZERO, 6)
			made.tube([top, top + Vector3(0, 0.09, 0)], 0.0018, STEM, 5)
	return made.build()
