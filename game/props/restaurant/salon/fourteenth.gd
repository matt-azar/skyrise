class_name RestSalonFourteenth
extends Prop
## The fourteenth chair, its card and its plate. The origin is the chair, and the table
## is in front of it. M. Quatorze is seated here and served like the
## other guests, with a sardine from the sideboard.

const PLATE := Vector3(0, 0.765, 0.44)
const FISH := "#8f9ea2 r0.3 m0.45"

## Set by the cat itself.
var cat: RestSalonCat
var is_served := false

var _food: Node3D
var _card: Label3D
var _seat: Seat
var _chair: Interactable
var _plate: Interactable
var _voice: Voice
var _warned := false


func _ready() -> void:
	remember()
	for node: Node in get_children():
		if node is Seat:
			_seat = node as Seat
	_chair = handle("Look at the fourteenth chair", Vector3(0.46, 0.5, 0.12), Vector3(0, 0.76, -0.25), _use_chair)
	_plate = handle("", Vector3(0.26, 0.08, 0.2), PLATE + Vector3(0, 0.03, 0), _use_plate)
	var card := pivot(PLATE + Vector3(0, 0.0, 0.2))
	card.rotation = Vector3(0, PI, 0)
	rounded(Vector3(0.105, 0.052, 0.0025), 0.001, Vector3(0, 0.026, 0), "#f4eedd r0.7", card).rotation.x = -0.25
	_card = words("M. Quatorze", 0.022, Vector3(0, 0.027, 0.0028), Color("1f4f55"), "script", card)
	_card.rotation.x = -0.25
	_card.visibility_range_end = 4.0
	handle("Read the fourteenth card", Vector3(0.12, 0.07, 0.05), PLATE + Vector3(0, 0.03, 0.2), func(_player: Player) -> void:
		Captions.say(self, "\"M. Quatorze.\""))
	_voice = Voice.add_to(self, Vector3(-0.6, 1.4, 6.2), -4.0)
	HotelPaper.every(self, 0.4, _name_it)
	_make_food()
	_show()


## Where the cat sits, in the world: up on two cushions, so that it can reach.
func guest() -> Transform3D:
	return global_transform * Transform3D(Basis.IDENTITY, Vector3(0, 0.49, 0.0))


func show_guest() -> void:
	var taken := cat != null and cat.is_at_table()
	if _seat != null:
		_seat.enabled = not taken
		_seat.collision_layer = 0 if taken else Seat.SEAT_LAYER
	_name_it()


func _name_it() -> void:
	_chair.prompt = "Seat M. Quatorze" if cat != null and Hands.has(self, "salon_cat") else "Look at the fourteenth chair"
	_plate.prompt = "Serve the sardine" if not is_served and Hands.has(self, "sardine") else "Look at the fourteenth plate"


func _use_chair(player: Player) -> void:
	if cat != null and Hands.has(self, "salon_cat"):
		cat.seat(player)
		sound("restaurant_salon_cat", Vector3(0, 0.5, 0), -8.0)
		show_guest()
		if not _warned:
			_warned = true
			await get_tree().create_timer(1.8, false).timeout
			_voice.speak("restaurant_salon/seated")
	elif cat != null and cat.is_at_table():
		Captions.say(self, "M. Quatorze is the fourteenth guest.")
	else:
		Captions.say(self, "Thirteen at table is bad luck, so the wooden cat in the corner is seated here as the fourteenth guest.")


func _use_plate(player: Player) -> void:
	if is_served:
		Captions.say(self, "M. Quatorze has been served.")
	elif Hands.has(self, "sardine"):
		Hands.of(player).discard()
		is_served = true
		sound("hotel_china", PLATE, -14.0, 1.2)
		_show()
	else:
		Captions.say(self, "M. Quatorze is served sardines. There is a tin in the sideboard.")


func _show() -> void:
	_name_it()
	_food.visible = is_served


func _make_food() -> void:
	_food = pivot(PLATE + Vector3(0, 0.012, 0))
	_food.rotation.y = 0.35
	part(Shapes.sphere(Vector3(0.12, 0.022, 0.034), Blocks.material(FISH), 16), Vector3(0, 0.01, 0), _food)
	part(Shapes.prism(PackedVector2Array([Vector2(0.055, 0), Vector2(0.083, 0.017), Vector2(0.076, 0), Vector2(0.083, -0.017)]), 0.003, Blocks.material(FISH)), Vector3(0, 0.007, 0), _food).rotation.x = PI / 2.0
	Blocks.light_from_probes(_food)


func capture() -> Variant:
	return {"served": is_served}


func restore(state: Variant) -> void:
	is_served = bool((state as Dictionary).get("served", false))
	_warned = true
	_show()
