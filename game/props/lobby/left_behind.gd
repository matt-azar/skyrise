class_name LeftBehind
extends Prop
## Something from another floor that somebody left in the lobby or on the mezzanine.
## Nothing says where it comes from. It can be carried off, and lies here again next time.

## Which one: a key in LOOKS.
@export var thing := "shell"

const MODELS := "res://art/models/"

## The title, the size, the weight in kilos and, if it does something, what F does.
const LOOKS: Dictionary[String, Array] = {
	"shoes": ["Pair of shoes", Vector3(0.24, 0.11, 0.3), 1.1],
	"trumpet": ["Trumpet", Vector3(0.18, 0.13, 0.56), 1.0, "Play"],
	"harpoon": ["Harpoon", Vector3(0.12, 2.16, 0.06), 3.4],
	"dagger": ["Letter opener", Vector3(0.09, 0.025, 0.36), 0.5],
	"chip": ["Chip", Vector3(0.04, 0.005, 0.04), 0.01],
	"shell": ["Shell", Vector3(0.15, 0.06, 0.09), 0.2, "Listen"],
	"trilobite": ["Fossil", Vector3(0.16, 0.06, 0.13), 0.6],
	"seedlings": ["Tray of seedlings", Vector3(0.23, 0.1, 0.23), 0.8],
	"octopus": ["Stuffed octopus", Vector3(0.24, 0.14, 0.24), 0.2],
	"slippers": ["Pair of slippers", Vector3(0.23, 0.09, 0.27), 0.2],
	"lunchbox": ["Lunchbox", Vector3(0.24, 0.22, 0.11), 0.6],
	"weight": ["Brass weight", Vector3(0.06, 0.09, 0.06), 1.0],
	"cloche": ["Silver cover", Vector3(0.31, 0.19, 0.31), 0.7],
	"house": ["Model house", Vector3(0.48, 0.28, 0.17), 0.4],
	"lantern": ["Lantern", Vector3(0.22, 0.36, 0.17), 1.3, "Switch on"],
	# These bring their own.
	"suitcase": [],
	"capsule": [],
	"book": [],
	"film": [],
}

var _held: Held
var _handle: Interactable


func _ready() -> void:
	_held = _make()
	add_child(_held)
	_held.transform = Transform3D.IDENTITY
	Blocks.light_from_probes(_held)
	var called: String = {"book": "book", "film": "film can"}.get(thing, _held.title.to_lower())
	_handle = handle("Pick up " + called, _held.size.max(Vector3.ONE * 0.1), Vector3.UP * _held.size.y / 2.0, _take)


func _take(player: Player) -> void:
	_handle.enabled = false
	var taken := _held
	_held = null
	Hands.of(player).take(taken)


