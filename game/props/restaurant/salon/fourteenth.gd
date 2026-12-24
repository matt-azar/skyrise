class_name RestSalonFourteenth
extends Prop
## The fourteenth chair, its card and its plate. The origin is the chair, and the table
## is in front of it. M. Quatorze is seated here, and eats when nobody looks.

const PLATE := Vector3(0, 0.765, 0.44)
const FISH := "#8f9ea2 r0.3 m0.45"
const BONE := "#ece4cd r0.6"

## Set by the cat itself.
var cat: RestSalonCat
## 0 is a whole sardine, 2 only its bones.
var eaten := 0

var _food: Node3D
var _card: Label3D
var _seat: Seat
var _chair: Interactable
var _voice: Voice
var _warned := false


func _ready() -> void:
	remember()
	for node: Node in get_children():
		if node is Seat:
			_seat = node as Seat
	_chair = handle("The fourteenth chair", Vector3(0.46, 0.5, 0.12), Vector3(0, 0.76, -0.25), _use_chair)
	handle("The fourteenth plate", Vector3(0.26, 0.08, 0.2), PLATE + Vector3(0, 0.03, 0), _use_plate)
	var card := pivot(PLATE + Vector3(0, 0.0, 0.2))
	card.rotation = Vector3(0, PI, 0)
	rounded(Vector3(0.105, 0.052, 0.0025), 0.001, Vector3(0, 0.026, 0), "#f4eedd r0.7", card).rotation.x = -0.25
	_card = words("M. Quatorze", 0.022, Vector3(0, 0.027, 0.0028), Color("1f4f55"), "script", card)
	_card.rotation.x = -0.25
	_card.visibility_range_end = 4.0
	handle("Read the fourteenth card", Vector3(0.12, 0.07, 0.05), PLATE + Vector3(0, 0.03, 0.2), func(_player: Player) -> void:
		Captions.say(self, "\"M. Quatorze.\" The ink is older than the other cards." if eaten == 0 else "\"M. Quatorze.\" On the back, in very small letters: more."))
	_voice = Voice.add_to(self, Vector3(-0.6, 1.4, 6.2), -4.0)
	_show()


## Where the cat sits, in the world: up on two cushions, so that it can reach.
func guest() -> Transform3D:
	return global_transform * Transform3D(Basis.IDENTITY, Vector3(0, 0.49, 0.0))


func show_guest() -> void:
	var taken := cat != null and cat.is_at_table()
	if _seat != null:
		_seat.enabled = not taken
		_seat.collision_layer = 0 if taken else Seat.SEAT_LAYER
	_chair.prompt = "M. Quatorze's chair" if taken else "The fourteenth chair"


func _use_chair(player: Player) -> void:
	if cat != null and Hands.has(self, "salon_cat"):
		cat.seat(player)
		sound("restaurant_salon_cat", Vector3(0, 0.5, 0), -8.0)
		show_guest()
		Captions.say(self, "Fourteen at table.")
		if not _warned:
			_warned = true
			await get_tree().create_timer(1.8, false).timeout
			_voice.speak("restaurant_salon/seated")
	elif cat != null and cat.is_at_table():
		Captions.say(self, ["He sits very straight. He has had practice.", "He was looking the other way before.", "He is waiting for you to look at something else."][randi() % 3])
	else:
		Captions.say(self, "Thirteen at table is bad luck. This chair is for the fourteenth. He is somewhere in the room.")


func _use_plate(player: Player) -> void:
	if Hands.has(self, "sardine"):
		if eaten == 0:
			Captions.say(self, "He has one already.")
			return
		Hands.of(player).discard()
		eaten = 0
		sound("hotel_china", PLATE, -14.0, 1.2)
		_show()
	else:
		Captions.say(self, ["One sardine, on Sunday china.", "Half a sardine. It was whole a moment ago.", "Bones, very neatly left."][eaten])


## The cat eats some of what is there. Only call it unseen. False if nothing is left.
func bite() -> bool:
	if eaten >= 2:
		return false
	eaten += 1
	_show()
	return true


func _show() -> void:
	if _food != null:
		_food.queue_free()
	_food = pivot(PLATE + Vector3(0, 0.012, 0))
	_food.rotation.y = 0.35
	if eaten == 0:
		part(Shapes.sphere(Vector3(0.12, 0.022, 0.034), Blocks.material(FISH), 16), Vector3(0, 0.01, 0), _food)
	elif eaten == 1:
		part(Shapes.sphere(Vector3(0.06, 0.022, 0.034), Blocks.material(FISH), 16), Vector3(-0.03, 0.01, 0), _food)
	if eaten > 0:
		tube([Vector3(-0.045, 0.006, 0), Vector3(0.062, 0.006, 0)], 0.0013, BONE, _food)
		for i: int in 5:
			var long := 0.013 - i * 0.0015
			tube([Vector3(0.0 + i * 0.011, 0.006, -long), Vector3(0.005 + i * 0.011, 0.007, 0), Vector3(0.0 + i * 0.011, 0.006, long)], 0.0008, BONE, _food)
	if eaten == 2:
		ball(0.012, Vector3(-0.05, 0.008, 0), FISH, _food)
	part(Shapes.prism(PackedVector2Array([Vector2(0.055, 0), Vector2(0.083, 0.017), Vector2(0.076, 0), Vector2(0.083, -0.017)]), 0.003, Blocks.material(FISH if eaten < 2 else BONE)), Vector3(0, 0.007, 0), _food).rotation.x = PI / 2.0
	Blocks.light_from_probes(_food)


func capture() -> Variant:
	return {"eaten": eaten}


func restore(state: Variant) -> void:
	eaten = clampi(int((state as Dictionary).get("eaten", 0)), 0, 2)
	_warned = true
	_show()
