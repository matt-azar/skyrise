extends Prop
## Green rods growing by the door. "Cutting me a green measuring-rod, I once
## more dived within the skeleton."


func _ready() -> void:
	MobyBower.add(self, "green/clump", MobyBower.sunny("leaf", self))
	for i: int in 3:
		cylinder(0.014, 0.10 + 0.03 * i, Vector3(0.1 * i - 0.1, 0.05 + 0.015 * i, 0.27), "#7f9a48 r0.7")
	handle("Cut a green rod", Vector3(0.6, 1.9, 0.6), Vector3(0, 1.0, 0), _cut)


func _cut(player: Player) -> void:
	if Hands.has(self, MobyBowerMeasures.ROD):
		Hands.of(player).discard()
		sound("moby_bower_leaves", Vector3(0, 0.6, 0.2), -10.0)
		Captions.say(self, "You give the rod back to the ground. It will take.", 3.0)
		return
	sound("moby_bower_cut", Vector3(0, 0.4, 0.2), -6.0)
	sound("moby_bower_leaves", Vector3(0, 1.4, 0), -12.0, 1.1)
	var held := Held.new(StringName(MobyBowerMeasures.ROD), "Green measuring-rod", Vector3(0.06, 1.8, 0.06))
	var body := MeshInstance3D.new()
	body.mesh = MobyBower.mesh("green/rod")
	body.material_override = MobyBower.sunny("leaf", self, {"glow": 1.6})
	held.add_child(body)
	held.pose = Transform3D(Basis(Vector3.RIGHT, -0.55) * Basis(Vector3.BACK, -0.22), Vector3(0.30, -1.05, -0.35))
	Hands.of(player).take(held)
	Captions.say(self, "“Cutting me a green measuring-rod, I once more dived within the skeleton.”", 4.5)
