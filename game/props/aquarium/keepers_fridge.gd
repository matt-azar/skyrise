extends Prop
## The food refrigerator. Behind its doors stand four buckets, one for each food.

const DOOR := preload("res://game/props/aquarium/keepers_door.gd")
## Where each bucket stands.
const PLACES: Dictionary[StringName, Vector3] = {
	&"shrimp": Vector3(-0.62, 1.12, 0.08), &"squid": Vector3(-0.28, 1.12, 0.08),
	&"sardines": Vector3(0.28, 1.12, 0.08), &"greens": Vector3(0.62, 1.12, 0.08),
}

var _buckets: Dictionary[StringName, Node3D] = {}
var _light: OmniLight3D
var _doors: Array[Prop] = []


func _ready() -> void:
	for side: int in 2:
		var door := DOOR.new() as Prop
		door.name = ["DoorLeft", "DoorRight"][side]
		door.set(&"door", Vector3(0.99, 1.96, 0.055))
		door.set(&"at", Vector3(-0.5 + side, 1.1, 0.405))
		door.set(&"material", "steel")
		door.set(&"right", side == 1)
		door.set(&"title", "the refrigerator")
		door.set(&"porthole", true)
		door.set(&"angle", 112.0)
		add_child(door)
		door.connect(&"moved", _on_moved)
		_doors.append(door)
	_light = lamp(Vector3(0, 1.95, 0.2), Color("dff2ff"), 1.1, 2.6)
	_light.hide()
	for food: StringName in PLACES:
		var bucket := KeepersKit.bucket_model(food, KeepersKit.PORTIONS)
		bucket.position = PLACES[food]
		bucket.rotation.y = 0.3 * sin(PLACES[food].x * 9.0)
		add_child(bucket)
		bucket.hide()
		_buckets[food] = bucket
		var tag := words(String(food).to_upper(), 0.03, PLACES[food] + Vector3(0, -0.012, 0.215), Color("173833"), "sign")
		tag.shaded = true
		var grab := handle("Take the " + food, Vector3(0.28, 0.3, 0.28), PLACES[food] + Vector3(0, 0.12, 0), _take.bind(food))
		grab.name = String(food).capitalize()
	var bowl := handle("Look in the bowl", Vector3(0.24, 0.14, 0.24), Vector3(0.72, 1.66, 0.05), func(_player: Player) -> void:
		Captions.say(self, "It says 9 on the side. Washed, and put back."))
	bowl.name = "Bowl"
	words("9", 0.045, Vector3(0.72, 1.632, 0.142), Color("2c5a50"), "hand")
	words("KEEP SHUT. THEY COUNT ON IT.", 0.05, Vector3(0, 2.31, 0.153), Color("f0f4ee"), "sign")
	loop("loop_freezer", Vector3(0, 2.2, 0), -22.0, 6.0).autoplay = true


func _process(_delta: float) -> void:
	if not _light.visible:
		return
	var carried := KeepersKit.carried_food(self)
	for food: StringName in _buckets:
		_buckets[food].visible = food != carried


func _on_moved(_open: bool) -> void:
	if _light != null:
		_light.visible = _doors.any(func(door: Prop) -> bool: return door.get(&"is_open"))
		for bucket: Node3D in _buckets.values(): # Nothing to draw behind shut doors.
			bucket.visible = _light.visible


## Swaps whatever bucket the player carries for a full one.
func _take(player: Player, food: StringName) -> void:
	var hands := Hands.of(player)
	sound("aquarium_hatch", PLACES[food], -14.0, 1.4)
	if hands.item != null and hands.item.data.has("portions"):
		var same := KeepersKit.carried_food(self) == food
		hands.discard()
		if same:
			return
	hands.take(KeepersKit.bucket(food))
	fact("aquarium_food_taken")
