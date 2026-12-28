extends Prop
## The yellow machine at the way in, facing +Z. Its button prints a ticket and lifts
## the barrier.

const TICKET := &"parking_ticket"

@export var lane := "in"

var _slot: Node3D


func _ready() -> void:
	rounded(Vector3(0.46, 1.32, 0.4), 0.03, Vector3(0, 0.66, 0), "#d98a1e r0.5")
	box(Vector3(0.5, 0.06, 0.44), Vector3(0, 0.03, 0), "#2a2a2a r0.8")
	box(Vector3(0.36, 0.5, 0.01), Vector3(0, 0.95, 0.2), "#e9e4d4 r0.5")
	words("TAKE\nTICKET", 0.1, Vector3(0, 1.07, 0.207), Color("2a2320"), "bold")
	box(Vector3(0.17, 0.02, 0.02), Vector3(0, 0.76, 0.2), "#0b0b0b r0.8")
	cylinder(0.045, 0.03, Vector3(0, 0.88, 0.21), "#1f7a3a r0.35 g0.4").rotation.x = PI / 2.0
	rounded(Vector3(0.5, 0.07, 0.45), 0.025, Vector3(0, 1.335, 0.01), "#2a2a2a r0.6")
	lathe([Vector2(0.06, 0.0), Vector2(0.055, 0.02)], Vector3(0, 1.37, 0), "#2a2a2a r0.6")
	lathe([Vector2(0.046, 0.0), Vector2(0.042, 0.04), Vector2(0.024, 0.062), Vector2(0.0, 0.068)], Vector3(0, 1.39, 0), "#e89a20 r0.25 g0.5")
	for side: int in [-1, 1]:
		box(Vector3(0.39, 0.014, 0.016), Vector3(0, 0.95 + side * 0.255, 0.202), "chrome")
		box(Vector3(0.014, 0.524, 0.016), Vector3(side * 0.188, 0.95, 0.202), "chrome")
	rounded(Vector3(0.21, 0.045, 0.02), 0.008, Vector3(0, 0.76, 0.2), "chrome")
	box(Vector3(0.17, 0.014, 0.01), Vector3(0, 0.76, 0.212), "#0b0b0b r0.8")
	cylinder(0.058, 0.014, Vector3(0, 0.88, 0.205), "chrome").rotation.x = PI / 2.0
	for i: int in 6:
		box(Vector3(0.18, 0.009, 0.008), Vector3(0, 0.56 - i * 0.026, 0.201), "#5a3a0c r0.7")
	for i: int in 7:
		box(Vector3(0.035, 0.11, 0.006), Vector3(-0.18 + i * 0.06, 0.2, 0.201), "#2a2a2a r0.7").rotation.z = -0.6
	for x: float in [-0.21, 0.21]:
		for z: float in [-0.18, 0.18]:
			cylinder(0.016, 0.022, Vector3(x, 0.068, z), "chrome")
	Blocks.add_shape(self, "Body", Vector3(0.46, 1.32, 0.4), Vector3(0, 0.66, 0))
	handle("Take a ticket", Vector3(0.36, 0.55, 0.12), Vector3(0, 0.92, 0.22), _on_used)
	_slot = pivot(Vector3(0, 0.74, 0.22))
	Blocks.light_from_probes(self)


func _on_used(player: Player) -> void:
	if not Basement.of(self).power():
		sound("garage_click", Vector3(0, 0.9, 0.2), -8.0)
		return
	sound("garage_ticket", Vector3(0, 0.8, 0.2), -2.0)
	Hands.of(player).take(make_ticket())
	for node: Node in get_tree().get_nodes_in_group(GarageBarrier.GROUP):
		if (node as GarageBarrier).lane == lane:
			(node as GarageBarrier).lift()
	fact("garage/ticket")


static func make_ticket() -> Held:
	var item := Held.new(TICKET, "Parking ticket", Vector3(0.08, 0.004, 0.17))
	item.verb = "Read"
	item.pose = Transform3D(Basis.from_euler(Vector3(0.9, 0.15, 0.05)), Vector3(0.2, -0.2, -0.42))
	var card := MeshInstance3D.new()
	card.mesh = Blocks.box_mesh(Vector3(0.075, 0.0012, 0.16), "#e8c98a r0.9")
	item.add_child(card)
	for line: Array in [["TOWER PARKING", 0.0095, -0.062, "sign"], ["No. 000001", 0.012, -0.04, "terminal"], ["IN", 0.02, -0.006, "bold"], ["12:00 AM\nJAN 1 1980", 0.0105, 0.026, "terminal"], ["Pay before you leave", 0.0065, 0.066, "sign_light"]]:
		var label := Label3D.new()
		label.text = line[0]
		label.font = Lettering.font(line[3])
		label.font_size = 64
		label.pixel_size = float(line[1]) / 64.0
		label.outline_size = 0
		label.modulate = Color("2a2320")
		label.position = Vector3(0, 0.0011, line[2])
		label.rotation.x = -PI / 2.0
		item.add_child(label)
	item.on_use = func(player: Player) -> void:
		var paid: bool = item.data.get("paid", false)
		Captions.say(player, "No. 000001. In at 12:00 AM, January 1, 1980." + (" PAID." if paid else ""))
	return item
