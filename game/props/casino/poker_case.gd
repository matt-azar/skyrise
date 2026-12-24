class_name CasinoPokerCase
extends Prop
## The case with the winner's bracelet. It opens when the player has emptied every chair at
## the feature table, and the bracelet can then be put on.

var is_open := false
var worn := false

var _lid: Node3D
var _bracelet: Node3D
var _use: Interactable
var _glow: MeshInstance3D
var _plate: Label3D


func _ready() -> void:
	add_to_group(CasinoPokerTable.GROUP)
	cylinder(0.075, 0.09, Vector3(0, 1.06, 0), "hotel_velvet_red")
	_bracelet = pivot(Vector3(0, 1.112, 0))
	_bracelet.rotation.x = 0.25
	var ring: Array[Vector3] = []
	for i: int in 25:
		ring.append(Vector3(cos(TAU * i / 24) * 0.036, 0, sin(TAU * i / 24) * 0.03))
	tube(ring, 0.006, "#e8b84a r0.2 m0.9", _bracelet)
	var star := PackedVector2Array()
	for i: int in 16:
		star.append(Vector2.from_angle(TAU * i / 16 + PI / 2.0) * ((0.022 if i % 4 == 0 else 0.014) if i % 2 == 0 else 0.005))
	part(Shapes.prism(star, 0.005, Blocks.material("#fff0c0 r0.15 m0.6 g0.4")), Vector3(0, 0.0, 0.034), _bracelet)
	ball(0.004, Vector3(0, 0, 0.038), "#c8283a r0.1 g0.6", _bracelet)
	_lid = pivot(Vector3(0, 1.0, -0.17))
	for side: Array in [[Vector3(0.36, 0.3, 0.006), Vector3(0, 0.15, 0.337)], [Vector3(0.006, 0.3, 0.34), Vector3(-0.177, 0.15, 0.17)], [Vector3(0.006, 0.3, 0.34), Vector3(0.177, 0.15, 0.17)], [Vector3(0.36, 0.006, 0.34), Vector3(0, 0.3, 0.17)]]:
		box(side[0], side[1], "glass", _lid)
	for x: float in [-0.177, 0.177]:
		box(Vector3(0.01, 0.3, 0.01), Vector3(x, 0.15, 0.337), "pent_brass", _lid)
	box(Vector3(0.364, 0.01, 0.01), Vector3(0, 0.3, 0.337), "pent_brass", _lid)
	_glow = ball(0.01, Vector3(0.13, 1.012, 0.12), "#ff4a38 g2")
	_plate = words("", 0.028, Vector3(0, 0.86, 0.206), Color("2a1c10"), "deco")
	words("EMPTY EVERY CHAIR AT THE FEATURE TABLE", 0.0135, Vector3(0, 0.815, 0.206), Color("2a1c10"), "bold")
	_use = handle("Look at the bracelet", Vector3(0.4, 0.36, 0.4), Vector3(0, 1.16, 0), func(_player: Player) -> void: use_it())
	remember()
	_show(false)
	var house := Casino.of(self)
	if house != null:
		house.restored.connect(count_again)


func capture() -> Dictionary:
	return {"open": is_open, "worn": worn}


func restore(state: Dictionary) -> void:
	worn = bool(state.get("worn", false))
	is_open = bool(state.get("open", false))
	_show(false)


## The tables call this after each hand.
func count_again() -> void:
	if not is_open and Casino.book(self, "poker").has("bracelet"):
		is_open = true
		sound("hotel_unlock", Vector3(0, 1, 0), -2.0)
		_show(true)


func use_it() -> void:
	if not is_open:
		Captions.say(self, "Champion of the card room, 1962. The last name on the plate is Ivy's.", 4.5)
		return
	worn = not worn
	sound("hotel_clink", Vector3(0, 1.1, 0), -8.0)
	_show(false)
	Captions.say(self, "It fits. It has been waiting for a wrist." if worn else "Back on its cushion. Your name stays on the plate.", 4.0)
	if worn:
		fact("casino_bracelet")


func _show(slowly: bool) -> void:
	_plate.text = "IVY  1962    YOU" if is_open else "IVY  1962"
	_bracelet.visible = not worn
	_use.prompt = "Look at the bracelet" if not is_open else "Take it off" if worn else "Put on the bracelet"
	_glow.visible = not is_open
	var angle := -1.35 if is_open else 0.0
	if slowly:
		create_tween().tween_property(_lid, "rotation:x", angle, 1.4).set_trans(Tween.TRANS_SINE)
	else:
		_lid.rotation.x = angle
