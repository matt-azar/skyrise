extends Prop
## A tap on a water drum. It fills a cup, or runs into the pan.

@export var at := Vector3(0, 0.42, 0.31)

var _stream: MeshInstance3D
var _busy := false


func _ready() -> void:
	tube([at + Vector3(0, 0, -0.02), at + Vector3(0, 0, 0.07), at + Vector3(0, -0.04, 0.09)], 0.012, "hotel_brass")
	box(Vector3(0.05, 0.012, 0.012), at + Vector3(0, 0.03, 0.05), "#c23a2c r0.4")
	_stream = cylinder(0.005, at.y - 0.05, Vector3(at.x, (at.y - 0.05) / 2.0, at.z + 0.09), "#d8ecf4 r0.05 a0.5")
	_stream.hide()
	cylinder(0.12, 0.03, Vector3(at.x, 0.016, at.z + 0.1), "metal")
	handle("Open the tap", Vector3(0.24, 0.3, 0.24), at + Vector3(0, 0, 0.06), func(player: Player) -> void:
		if _busy:
			return
		_busy = true
		_stream.show()
		sound("glug", at, -8.0, 0.8)
		var item := Hands.carried(self)
		if item != null and item.data.has("water"):
			item.data["water"] = 1.0
			item.data["filled"] = true
			if item.has_meta(&"water"):
				(item.get_meta(&"water") as Node3D).show()
			Hands.of(player).describe()
			Captions.say(self, "One cup. That leaves plenty.")
		else:
			Captions.say(self, "Clear and cold. A cup would help.")
		await get_tree().create_timer(1.3, false).timeout
		_stream.hide()
		_busy = false)
