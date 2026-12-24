class_name HotelLibraryPost
extends Prop
## A brass letter box with a pneumatic tube. Letters, notes and postcards go in
## the slot. After a while a carrier drops into the glass with a reply.

const REPLIES: Array[String] = [
	"Dear guest,\n\nThank you for yours. We\nwere so pleased we read\nit out at dinner.\n\nYours,\nThe other end",
	"Dear guest,\n\nWe have your letter and\nthe one you decided not\nto send. Both were very\nwell put.\n\nYours, as before",
	"Dear guest,\n\nNo. But it was kind of\nyou to ask.\n\nP.S. Your light is on.",
	"Dear guest,\n\nWe passed it to the\nperson it was really for.\nThey have asked for more\ntime.\n\nYours,\nThe other end",
	"Dear guest,\n\nYou will have had this\nreply before. We send it\nwhenever we miss you.\n\nYours, always",
]
const WAIT := 35.0

var _slot: Interactable
var _door: Interactable
var _carrier: Node3D
var _posted := 0
var _answered := 0
var _has_carrier := false


func _ready() -> void:
	remember()
	_slot = handle("Letter box", Vector3(0.36, 0.3, 0.06), Vector3(0, 1.32, 0.2), func(player: Player) -> void: _post(player))
	_carrier = pivot(Vector3(0.0, 0.78, 0.1))
	cylinder(0.038, 0.17, Vector3(0, 0.09, 0), "#b08a40 r0.3 m1", _carrier)
	for y: float in [0.012, 0.168]:
		cylinder(0.044, 0.02, Vector3(0, y, 0), "hotel_velvet_red", _carrier)
	_door = handle("Open the carrier", Vector3(0.18, 0.28, 0.14), Vector3(0, 0.88, 0.16), _take_reply)
	_show_carrier()


func capture() -> Variant:
	return {"posted": _posted, "answered": _answered, "carrier": _has_carrier}


func restore(state: Variant) -> void:
	_posted = int(state.posted)
	_answered = int(state.answered)
	_has_carrier = state.carrier
	_show_carrier()
	_expect()


func _post(player: Player) -> void:
	var held := Hands.carried(self)
	if held == null or not String(held.id) in ["letter", "postcard"]:
		Captions.say(self, "Next collection: soon. It has said that for a while.")
		return
	var said := "\n".join(PackedStringArray(held.data.get("lines", []) as Array))
	Hands.of(player).discard()
	sound("hotel_lib_slot", Vector3(0, 1.32, 0.2), -5.0)
	_posted += 1
	var hotel := Hotel.of(self)
	if hotel != null:
		hotel.tell(&"mail", {"to": addressee(said)})
	await get_tree().create_timer(0.7).timeout
	sound("hotel_lib_tube", Vector3(0, 2.4, 0.1), -8.0, 1.1)
	_expect()


## The name after "Dear", or whoever reads the mail.
static func addressee(text: String) -> String:
	var first := text.strip_edges().get_slice("\n", 0)
	if first.to_lower().begins_with("dear "):
		return first.substr(5).trim_suffix(",").strip_edges()
	return "The Evenholm"


func _expect() -> void:
	if _has_carrier or _answered >= _posted:
		return
	await get_tree().create_timer(WAIT, false).timeout
	if _has_carrier or _answered >= _posted:
		return
	sound("hotel_lib_tube", Vector3(0, 2.0, 0.1), -2.0)
	await get_tree().create_timer(1.45, false).timeout
	_has_carrier = true
	_show_carrier()


func _show_carrier() -> void:
	_carrier.visible = _has_carrier
	_door.enabled = _has_carrier
	_door.collision_layer = Interactable.LAYER if _has_carrier else 0


func _take_reply(player: Player) -> void:
	if not _has_carrier:
		return
	_has_carrier = false
	_show_carrier()
	sound("hotel_lib_drawer", Vector3(0, 0.9, 0.15), -10.0, 1.8)
	var reply := REPLIES[_answered % REPLIES.size()]
	_answered += 1
	Hands.of(player).take(HotelSheet.make("note", PackedStringArray(reply.split("\n")), &"letter", "Reply"))
	_expect()
