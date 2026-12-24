extends Prop
## Kickboards, pull buoys and balls. Take one, or bring one back.

const PLACES: Dictionary[String, Array] = {
	"kickboard": [Vector3(-0.72, 0.66, 0), Vector3(0.075, 0, 0), 9],
	"buoy": [Vector3(-0.62, 0.135, 0.02), Vector3(0.3, 0, 0), 3],
	"ball": [Vector3(0.42, 0.135, 0.02), Vector3(0.24, 0, 0), 2],
}

var _shown: Dictionary[String, Array] = {}


func _ready() -> void:
	words("BRING THEM BACK DRY", 0.05, Vector3(0, 1.17, -0.18), Color("f1ece0"), "round")
	for id: String in PLACES:
		var place: Array = PLACES[id]
		var all: Array = []
		for i: int in int(place[2]):
			var thing := GymPoolGear.make(id, i)
			thing.position = place[0] + place[1] * i
			if id == "kickboard":
				thing.rotation_degrees = Vector3(0, 90, 90)
				thing.rotation = Basis(Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0)).orthonormalized().get_euler()
				thing.position += Vector3(0, 0.23, 0)
			add_child(thing)
			Blocks.light_from_probes(thing)
			all.append(thing)
		_shown[id] = all
		var wide: float = maxf((place[1] as Vector3).x * int(place[2]), 0.3)
		var middle: Vector3 = place[0] + Vector3((place[1] as Vector3).x * (int(place[2]) - 1) / 2.0, 0.22 if id == "kickboard" else 0.09, 0.05)
		var title: String = all[0].title.to_lower()
		handle("Take a " + title, Vector3(wide, 0.42 if id == "kickboard" else 0.22, 0.44), middle, _on_used.bind(id))


func _on_used(player: Player, id: String) -> void:
	var hands := Hands.of(player)
	var all: Array = _shown[id]
	if hands.item != null and hands.item.id == (all[0] as Held).id:
		hands.discard()
		for thing: Held in all:
			if not thing.visible:
				thing.show()
				break
		sound("gym_pool_click", Vector3(0, 0.6, 0), -10.0)
		return
	for i: int in range(all.size() - 1, -1, -1):
		var thing := all[i] as Held
		if thing.visible:
			thing.hide()
			hands.take(GymPoolGear.make(id, i))
			sound("gym_pool_click", Vector3(0, 0.6, 0), -10.0)
			return
	Captions.say(self, "They are all in the water.")
