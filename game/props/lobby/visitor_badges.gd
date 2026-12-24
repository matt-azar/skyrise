extends Prop
## A tray of visitor badges. Pin one on.

const ROOM := 6

var given := 0

var _badges: Array[Node3D] = []
var _handle: Interactable


func _ready() -> void:
	remember()
	rounded(Vector3(0.3, 0.022, 0.12), 0.005, Vector3(0, 0.011, 0), Lobby.WALNUT)
	box(Vector3(0.28, 0.002, 0.1), Vector3(0, 0.0222, 0), Lobby.GREEN_FELT)
	rounded(Vector3(0.12, 0.024, 0.006), 0.002, Vector3(0, 0.012, 0.062), Lobby.BRASS)
	Lobby.merge(self)
	words("VISITORS", 0.013, Vector3(0, 0.0125, 0.0655), Color("1c160c"), "sign")
	_handle = handle("Take a visitor badge", Vector3(0.32, 0.12, 0.15), Vector3(0, 0.05, 0), _take)
	_fill()


func capture() -> Variant:
	return given


func restore(state: Variant) -> void:
	given = int(state)
	_fill()


func number() -> int:
	return int(Lobby.data().first_badge) + given


func _fill() -> void:
	for old: Node3D in _badges:
		old.queue_free()
	_badges.clear()
	for i: int in ROOM - given % ROOM:
		var badge := _badge(number() + i, self)
		badge.position = Vector3(0.112 - (ROOM - given % ROOM - 1 - i) * 0.044, 0.028, 0)
		badge.rotation.z = 0.12
		_badges.append(badge)


## Lies on its back, its top toward -Z.
func _badge(which: int, parent: Node3D) -> Node3D:
	var badge := pivot(Vector3.ZERO, parent)
	rounded(Vector3(0.05, 0.003, 0.078), 0.0012, Vector3(0, 0.0015, 0), "#f2efe6 r0.25", badge)
	box(Vector3(0.05, 0.0006, 0.022), Vector3(0, 0.0032, -0.022), Lobby.GREEN, badge)
	rounded(Vector3(0.012, 0.005, 0.016), 0.0015, Vector3(0, 0.003, -0.041), Lobby.STEEL, badge)
	Lobby.merge(badge)
	words("VISITOR", 0.0105, Vector3(0, 0.0037, -0.022), Color("f2efe6"), "sign", badge).rotation.x = -PI / 2.0
	words(str(which), 0.03, Vector3(0, 0.0037, 0.013), Color("1c1c1c"), "bold", badge).rotation.x = -PI / 2.0
	return badge


func _take(player: Player) -> void:
	var which := number()
	var held := Held.new(&"visitor_badge", "Visitor badge %d" % which, Vector3(0.05, 0.004, 0.08))
	_badge(which, held)
	var signed: String = Facts.value("lobby.signed_as", "")
	if not signed.is_empty():
		var name_line := words(signed, 0.0095, Vector3(0, 0.0037, 0.0325), Color("25356b"), "hand", held)
		name_line.rotation.x = -PI / 2.0
	held.pose = Transform3D(Basis(Vector3.RIGHT, 1.25), Vector3(0.09, -0.08, -0.26))
	held.mass = 0.02
	held.verb = "Pin it on"
	held.on_use = func(by: Player) -> void:
		Sounds.play(by, "click", Vector3(0, 1.3, 0), -12.0)
		Facts.put("lobby.badge", which)
		Captions.say(by, "You are visitor %d." % which)
		Hands.of(by).discard()
	sound("click", Vector3.ZERO, -16.0, 1.3)
	Hands.of(player).take(held)
	given += 1
	_fill()