func _make() -> Held:
	match thing:
		"suitcase":
			return AirportCase.new("tan")
		"capsule":
			return Office80Capsule.make()
		"book":
			return LibVolume.make("walden")
		"film":
			return Reels.held("manhatta")
	var about := LOOKS[thing]
	var held := Held.new(StringName(thing), about[0], about[1])
	held.mass = about[2]
	held.verb = about[3] if about.size() > 3 else ""
	match thing:
		"shoes":
			part(BowlingAssembly.model("shoes", "tangerine"), Vector3.ZERO, held)
			held.pose = Transform3D(Basis.from_euler(Vector3(0.5, 2.6, 0)), Vector3(0.18, -0.34, -0.55))
		"trumpet":
			_model("jazz_band_trumpet/trumpet.glb", held, Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(0.0, 0.045, 0.0)))
			held.pose = Transform3D(Basis.from_euler(Vector3(0.1, 2.7, -PI / 2.0)), Vector3(0.22, -0.2, -0.5))
			held.on_use = func(by: Player) -> void: Sounds.play(by, "hotel_note_trumpet", Vector3(0, 1.5, 0), -6.0, 2.0 ** ([-7, -3, 0, 2].pick_random() / 12.0))
		"harpoon":
			_harpoon(held)
			held.pose = Transform3D(Basis.from_euler(Vector3(-1.2, 0.1, 0)), Vector3(0.3, -0.35, 0.35))
		"dagger":
			var blade := _model("ornate_medieval_dagger/ornate_medieval_dagger.gltf", held, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0, 0.0125, -0.095)))
			blade.find_child("*scabbard", true, false).free()
			held.pose = Transform3D(Basis.from_euler(Vector3(0.5, 0.3, 0)), Vector3(0.16, -0.2, -0.45))
		"chip":
			_chip(held)
			held.pose = Transform3D(Basis(Vector3.RIGHT, 1.1), Vector3(0.05, -0.07, -0.22))
		"shell":
			_model("lambis_shell/lambis_shell.gltf", held)
			held.pose = Transform3D(Basis.from_euler(Vector3(0.6, 0.4, 0)), Vector3(0.12, -0.16, -0.36))
			held.on_use = func(by: Player) -> void: Sounds.play(by, "aquarium_shell", Vector3(0.1, 1.6, 0), -6.0)
		"trilobite": # Lying flat, as a weight for papers.
			_model("museum_trilobite/museum_trilobite.gltf", held, Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3(0, 0.03, 0.065)))
			held.pose = Transform3D(Basis(Vector3.RIGHT, 0.8), Vector3(0.1, -0.15, -0.34))
		"seedlings":
			_model("seeding_tray_01/seeding_tray_01.gltf", held)
			part(_sprouts(), Vector3.ZERO, held)
			held.pose = Transform3D(Basis(Vector3.RIGHT, 0.4), Vector3(0.1, -0.32, -0.5))
		"octopus":
			part(Sculpted.mesh("pier_toys", "octopus"), Vector3.ZERO, held)
			held.pose = Transform3D(Basis(Vector3.RIGHT, 0.2), Vector3(0.16, -0.26, -0.48))
		"slippers":
			var pairs := (load(MODELS + "white_room_slippers/white_room_slippers.gltf") as PackedScene).instantiate()
			part((pairs.find_child("Pair", true, false) as MeshInstance3D).mesh, Vector3.ZERO, held)
			pairs.free()
			held.pose = Transform3D(Basis.from_euler(Vector3(0.5, 2.8, 0)), Vector3(0.18, -0.32, -0.55))
		"lunchbox":
			part(SchoolKit.shape("things/things", "Lunchbox"), Vector3.ZERO, held)
			held.pose = Transform3D(Basis.from_euler(Vector3(0.1, 0.5, 0)), Vector3(0.2, -0.4, -0.5))
		"weight":
			_weight(held)
			held.pose = Transform3D(Basis(Vector3.RIGHT, 0.3), Vector3(0.12, -0.2, -0.36))
		"cloche":
			var outline := PackedVector2Array([Vector2(0.15, 0.002), Vector2(0.155, 0.006), Vector2(0.146, 0.02), Vector2(0.138, 0.07), Vector2(0.1, 0.118), Vector2(0.05, 0.14),
				Vector2(0.01, 0.146), Vector2(0.009, 0.158), Vector2(0.018, 0.17), Vector2(0.01, 0.182), Vector2(0, 0.184)])
			part(Shapes.lathe(outline, Blocks.material(RestKitchen.SILVER), 30), Vector3.ZERO, held)
			held.pose = Transform3D(Basis(Vector3.RIGHT, 0.25), Vector3(0.2, -0.36, -0.55))
		"house":
			var models := (load(MODELS + "suburb_things/model.glb") as PackedScene).instantiate()
			part((models.find_child("house_ten", true, false) as MeshInstance3D).mesh, Vector3.ZERO, held)
			models.free()
			# Only a front, held up from behind.
			box(Vector3(0.441, 0.247, 0.045), Vector3(0, 0.1235, 0), "#cfc6b0 r0.85", held)
			held.pose = Transform3D(Basis.from_euler(Vector3(0.35, 0.4, 0)), Vector3(0.14, -0.34, -0.6))
		"lantern":
			_lantern(held)
			held.pose = Transform3D(Basis(Vector3.UP, 0.3), Vector3(0.28, -0.48, -0.6))
	return held


func _model(file: String, parent: Node3D, at := Transform3D.IDENTITY) -> Node3D:
	var made := (load(MODELS + file) as PackedScene).instantiate() as Node3D
	made.transform = at
	parent.add_child(made)
	return made


