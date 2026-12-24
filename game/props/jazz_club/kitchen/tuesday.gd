class_name LullKitchenTuesday
extends Prop
## A plate under a cover on the warm shelf over the range. The cover can be lifted. It holds
## what the list on the wall gives for one of the names there, and nothing says so.

var _cover: Node3D
var _busy := false


func _ready() -> void:
	var plate := LullKitchenPlate.new({"foods": [{"id": "waffle", "done": 1.0}, {"id": "chicken", "kind": "dark", "done": 1.0}]})
	add_child(plate)
	_cover = pivot(Vector3(0, 0.02, 0))
	part(PenthouseLarder.cached("lull_cover", func() -> Mesh: return PenthouseLarder.gather([
		[PenthouseLarder.turned([Vector2(0.122, 0), Vector2(0.126, 0.002), Vector2(0.124, 0.03), Vector2(0.105, 0.075), Vector2(0.06, 0.1), Vector2(0, 0.107)], "#c9c8c4 r0.18 m0.95", 30), Vector3.ZERO], [PenthouseLarder.orb(Vector3(0.026, 0.024, 0.026), "#d9694f r0.35", 12), Vector3(0, 0.118, 0)]])), Vector3.ZERO, _cover)
	handle("Lift the cover", Vector3(0.27, 0.18, 0.27), Vector3(0, 0.08, 0), func(_player: Player) -> void:
		if _busy:
			return
		_busy = true
		sound("penthouse_kitchen_dome", Vector3(0, 0.1, 0), -14.0)
		var steam := LullKitchenRange.wisp(self, Vector3(0, 0.08, 0), 0.05, 10)
		steam.emitting = true
		var lift := create_tween().set_trans(Tween.TRANS_SINE)
		lift.tween_property(_cover, "position", Vector3(0, 0.17, -0.02), 0.4)
		lift.tween_interval(2.4)
		lift.tween_property(_cover, "position", Vector3(0, 0.02, 0), 0.4)
		lift.tween_callback(func() -> void:
			sound("jazz_kitchen_plate", Vector3(0, 0.05, 0), -18.0)
			steam.queue_free()
			_busy = false)
		Captions.say(self, "A waffle and a chicken leg. The plate is warm.", 4.0))
	Blocks.light_from_probes(self)
