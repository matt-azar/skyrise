class_name MobyShipBoats
extends Prop
## The four whaleboats on their davits. The south one amidships is away while the chase is on.

## Where each hangs: along the ship, height of its waterline, and out from the middle of the deck.
const PLACES: Dictionary[String, Vector3] = {
	"South1": Vector3(-10, 0.62, 4.73), "South2": Vector3(-2, 0.62, 4.73), "South3": Vector3(6, 0.62, 4.73),
	"North": Vector3(4, 2.34, -4.72),
}
const CHASER := "South2" ## The one that is lowered.

var boats: Dictionary[String, MeshInstance3D] = {}


func _ready() -> void:
	for id: String in PLACES:
		var boat := part(MobyShipGear.mesh("Boat", "boat_still"), PLACES[id])
		boat.name = id
		boat.rotation.y = -PI / 2.0
		boats[id] = boat
	var ship := Pequod.of(self)
	if ship != null:
		ship.news.connect(func(what: StringName, _about: Dictionary) -> void:
			if what == &"lowered" or what == &"returned":
				boats[CHASER].visible = what == &"returned")
