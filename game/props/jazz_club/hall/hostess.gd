class_name LullHallHostess
extends Prop
## The stand by the way in: the seating plan, the reservation book, a lamp and a bowl of
## matchbooks. In a raid it is a lectern, with tonight's talk on ferns.

const LAMP_AT := Vector3(0.0, 1.02, -0.17)

var lit := true

var _signs: Array[MeshInstance3D] = []
var _shade: MeshInstance3D
var _matches: Node3D
var _matches_handle: Interactable
var _minutes: Node3D


func _ready() -> void:
	remember()
	for id: String in ["wait", "lecture"]:
		_signs.append(part(LullHallPrint.sheet(id, Vector2(0.44, 0.22)), Vector3(0, 0.6, 0.186)))
	tube([LAMP_AT, LAMP_AT + Vector3(0, 0.2, 0), LAMP_AT + Vector3(0, 0.27, 0.05), LAMP_AT + Vector3(0, 0.25, 0.1)] as Array[Vector3], 0.008, "#b8924e r0.32 m0.9")
	_shade = tube([LAMP_AT + Vector3(-0.13, 0.245, 0.11), LAMP_AT + Vector3(0.13, 0.245, 0.11)] as Array[Vector3], 0.026, "#e0502e g1.1")
	handle("Switch the lamp", Vector3(0.3, 0.12, 0.1), LAMP_AT + Vector3(0, 0.24, 0.1), func(_by: Player) -> void:
		light(not lit)
		sound("penthouse_bedroom_lamp_click", LAMP_AT, -8.0))
	_matches = pivot(Vector3(0.31, 1.02, -0.12))
	lathe([Vector2(0, 0), Vector2(0.03, 0), Vector2(0.065, 0.035), Vector2(0.06, 0.036), Vector2(0.028, 0.006), Vector2(0, 0.006)] as Array[Vector2], Vector3.ZERO, "#c77a55 r0.3 m0.9", _matches)
	for i: int in 5:
		var one := pivot(Vector3([0.0, 0.022, -0.02, 0.006, -0.012][i], 0.016 + i * 0.007, [0.012, -0.01, -0.014, 0.0, 0.016][i]), _matches)
		one.rotation = Vector3(0.12 * (i % 3 - 1), i * 1.3, 0.1)
		LullHallHostess.matchbook(one)
	_matches_handle = handle("Take a matchbook", Vector3(0.15, 0.1, 0.15), Vector3(0.31, 1.06, -0.12), func(player: Player) -> void: LullHallHostess.give(player))
	_minutes = (load("res://game/props/document.tscn") as PackedScene).instantiate() as Node3D
	_minutes.set(&"text", "jazz_hall/minutes")
	_minutes.position = Vector3(0, 1.03, 0.05)
	add_child(_minutes)
	_show(false)
	var club := Lull.of(self)
	if club != null:
		club.raided.connect(_show)


func capture() -> Variant:
	return lit


func restore(state: Variant) -> void:
	light(bool(state))


func light(now: bool) -> void:
	lit = now
	_shade.material_override = null if now else Blocks.material("#c8705a r0.8")


func _show(hiding: bool) -> void:
	_signs[0].visible = not hiding
	_signs[1].visible = hiding
	_matches.visible = not hiding
	_matches_handle.collision_layer = 0 if hiding else Interactable.LAYER
	_put_out(_minutes, hiding)
	for id: String in ["HallSeating", "HallBook"]:
		var paper := get_node_or_null("../" + id) as Node3D
		if paper != null:
			_put_out(paper, not hiding)


func _put_out(paper: Node3D, there: bool) -> void:
	paper.visible = there
	(paper.get_node(^"Document") as Document).collision_layer = Interactable.LAYER if there else 0


## A matchbook lying on its back: 5 cm tall, with the club's sun on it.
static func matchbook(to: Node3D) -> void:
	Blocks.add_mesh(to, "Book", BarMesh.shared("jazz_hall_matchbook", func() -> Mesh: return Blocks.box_mesh(Vector3(0.038, 0.006, 0.05), "#18203f r0.6")), Vector3(0, 0.003, 0))
	var face := Blocks.add_mesh(to, "Face", BarMesh.shared("jazz_hall_matchbook_face", func() -> Mesh: return LullHallPrint.sheet("matches", Vector2(0.037, 0.049))), Vector3(0, 0.0064, 0))
	face.rotation.x = -PI / 2.0
	Blocks.light_from_probes(to)


static func give(player: Player) -> Held:
	var held := Held.new(&"matches", "Matchbook", Vector3(0.05, 0.02, 0.06))
	LullHallHostess.matchbook(held)
	held.pose = Transform3D(Basis.from_euler(Vector3(1.1, 0.25, 0)), Vector3(0.15, -0.14, -0.34))
	held.verb = "Read the inside"
	held.data = {"read": 0}
	held.on_use = func(by: Player) -> void:
		var said: Array[String] = ["In pencil: “Table 7. Tuesday.”", "Twenty matches. One is bent.", "“Learn the trombone at home!” The coupon is gone."]
		Captions.say(by, said[int(held.data.read) % said.size()], 4.0)
		held.data.read = int(held.data.read) + 1
	Hands.of(player).take(held)
	Sounds.play(player.camera, "gumball", Vector3(0, -0.2, -0.3), -26.0, 2.0)
	return held
