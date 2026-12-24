extends Prop
## Take a number. The numbers are real.

const MOUTH := Vector3(0, 0.955, 0.1)

var _tongue: MeshInstance3D


func _ready() -> void:
	_tongue = part(WaitingKit.join([[Blocks.box_mesh(Vector3(0.05, 0.045, 0.0015), WaitingKit.PAPER), WaitingKit.at(0, -0.02, 0, Vector3(-0.35, 0, 0))]]), MOUTH)
	words("TAKE ONE", 0.032, Vector3(0, 1.14, 0.081), Color("f2ecd8"), "sign")
	handle("Take a number", Vector3(0.3, 0.4, 0.3), Vector3(0, 1.08, 0.04), _on_used)


func _on_used(player: Player) -> void:
	var bureau := WaitingBureau.of(self)
	if bureau == null:
		return
	var before := bureau.step()
	if before == "none" and _all_clipped() and not bureau.memory.has("walked"):
		bureau.memory["walked"] = true
	var number := bureau.take_number()
	sound("waiting_ticket", MOUTH, -6.0, randf_range(0.96, 1.04))
	_tongue.position.y = MOUTH.y + 0.04
	create_tween().tween_property(_tongue, "position:y", MOUTH.y, 0.5).set_delay(0.3)
	if before == "again":
		Captions.say(self, "%d. That's the one before." % number)
	elif before != "none":
		Captions.say(self, "%d. You have one of these already. This one's only nice to have." % number if bureau.step() not in ["held", "kept"] else "%d. For next time." % number)
	else:
		Captions.say(self, "%d. They're on %d." % [number, bureau.serving])
	var hands := Hands.of(player)
	if hands.item == null or hands.item.id != &"waiting_folder":
		hands.take(ticket(number))


## True while no belt of the line is open, so whoever stands here walked it.
func _all_clipped() -> bool:
	for rope: Node in get_tree().get_nodes_in_group(&"waiting_rope"):
		if rope.get(&"reach") > 0.0 and not rope.get(&"is_clipped"):
			return false
	return true


static func ticket(number: int) -> Held:
	var made := Held.new(&"waiting_ticket", "Number %d" % number, Vector3(0.06, 0.004, 0.1))
	made.data = {"number": number}
	Blocks.add_mesh(made, "Paper", Blocks.box_mesh(Vector3(0.055, 0.0012, 0.095), "#e9b9a4 r0.85"), Vector3(0, 0.001, 0))
	for line: Array in [["%02d" % number, 0.045, -0.008], ["BUREAU OF PENDING MATTERS", 0.0042, -0.037], ["Please keep this where you'll look for it", 0.0036, 0.033]]:
		var label := Label3D.new()
		label.text = line[0]
		label.font = Lettering.font("bold" if line[1] > 0.02 else "sign")
		label.font_size = 64
		label.outline_size = 0
		label.pixel_size = float(line[1]) / 64.0
		label.modulate = Color("3a2420")
		label.position = Vector3(0, 0.002, line[2])
		label.rotation.x = -PI / 2.0
		made.add_child(label)
	made.mass = 0.01
	made.verb = "Read"
	made.on_use = func(player: Player) -> void:
		var bureau := WaitingBureau.of(player)
		if bureau == null:
			Captions.say(player, "Number %d. Nobody up here is counting." % number)
			return
		var ahead := posmod(number - bureau.serving, WaitingBureau.HIGHEST)
		if bureau.is_quiet:
			Captions.say(player, "Number %d. There's nobody ahead of you anywhere." % number)
		elif number == bureau.serving:
			Captions.say(player, "Number %d. That's now." % number)
		elif ahead > 60:
			Captions.say(player, "Number %d. That was earlier." % number)
		else:
			Captions.say(player, "Number %d. %d to go." % [number, ahead])
	made.pose = Transform3D(Basis.from_euler(Vector3(1.0, 0.1, 0)), Vector3(0.13, -0.15, -0.32))
	return made
