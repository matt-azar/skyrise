extends Prop
## The machine that gives out numbers.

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
	var number := bureau.take_number()
	sound("waiting_ticket", MOUTH, -6.0, randf_range(0.96, 1.04))
	_tongue.position.y = MOUTH.y + 0.04
	create_tween().tween_property(_tongue, "position:y", MOUTH.y, 0.5).set_delay(0.3)
	if before == "again":
		Captions.say(self, "Your number is %d." % number)
	elif before != "none":
		Captions.say(self, "This ticket is number %d. You already have number %d." % [number, int(bureau.memory.get("number", 0))])
	else:
		Captions.say(self, "Your number is %d. The board is on %d." % [number, bureau.serving])
	var hands := Hands.of(player)
	if hands.item == null or hands.item.id != &"waiting_folder":
		hands.take(ticket(number))


static func ticket(number: int) -> Held:
	var made := Held.new(&"waiting_ticket", "Number %d" % number, Vector3(0.06, 0.004, 0.1))
	made.data = {"number": number}
	Blocks.add_mesh(made, "Paper", Blocks.box_mesh(Vector3(0.055, 0.0012, 0.095), "#e9b9a4 r0.85"), Vector3(0, 0.001, 0))
	for line: Array in [["%02d" % number, 0.045, -0.008], ["BUREAU OF PENDING MATTERS", 0.0042, -0.037], ["Please keep this until you are called", 0.0036, 0.033]]:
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
			Captions.say(player, "Number %d, from the Bureau of Pending Matters." % number)
			return
		var ahead := posmod(number - bureau.serving, WaitingBureau.HIGHEST)
		if bureau.is_quiet:
			Captions.say(player, "Number %d. No more numbers are being called." % number)
		elif number == bureau.serving:
			Captions.say(player, "Number %d. It is on the board now." % number)
		elif ahead > 60:
			Captions.say(player, "Number %d. It has already been called." % number)
		else:
			Captions.say(player, "Number %d. There are %d numbers before it." % [number, ahead])
	made.pose = Transform3D(Basis.from_euler(Vector3(1.0, 0.1, 0)), Vector3(0.13, -0.15, -0.32))
	return made
