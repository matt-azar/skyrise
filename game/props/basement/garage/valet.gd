extends Prop
## The valet's stand, facing +Z: a bell nobody answers, and a hat that fits.

const SAID: Array[String] = [
	"Nobody comes.",
	"Far off, a car door closes.",
	"The echo is a little late.",
	"Down on 2, something starts, and stops.",
]

var _rings := 0
var _hat: Node3D


func _ready() -> void:
	rounded(Vector3(0.7, 1.05, 0.42), 0.02, Vector3(0, 0.525, 0), "#5c2a1c r0.45")
	box(Vector3(0.78, 0.04, 0.5), Vector3(0, 1.07, 0), "#2b1a14 r0.35")
	box(Vector3(0.6, 0.5, 0.01), Vector3(0, 0.62, 0.212), "#d8782a r0.6")
	box(Vector3(0.6, 0.1, 0.012), Vector3(0, 0.42, 0.212), "#7d3b1c r0.6")
	words("VALET", 0.17, Vector3(0, 0.68, 0.22), Color("f2e6c6"), "bold")
	Blocks.add_shape(self, "Body", Vector3(0.74, 1.09, 0.46), Vector3(0, 0.545, 0))
	var bell := pivot(Vector3(0.24, 1.09, 0.08))
	cylinder(0.05, 0.012, Vector3(0, 0.006, 0), "plastic_black", bell)
	lathe([Vector2(0.044, 0.012), Vector2(0.042, 0.03), Vector2(0.026, 0.046), Vector2(0.0, 0.05)], Vector3.ZERO, "chrome", bell)
	cylinder(0.005, 0.014, Vector3(0, 0.056, 0), "chrome", bell)
	handle("Ring for the valet", Vector3(0.14, 0.12, 0.14), Vector3(0.24, 1.14, 0.08), func(_player: Player) -> void:
		sound("garage_bell", Vector3(0.24, 1.1, 0.08), -6.0, 1.7)
		_rings += 1
		if _rings % 2 == 0:
			Captions.say(self, SAID[(_rings / 2 - 1) % SAID.size()])
			if _rings / 2 % SAID.size() == 2:
				Sounds.play(self, "garage_door", Vector3(-30, 0, 14), 4.0, 0.9)
			elif _rings / 2 % SAID.size() == 0:
				Sounds.play(self, "garage_crank_weak", Vector3(18, -4, 16), 4.0))
	_hat = pivot(Vector3(-0.2, 1.09, 0.02))
	_build_hat(_hat)
	handle("Take the cap", Vector3(0.26, 0.16, 0.28), Vector3(-0.2, 1.15, 0.02), _on_hat)
	Blocks.light_from_probes(self)


func _build_hat(parent: Node3D) -> void:
	for piece: Array in [
		[Shapes.lathe(PackedVector2Array([Vector2(0.088, 0.0), Vector2(0.09, 0.045), Vector2(0.122, 0.075), Vector2(0.115, 0.09), Vector2(0.0, 0.098)]), Blocks.material("#7a1f18 r0.9")), Vector3.ZERO],
		[Shapes.lathe(PackedVector2Array([Vector2(0.091, 0.004), Vector2(0.0925, 0.036)]), Blocks.material("#d9a32e r0.5 m0.4")), Vector3.ZERO],
		[Blocks.rounded_mesh(Vector3(0.15, 0.008, 0.08), 0.004, "#111111 r0.25"), Vector3(0, 0.005, 0.105)],
	]:
		var node := MeshInstance3D.new()
		node.mesh = piece[0]
		node.position = piece[1]
		node.visibility_range_end = 16.0
		parent.add_child(node)


func _on_hat(player: Player) -> void:
	if Hands.has(self, "valet_cap"):
		Hands.of(player).discard()
		_hat.visible = true
	elif _hat.visible:
		var item := Held.new(&"valet_cap", "Valet's cap", Vector3(0.24, 0.1, 0.28))
		_build_hat(item)
		item.verb = "Look inside"
		item.pose = Transform3D(Basis.from_euler(Vector3(0.5, 0.5, 0)), Vector3(0.2, -0.24, -0.45))
		item.on_use = func(by: Player) -> void: Captions.say(by, "A name tape: SAL. Under it, an older one: IVY.")
		Hands.of(player).take(item)
		_hat.visible = false


func _physics_process(_delta: float) -> void:
	if Engine.get_physics_frames() % 120 == 0 and not _hat.visible and not Hands.has(self, "valet_cap"):
		_hat.visible = true
