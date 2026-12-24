extends Prop
## A pair of shoes left out to be polished. When nobody is looking they are
## outside another door, or outside none. Polish them and somebody says thanks.

## Where they stand by turns, from the prop's origin: x, z and which way the toes
## point. Not at all at NAN. The last is one of the doors that never open.
const PLACES: Array[Vector3] = [Vector3(0, 0, 0), Vector3(6, 0, 0.05), Vector3(NAN, 0, 0),
		Vector3(12, 0, -0.04), Vector3(18.65, 17.5, PI / 2.0), Vector3(NAN, 0, 0)]
const PATIENCE := 9 # Looks behind the player's back before they move.

var place := 0
var taken := false
var thanked := false

var _pair: Node3D
var _handle: Interactable
var _back: Interactable
var _waited := 0
var _card: Document


func _ready() -> void:
	remember()
	_pair = _make_pair(self)
	_handle = handle("Pick up the shoes", Vector3(0.32, 0.16, 0.34), Vector3(0, 0.08, 0), _take, _pair)
	_back = handle("Put the shoes back", Vector3(0.5, 0.3, 0.45), Vector3(0, 0.12, 0), _put, self)
	_show()
	HotelBehindBack.whenever(self, 5.0, Vector3(0, 0.2, 0), _on_unseen)


func capture() -> Variant:
	return [place, thanked]


func restore(state: Variant) -> void:
	place = int(state[0]) % PLACES.size()
	thanked = state[1]
	taken = false # Shoes left lying about find their own way home.
	_show()


func _on_unseen() -> void:
	if taken or HotelBehindBack.distance(self) < 6.0:
		return
	var there := PLACES[place]
	if not is_nan(there.x) and not HotelBehindBack.is_unseen(self, Vector3(there.x, 0.2, there.y)):
		return
	var next := (place + 1) % PLACES.size()
	if not is_nan(PLACES[next].x) and not HotelBehindBack.is_unseen(self, Vector3(PLACES[next].x, 0.2, PLACES[next].y)):
		return
	_waited += 1
	if _waited >= PATIENCE:
		_waited = 0
		place = next
		_show()


func _take(player: Player) -> void:
	taken = true
	var held := Held.new(&"shoes", "Pair of shoes", Vector3(0.28, 0.12, 0.3))
	_make_pair(held)
	held.pose = Transform3D(Basis.from_euler(Vector3(0.35, 2.6, 0)), Vector3(0.12, -0.34, -0.55))
	Hands.of(player).take(held)
	_show()


func _put(player: Player) -> void:
	var held := Hands.carried(self)
	if held == null or held.id != &"shoes":
		Captions.say(self, "Two dents in the carpet, where shoes have stood.")
		return
	if held.data.get("shined", false):
		thanked = true
	Hands.of(player).discard()
	taken = false
	_waited = 0
	sound("hotel_letter_land", Vector3.ZERO, -16.0, 0.7)
	_show()


func _show() -> void:
	var at := PLACES[place]
	_pair.visible = not taken and not is_nan(at.x)
	_handle.enabled = _pair.visible
	_handle.collision_layer = Interactable.LAYER if _pair.visible else 0
	_back.enabled = taken
	_back.collision_layer = Interactable.LAYER if taken else 0
	if not is_nan(at.x):
		_pair.position = Vector3(at.x, 0, at.y)
		_pair.rotation.y = at.z
		_back.position = Vector3(at.x, 0.12, at.y)
	# The thank-you waits until the shoes have gone.
	if thanked and place > 0 and _card == null:
		_card = Document.new()
		_card.name = "Thanks"
		_card.text = "hotel_common/shoe_thanks"
		_card.position = Vector3(0, 0.004, 0.02)
		_card.rotation.y = 0.15
		add_child(_card)


func _make_pair(parent: Node3D) -> Node3D:
	var pair := pivot(Vector3.ZERO, parent)
	for side: float in [-1.0, 1.0]:
		var shoe := pivot(Vector3(side * 0.065, 0, 0), pair)
		shoe.rotation.y = side * 0.07
		const HIDE := "#2a130c r0.22"
		rounded(Vector3(0.082, 0.014, 0.17), 0.007, Vector3(0, 0.007, 0.045), "#0f0c0a r0.6", shoe)
		rounded(Vector3(0.068, 0.026, 0.07), 0.007, Vector3(0, 0.013, -0.1), "#0f0c0a r0.6", shoe)
		rounded(Vector3(0.05, 0.012, 0.1), 0.005, Vector3(0, 0.02, -0.04), "#0f0c0a r0.6", shoe)
		part(Shapes.sphere(Vector3(0.082, 0.068, 0.17), Blocks.material(HIDE), 16), Vector3(0, 0.036, 0.06), shoe)
		part(Shapes.sphere(Vector3(0.074, 0.1, 0.13), Blocks.material(HIDE), 16), Vector3(0, 0.058, -0.075), shoe)
		part(Shapes.sphere(Vector3(0.066, 0.075, 0.18), Blocks.material(HIDE), 16), Vector3(0, 0.055, -0.01), shoe).rotation.x = 0.3
		part(Shapes.sphere(Vector3(0.05, 0.02, 0.085), Blocks.material("#080605 r1"), 12), Vector3(0, 0.102, -0.08), shoe)
		for lace: int in 3:
			rounded(Vector3(0.04, 0.004, 0.005), 0.002, Vector3(0, 0.083 + lace * 0.007, 0.022 - lace * 0.02), "#8a6a44 r0.8", shoe)
	return pair
