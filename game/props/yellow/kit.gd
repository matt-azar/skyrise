extends YellowProp
## A surveyor's open case: a laser measure, a roll of tape, a night-light and a floor plan
## on a clipboard. Each comes back to its place in the foam when it is let go of elsewhere
## and nobody is looking.

const PLACES: Dictionary[String, Vector3] = {
	"measure": Vector3(-0.19, 0.075, 0.03), "tape": Vector3(0.0, 0.075, 0.05), "night_light": Vector3(0.17, 0.075, 0.05),
}

var _shown: Dictionary[String, Node3D] = {}
var _handles: Dictionary[String, Interactable] = {}


func _ready() -> void:
	box(Vector3(0.56, 0.012, 0.36), Vector3(0, 0.006, 0), "#3a3a34 r0.4")
	for side: float in [-1.0, 1.0]:
		box(Vector3(0.012, 0.09, 0.36), Vector3(side * 0.274, 0.045, 0), "#3a3a34 r0.4")
		box(Vector3(0.56, 0.09, 0.012), Vector3(0, 0.045, side * 0.174), "#3a3a34 r0.4")
	box(Vector3(0.536, 0.05, 0.336), Vector3(0, 0.037, 0), "#57523f r1.0")
	var lid := pivot(Vector3(0, 0.09, -0.18))
	lid.rotation.x = -1.75 + PI / 2.0
	box(Vector3(0.56, 0.36, 0.012), Vector3(0, 0.18, -0.03), "#3a3a34 r0.4", lid)
	box(Vector3(0.53, 0.33, 0.02), Vector3(0, 0.18, -0.016), "#57523f r1.0", lid)
	label("PROPERTY OF THE SURVEYOR", 0.017, Vector3(0, 0.22, -0.005), Color("d8c98e"), "sign", lid)
	label("Please do not measure twice.", 0.014, Vector3(0, 0.19, -0.005), Color("c8ba86"), "typed", lid)
	for id: String in PLACES:
		var item := YellowTools.make(id)
		item.position = PLACES[id]
		add_child(item)
		_shown[id] = item
		_handles[id] = handle("Take the " + item.title.to_lower(), Vector3(0.15, 0.12, 0.2), PLACES[id] + Vector3(0, 0.03, 0), func(by: Player) -> void: _take(id, by))
	every(3.0, _tidy)


func _take(id: String, by: Player) -> void:
	_shown[id].hide()
	_handles[id].enabled = false
	sound("yellow_foam", Vector3(0, 0.1, 0), -14.0)
	give(by, YellowTools.make(id))


## A tool lying about finds its own way back.
func _tidy() -> void:
	var floors := FloorManager.containing(self)
	if floors == null or player_distance() < 3.0 or not is_unseen(Vector3(0, 0.12, 0)):
		return
	for id: String in PLACES:
		if _shown[id].visible or Hands.has(self, "yellow_" + id):
			continue
		if YellowTools.is_in_use(self, id):
			continue
		for node: Node in floors.floor_root.find_children("Dropped*", "RigidBody3D", false, false):
			var lost := node as Hands.Dropped
			if lost.item.id == StringName("yellow_" + id):
				if yellow().is_seen(lost.global_position + Vector3.UP * 0.05):
					return
				lost.queue_free()
		_shown[id].show()
		_handles[id].enabled = true