## One in each cell of the tray, as in the garden upstairs.
func _sprouts() -> Mesh:
	var sprouts := Flora.new(7)
	for i: int in 9:
		var at := Vector3((i % 3 - 1) * 0.0705, 0.052, (floori(i / 3.0) - 1) * 0.0705)
		var top := at + Vector3(sprouts.vary(0, 0.008), sprouts.vary(0.06, 0.015), sprouts.vary(0, 0.008))
		var green := sprouts.shade(Color("6fa04a"))
		sprouts.stem([at, at.lerp(top, 0.5) + Vector3(0.002, 0, 0), top], 0.0016, 0.0012, Color("a9c078"), 4)
		var heading := sprouts.vary(0, 180)
		for pair: int in 2:
			for side: float in [0.0, 180.0]:
				var size := 0.028 - 0.004 * pair
				sprouts.leaf(Flora.aim(top.lerp(at, pair * 0.28), heading + side + pair * 90.0, 28.0), size, size * 0.62, 35.0, green, Color(0, 0, 0, 0), [0.2, 0.9, 1.0, 0.7, 0.1], 10.0, 0.4)
	return sprouts.mesh()


## The irons of the ship, with a coil of line at the neck.
func _harpoon(held: Held) -> void:
	var made := BowlingAssembly.new()
	var iron := "#33363a r0.45 m0.7"
	made.cylinder(0.017, 1.5, Vector3(0, 0.75, 0), "#6b553c r0.85", Vector3.ZERO, 10)
	made.cylinder(0.02, 0.12, Vector3(0, 1.5, 0), iron, Vector3.ZERO, 10)
	made.cylinder(0.007, 0.5, Vector3(0, 1.8, 0), iron, Vector3.ZERO, 8)
	made.prism(PackedVector2Array([Vector2(-0.045, 0), Vector2(-0.009, 0.045), Vector2(0.009, 0.045), Vector2(0.045, 0), Vector2(0.014, 0.1), Vector2(0, 0.14), Vector2(-0.014, 0.1)]), 0.007, Vector3(0, 2.02, 0), iron)
	made.tube([Vector3(0.016, 1.45, 0.012), Vector3(0.024, 1.0, 0.012), Vector3(0.018, 0.5, 0.012)], 0.004, "#8f7a55 r0.95", 5)
	part(made.build(), Vector3.ZERO, held)


func _chip(held: Held) -> void:
	var made := BowlingAssembly.new()
	made.cylinder(0.0198, 0.0034, Vector3(0, 0.0017, 0), "#12605c r0.4", Vector3.ZERO, 32)
	for i: int in 6:
		var turn := TAU * i / 6.0
		made.box(Vector3(0.0062, 0.0036, 0.0045), Vector3(sin(turn), 0, cos(turn)) * 0.0177 + Vector3(0, 0.0017, 0), "#efe2c6 r0.45", Vector3(0, rad_to_deg(turn), 0))
	made.cylinder(0.0125, 0.0038, Vector3(0, 0.0017, 0), "#efe2c6 r0.45", Vector3.ZERO, 32)
	part(made.build(), Vector3.ZERO, held)
	words("25", 0.011, Vector3(0, 0.0038, 0), Color("12605c"), "deco", held).rotation.x = -PI / 2.0


## A kilogram from a set for a balance.
func _weight(held: Held) -> void:
	var r := 0.0251
	var tall := r * 2.4
	var outline := PackedVector2Array([Vector2(0, 0), Vector2(r * 0.94, 0), Vector2(r, r * 0.08), Vector2(r, tall * 0.94), Vector2(r * 0.92, tall), Vector2(r * 0.34, tall * 1.02),
		Vector2(r * 0.26, tall * 1.15), Vector2(r * 0.46, tall * 1.27), Vector2(r * 0.44, tall * 1.42), Vector2(0, tall * 1.5)])
	part(Shapes.lathe(outline, Blocks.material("brass"), 24), Vector3.ZERO, held)
	words("1000", r * 0.8, Vector3(0, tall * 0.5, r + 0.0006), Color("3a2c10"), "serif_bold", held).visibility_range_end = 3.0


## It lights the way while it is carried, and stays as it is when put down.
func _lantern(held: Held) -> void:
	_model("basement_lantern_yellow/basement_lantern_yellow.gltf", held)
	var glow := cylinder(0.034, 0.1, Vector3(0, 0.15, 0), "#6a675c r0.5", held)
	var light := lamp(Vector3(0, 0.2, 0), Color("ffdca0"), 1.1, 6.0, held)
	light.hide()
	held.on_use = func(by: Player) -> void:
		light.visible = not light.visible
		glow.material_override = Blocks.material("#ffdca0 r0.4 g1.6") if light.visible else null
		held.verb = "Switch off" if light.visible else "Switch on"
		Sounds.play(by, "switch", Vector3(0.2, 1.3, 0), -12.0)
