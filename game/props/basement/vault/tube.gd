class_name VaultTube
extends Prop
## One end of the bank's pneumatic tube. A carrier sent from here drops into the
## other end, and a while later it is sent back, with an answer in it.

const REPLIES: Array[String] = [
	"The slip reads: Received. Please sit down.",
	"The slip reads: We have no window 7.",
	"The slip reads: Funds are sufficient. Which funds?",
	"The slip reads: Who is this? Where is Dora?",
	"The slip reads: Stop sending empties. They are not empty.",
	"The slip reads: Closed. Same as every day.",
]
const TRAVEL := 2.6
const THINKS := 7.0

@export var title := "Window 7"

var sent := 0

var _carrier: Node3D
var _handle: Interactable
## "ready", "away", "back" (with a slip in it) or "empty" (the far end).
var _state := "ready"


func _ready() -> void:
	remember()
	add_to_group(&"vault_tubes")
	cylinder(0.075, 2.2, Vector3(0, 2.05, 0.09), "vault_bronze")
	cylinder(0.095, 0.05, Vector3(0, 0.95, 0.09), "vault_bronze")
	cylinder(0.095, 0.04, Vector3(0, 1.32, 0.09), "vault_bronze")
	box(Vector3(0.26, 0.03, 0.24), Vector3(0, 0.64, 0.12), "vault_bronze")
	box(Vector3(0.2, 0.4, 0.02), Vector3(0, 0.82, 0.01), "vault_bronze")
	words(title.to_upper(), 0.026, Vector3(0, 1.4, 0.168), Color("f0dcae"), "serif_bold")
	BarMesh.merge(self)
	_carrier = pivot(Vector3(0, 0.78, 0.12))
	cylinder(0.05, 0.2, Vector3.ZERO, "#8c6a35 r0.3 m0.8", _carrier)
	for side: float in [-1.0, 1.0]:
		cylinder(0.058, 0.03, Vector3(0, side * 0.1, 0), "#3a2a22 r0.8", _carrier)
	_handle = handle("", Vector3(0.28, 0.7, 0.28), Vector3(0, 0.9, 0.12), _on_used)
	_show()


func capture() -> Variant:
	return sent


func restore(state: Variant) -> void:
	sent = int(state)


func _on_used(_player: Player) -> void:
	match _state:
		"ready":
			_send()
		"back":
			sound("bowling_paper", Vector3(0, 0.8, 0.1), -8.0)
			Captions.say(self, REPLIES[(sent - 1) % REPLIES.size()], 4.0)
			_state = "ready"
			_show()


func _send() -> void:
	sent += 1
	_state = "away"
	_show()
	sound("vault_tube_send", Vector3(0, 1.4, 0.1), -4.0)
	var there := _other()
	await get_tree().create_timer(TRAVEL, false).timeout
	if there != null:
		there._arrive("empty")
	await get_tree().create_timer(THINKS, false).timeout
	if there != null:
		there._leave()
	await get_tree().create_timer(TRAVEL, false).timeout
	_arrive("back")
	Captions.say(self, "Something drops into the tube.", 2.0)


func _arrive(as_state: String) -> void:
	_state = as_state
	sound("vault_tube_arrive", Vector3(0, 1.0, 0.1), -4.0)
	_show()


func _leave() -> void:
	_state = "ready"
	sound("vault_tube_send", Vector3(0, 1.4, 0.1), -4.0)
	_show()


func _other() -> VaultTube:
	for node: Node in get_tree().get_nodes_in_group(&"vault_tubes"):
		if node != self:
			return node as VaultTube
	return null


func _show() -> void:
	_carrier.visible = _state != "away"
	_carrier.position.y = 0.78
	_handle.enabled = _state == "ready" or _state == "back"
	_handle.prompt = "Send the carrier" if _state == "ready" else "Open the carrier"
