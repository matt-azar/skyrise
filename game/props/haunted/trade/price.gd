extends Prop
## A price card on a stand, for an entry of "caskets" in data/haunted_trade.json.

@export var model := "commuter"


func _ready() -> void:
	var facts: Dictionary = HauntedService.data().caskets[model]
	var card := pivot(Vector3(0, 1.105, 0.018))
	card.rotation.x = deg_to_rad(-28.0)
	var ink := Color("241a1c")
	words(facts.name, 0.032, Vector3(0, 0.075, 0), ink, "serif_bold", card)
	words(facts.copy, 0.0165, Vector3(0, 0.0, 0), ink, "serif", card)
	words(facts.price, 0.034, Vector3(0, -0.078, 0), Color("6a2030"), "serif_bold", card)
