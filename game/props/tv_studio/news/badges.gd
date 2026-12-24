extends Prop
## A tray of visitor badges. A pinned badge stays in the corner of your eye.

const NUMBERS: Array[int] = [57, 58, 59, 45]

var _given := 0


func _ready() -> void:
	for i: int in 3:
		var badge := _badge(NUMBERS[i], self)
		badge.position = Vector3(-0.075 + i * 0.075, 0.018, 0.0)
		badge.rotation = Vector3(-0.35, 0, 0)
	handle("Take a visitor badge", Vector3(0.28, 0.1, 0.14), Vector3(0, 0.05, 0), _give)


func _give(player: Player) -> void:
	var number := NUMBERS[_given % NUMBERS.size()]
	_given += 1
	var held := Held.new(&"visitor_badge", "Visitor badge %d" % number, Vector3(0.075, 0.01, 0.055))
	_badge(number, held)
	held.pose = Transform3D(Basis(Vector3.RIGHT, 1.2), Vector3(0.12, -0.13, -0.32))
	held.verb = "Pin it on"
	held.on_use = func(by: Player) -> void:
		Sounds.play(held, "click", Vector3.ZERO, -12.0, 1.3)
		pin(by, number)
	sound("click", Vector3.ZERO, -14.0, 1.5)
	Hands.of(player).take(held)


## Moves the badge from the hand to the lapel. An older badge goes.
static func pin(player: Player, number: int) -> void:
	var hands := Hands.of(player)
	var old := player.camera.get_node_or_null(^"VisitorBadge")
	if old != null:
		old.free()
	var badge := hands.give()
	badge.name = "VisitorBadge"
	player.camera.add_child(badge)
	badge.transform = Transform3D(Basis(Vector3.RIGHT, 1.25), Vector3(-0.27, -0.215, -0.33))
	Blocks.light_from_probes(badge)
	Facts.put("tv_studio.visitor", number)
	Captions.say(player, "Visitor %d. You are expected." % number)


func _badge(number: int, parent: Node3D) -> Node3D:
	var root := pivot(Vector3.ZERO, parent)
	rounded(Vector3(0.068, 0.004, 0.048), 0.0018, Vector3(0, 0.003, 0), "#efe8d6 r0.35", root)
	box(Vector3(0.068, 0.0045, 0.013), Vector3(0, 0.0031, -0.0145), "#c9652a r0.4", root)
	for part_of: Array in [["VISITOR", 0.0115, -0.0145, "f3ead3", "round"], [str(number), 0.026, 0.0085, "14213d", "bold"]]:
		var label := words(part_of[0], part_of[1], Vector3(0, 0.0056, part_of[2]), Color(String(part_of[3])), part_of[4], root)
		label.rotation.x = -PI / 2.0
	return root
