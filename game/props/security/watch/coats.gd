extends Prop
## Coat hooks: a raincoat, a cap, a pair of boots and a flashlight that works.

const POCKETS: Array[String] = ["A pocket: a bus ticket for a bus that comes at 3:10.", "The other pocket: a chain, with no key on it.", "The first pocket again. It is empty now.", "The coat is damp. It hasn't rained indoors since June."]

var _pocket := 0
var _torch: Node3D
var _hook: Interactable


func _ready() -> void:
	handle("Go through the raincoat", Vector3(0.5, 0.9, 0.2), Vector3(-0.38, 1.2, 0.1), func(_player: Player) -> void:
		sound("security_watch_paper", Vector3(-0.38, 1.1, 0.1), -10.0, 0.7)
		Captions.say(self, POCKETS[_pocket % POCKETS.size()])
		_pocket += 1).name = "Coat"
	handle("Look in the cap", Vector3(0.26, 0.16, 0.3), Vector3(0.25, 1.7, 0.15), func(_player: Player) -> void:
		Captions.say(self, "BUILDING SECURITY, and five sets of initials. The last is a drawing of a leaf.")).name = "Cap"
	handle("Look at the boots", Vector3(0.3, 0.36, 0.34), Vector3(-0.43, 0.18, 0.17), func(_player: Player) -> void:
		sound("step_hard_3", Vector3(-0.43, 0, 0.2), -8.0)
		Captions.say(self, "Two left boots. Both are worn on the outside.")).name = "Boots"
	_torch = _body()
	_torch.position = Vector3(0.5, 1.48, 0.08)
	add_child(_torch)
	_hook = handle("", Vector3(0.2, 0.34, 0.18), Vector3(0.5, 1.58, 0.09), _use_hook)
	_hook.name = "Torch"
	FloorManager.when_complete(_show)


## The flashlight, hanging by its ring with the lens down.
static func _body() -> Node3D:
	var made := Node3D.new()
	for piece: Array in [["#26312e r0.35 m0.4", 0.036, 0.15, 0.115], ["#8d968f r0.3 m0.8", 0.056, 0.045, 0.022], ["#ffe9b8 r0.2 g0.3", 0.048, 0.003, -0.0005], ["#a03020 r0.4", 0.012, 0.012, 0.0]]:
		var node := MeshInstance3D.new()
		node.mesh = Blocks.cylinder_mesh(Vector3(piece[1], piece[2], piece[1]), piece[0])
		node.position.y = piece[3]
		if piece[1] < 0.02:
			node.position = Vector3(0, 0.13, 0.018)
		node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		made.add_child(node)
	return made


func _use_hook(player: Player) -> void:
	if Hands.has(self, "security_torch"):
		Hands.of(player).discard()
		sound("security_watch_hook", _hook.position, -8.0)
	elif _torch.visible:
		Hands.of(player).take(torch())
		sound("security_watch_hook", _hook.position, -8.0, 1.2)
	_show()


static func torch() -> Held:
	var made := Held.new(&"security_torch", "Flashlight", Vector3(0.06, 0.06, 0.2))
	made.verb = "Turn on"
	made.pose = Transform3D(Basis.IDENTITY, Vector3(0.22, -0.22, -0.4))
	var body := _body()
	body.rotation.x = PI / 2.0 # The lens looks ahead.
	body.position = Vector3(0, 0.03, -0.1)
	made.add_child(body)
	var beam := SpotLight3D.new()
	beam.name = "Beam"
	beam.position = Vector3(0, 0.03, -0.12)
	beam.light_color = Color("ffe6b8")
	beam.light_energy = 5.0
	beam.spot_range = 16.0
	beam.spot_angle = 24.0
	beam.light_bake_mode = Light3D.BAKE_DISABLED
	beam.visible = false
	made.add_child(beam)
	made.on_use = func(player: Player) -> void:
		beam.visible = not beam.visible
		made.verb = "Turn off" if beam.visible else "Turn on"
		Sounds.play(player, "click", Vector3(0, 1.3, 0), -8.0)
		Hands.of(player).describe()
	return made


func _show() -> void:
	if is_inside_tree():
		_torch.visible = not Hands.has(self, "security_torch")
		_hook.prompt = "Take the flashlight" if _torch.visible else "Hang the flashlight back"
