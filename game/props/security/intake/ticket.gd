extends Prop
## Pull the tongue, take a number.

var _tongue: Node3D


func _ready() -> void:
	_tongue = pivot(Vector3(0, 1.12, 0.17))
	box(Vector3(0.055, 0.07, 0.001), Vector3(0, -0.035, 0), "#efe6cc r0.8", _tongue)
	words("PULL", 0.018, Vector3(0, -0.045, 0.002), Color("8c2f22"), "sign", _tongue)
	_tongue.rotation.x = -0.35
	handle("Take a number", Vector3(0.24, 0.3, 0.2), Vector3(0, 1.15, 0.1), _pull).name = "Tongue"


func _pull(player: Player) -> void:
	var number := SecurityIntake.of(self).begin()
	sound("security_intake_ticket", _tongue.position, -4.0)
	var pull := create_tween()
	pull.tween_property(_tongue, "position:y", 1.02, 0.16)
	pull.tween_property(_tongue, "position:y", 1.12, 0.05)
	var held := Held.new(StringName("ticket:%d" % number), "Ticket %03d" % number, Vector3(0.06, 0.004, 0.1))
	var paper := MeshInstance3D.new()
	paper.mesh = Blocks.box_mesh(Vector3(0.06, 0.1, 0.0008), "#efe6cc r0.8")
	paper.rotation.x = -PI / 2.0
	paper.position.y = 0.002
	held.add_child(paper)
	for line: Array in [["%03d" % number, 0.036, 0.004, "sign"], ["BUILDING SECURITY", 0.0055, 0.034, "sign"], ["Please sit. You are in a line.", 0.004, -0.034, "typed"]]:
		held.add_child(SecurityThings.written({"text": line[0], "height": line[1], "at": [0, 0.003, -float(line[2])], "turn": [-90, 0, 0], "font": line[3]}))
	held.pose = Transform3D(Basis(Vector3.RIGHT, 1.15), Vector3(0.12, -0.12, -0.3))
	held.mass = 0.01
	held.data = {"metal": false}
	held.verb = "Read"
	held.on_use = func(reader: Player) -> void:
		var intake := SecurityIntake.of(reader)
		var ahead := maxi(number - intake.serving, 0) if intake != null else 0
		Captions.say(reader, "Number %d. It is your turn." % number if ahead == 0 else "Number %d. There are %d ahead of you. The benches are empty." % [number, ahead] if ahead > 1 else "Number %d. There is one ahead of you. The benches are empty." % number)
	Hands.of(player).take(held)
