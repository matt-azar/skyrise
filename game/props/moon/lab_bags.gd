extends Prop
## Sample bags with tongs, on a rack in the laboratory and on the carrier by the porch.

@export var outside := false

var _rocks: MoonLabRocks
var _handle: Interactable
var _bags: Array[Node3D] = []


func _ready() -> void:
	outside = global_position.z > 10.0 + MoonBase.middle.z
	_handle = handle("Take a sample bag and tongs", Vector3(0.6, 0.55, 0.3) if not outside else Vector3(0.8, 0.5, 0.46), Vector3(0, 1.35, 0.1) if not outside else Vector3(0, 0.95, 0), _use)
	FloorManager.when_complete(_join)
	if outside:
		words("SAMPLES", 0.05, Vector3(0, 0.38, 0.223), Color("2a2d2e"), "sign")
		MoonBase.outdoors(self)


func _join() -> void:
	_rocks = MoonLabRocks.of(self)
	if _rocks == null:
		return
	for i: int in 2:
		var bag := _rocks.new_bag()
		bag.position = Vector3(-0.2 + i * 0.4, 1.3, 0.08) if not outside else Vector3(-0.2 + i * 0.4, 0.72, 0)
		add_child(bag)
		_bags.append(bag)
	if outside:
		MoonBase.outdoors(self)
	_rocks.hands_changed.connect(_describe)
	_describe()


func _describe() -> void:
	var has := Hands.has(self, String(MoonLabRocks.BAG))
	_bags[1].visible = not has
	_handle.prompt = "Put the bag back" if has else "Take a sample bag and tongs"


func _use(player: Player) -> void:
	if _rocks == null:
		return
	var in_hand := _rocks.carried()
	if Hands.has(self, String(MoonLabRocks.BAG)):
		if in_hand.is_empty():
			Hands.of(player).discard()
			sound("hotel_coat", Vector3(0, 1.3, 0), -10.0)
		else:
			Captions.say(self, "There are rocks in it. Empty it onto the sorting table.")
		return
	var bag := _rocks.new_bag()
	if not in_hand.is_empty(): # The one in hand goes straight in.
		_rocks.take_from(player, in_hand[0])
		(bag.data["rocks"] as Array).append(in_hand[0])
		_rocks.fill_bag(bag)
	Hands.of(player).take(bag)
	sound("hotel_coat", Vector3(0, 1.3, 0), -10.0)
