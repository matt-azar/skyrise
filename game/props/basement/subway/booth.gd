extends Prop
## The ticket window. Nobody is behind it, and a ticket comes out all the same.

var sold := 416

var _slot: Node3D
var _count: Label3D
var _busy := false


func _ready() -> void:
	remember()
	_slot = pivot(Vector3(0, 1.09, 0.72))
	_slot.visible = false
	part(ticket_mesh(), Vector3.ZERO, _slot)
	words("TICKETS", 0.13, Vector3(0, 2.42, 0.73), Color("d9b45e"), "serif_bold")
	words("ONE NICKEL   ANY DISTANCE", 0.042, Vector3(0, 0.93, 0.735), Color("d9b45e"), "serif")
	_count = words("", 0.05, Vector3(0.44, 1.2, 0.735), Color("efe2bc"), "typed")
	box(Vector3(0.24, 0.09, 0.02), Vector3(0.44, 1.2, 0.72), "#15120f r0.5")
	handle("Buy a ticket", Vector3(0.9, 0.7, 0.2), Vector3(0, 1.35, 0.74), _sell)
	_show()


func capture() -> Variant:
	return sold


func restore(state: Variant) -> void:
	sold = int(state)
	_show()


func _show() -> void:
	_count.text = "%05d" % sold


func _sell(player: Player) -> void:
	if _busy:
		return
	_busy = true
	sound("subway_coin", Vector3(0, 1.1, 0.7), -10.0)
	await get_tree().create_timer(0.5).timeout
	sound("subway_ticket", Vector3(0, 1.1, 0.7), -5.0)
	sold += 1
	_show()
	_slot.position.z = 0.6
	_slot.visible = true
	var out := create_tween()
	out.tween_property(_slot, ^"position:z", 0.78, 0.35)
	await out.finished
	await get_tree().create_timer(0.35).timeout
	_slot.visible = false
	_busy = false
	if is_instance_valid(player):
		Hands.of(player).take(ticket(sold))
		fact("subway_ticket")


static func ticket(number: int) -> Held:
	var item := Held.new(&"subway_ticket", "Ticket", Vector3(0.09, 0.004, 0.05))
	item.verb = "Read"
	item.mass = 0.01
	item.data["number"] = number
	item.pose = Transform3D(Basis.from_euler(Vector3(1.0, 0.25, 0)), Vector3(0.14, -0.17, -0.36))
	var paper := MeshInstance3D.new()
	paper.mesh = ticket_mesh()
	item.add_child(paper)
	item.on_use = func(player: Player) -> void:
		Sounds.play(player, "subway_paper", Vector3.UP, -16.0)
		Captions.say(player, "Larkspur & Harbor Line. No. %05d. Good for one passage, either way." % number)
	return item


static func ticket_mesh() -> Mesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.append_from(Blocks.box_mesh(Vector3(0.088, 0.0016, 0.05), "#d8b98a r0.8"), 0, Transform3D(Basis.IDENTITY, Vector3(0, 0.001, 0)))
	tool.set_material(Blocks.material("#d8b98a r0.8"))
	var mesh := tool.commit()
	var ink := SurfaceTool.new()
	ink.begin(Mesh.PRIMITIVE_TRIANGLES)
	for bar: Array in [[0.07, 0.005, 0, -0.017], [0.05, 0.007, 0, -0.005], [0.06, 0.003, 0, 0.007], [0.03, 0.006, 0.018, 0.017], [0.002, 0.044, -0.034, 0.0]]:
		ink.append_from(Blocks.box_mesh(Vector3(bar[0], 0.0004, bar[1]), "#7a2018 r0.8"), 0, Transform3D(Basis.IDENTITY, Vector3(bar[2], 0.002, bar[3])))
	ink.set_material(Blocks.material("#7a2018 r0.8"))
	return ink.commit(mesh)
