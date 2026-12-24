extends Prop
## The train caller's horn, on a stand by the gallery rail.

const CALLS: Array[String] = ["\"Harbor End! All aboard for Harbor End!\"", "\"Stand clear of the closing doors.\"", "\"Last car.\"", "\"Lost gloves may be claimed at Parcels.\""]

var _count := 0
var _busy := false


func _ready() -> void:
	handle("Call the train", Vector3(0.5, 0.5, 0.7), Vector3(0, 1.3, 0.1), func(_player: Player) -> void:
		if _busy:
			return
		_busy = true
		Captions.say(self, CALLS[_count % CALLS.size()])
		_count += 1
		sound("subway_megaphone", Vector3(0, 1.3, 2.0), 0.0)
		fact("subway_megaphone")
		await get_tree().create_timer(5.5).timeout
		_busy = false)
