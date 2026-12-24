class_name PierStoryFortuneCard
extends Held
## A printed fortune to keep. F holds it up.

const LOW := Transform3D(Basis(Vector3(0.96, 0.05, -0.27), Vector3(0.0, 0.98, 0.18), Vector3(0.27, -0.17, 0.95)), Vector3(0.19, -0.15, -0.36))
const NEAR := Transform3D(Basis.IDENTITY, Vector3(0, -0.02, -0.17))


func _init(fortune: String) -> void:
	super(&"pier_fortune", "Fortune", Vector3(0.12, 0.08, 0.02))
	verb = "Read"
	pose = LOW
	data["text"] = fortune
	add_child(face(fortune))
	on_use = func(player: Player) -> void:
		var near := pose == LOW
		pose = NEAR if near else LOW
		transform = pose
		verb = "Lower it" if near else "Read"
		Hands.of(player).describe()


static func face(fortune: String) -> Node3D:
	var root := Node3D.new()
	var art := BowlingAssembly.new()
	art.box(Vector3(0.126, 0.08, 0.0006), Vector3(0, 0.04, 0), "#dfcfa4 r0.95")
	for y: float in [0.004, 0.076]:
		art.box(Vector3(0.118, 0.0008, 0.0002), Vector3(0, y, 0.0004), "#a8503f r0.9")
	for x: float in [-0.059, 0.059]:
		art.box(Vector3(0.0008, 0.072, 0.0002), Vector3(x, 0.04, 0.0004), "#a8503f r0.9")
	art.text("MADAME ZORA SAYS", 0.0062, Vector3(0, 0.068, 0.0005), "#a8503f r0.9", "deco")
	art.text("Cloud Pier, 38th floor", 0.0038, Vector3(0, 0.0095, 0.0005), "#2a3752 r0.9", "typed")
	var paper := MeshInstance3D.new()
	paper.mesh = art.build()
	root.add_child(paper)
	var said := Label3D.new()
	said.text = fortune
	said.font = Lettering.font("typed")
	said.font_size = 44
	said.pixel_size = 0.0066 / 44.0
	said.outline_size = 0
	said.modulate = Color("2a2320")
	said.width = 0.108 / said.pixel_size
	said.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	said.position = Vector3(0, 0.039, 0.0008)
	said.double_sided = false
	root.add_child(said)
	return root
