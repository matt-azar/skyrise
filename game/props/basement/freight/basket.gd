class_name FreightBasket
extends Prop
## Where the chute marked NO SUCH FLOOR comes out: a canvas bin in the dead
## letter office. It keeps the last few things that were sent there.

const MOST := 5
const SPOTS: Array[Vector3] = [Vector3(-0.2, 0.42, -0.12), Vector3(0.18, 0.42, 0.1), Vector3(0.12, 0.44, -0.2), Vector3(-0.2, 0.46, 0.16), Vector3(0.0, 0.56, 0.0)]

var _spots: Array[FreightSpot] = []


func _ready() -> void:
	remember()
	for at: Vector3 in SPOTS:
		var spot := FreightSpot.add(self, at, Vector3(0.36, 0.3, 0.3), "Drop %s in")
		_spots.append(spot)
	FloorManager.when_complete(_listen)


func capture() -> Variant:
	return _spots.map(func(spot: FreightSpot) -> Dictionary: return spot.capture())


func restore(state: Variant) -> void:
	for i: int in MOST:
		_spots[i].restore(state[i])


func count() -> int:
	return _spots.filter(func(spot: FreightSpot) -> bool: return spot.item != null).size()


func receive(item: Held) -> void:
	for spot: FreightSpot in _spots:
		if spot.item == null:
			spot.put(item)
			sound("freight_thud", spot.position, -2.0)
			return
	_spots[0].clear()
	_spots[0].put(item)


func _listen() -> void:
	var belts := get_tree().get_first_node_in_group(&"freight_belts") as FreightBelts
	if belts != null:
		belts.arrived.connect(func(_branch: int, item: Held) -> void:
			if item.get_parent() == null:
				receive(item))
