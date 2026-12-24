extends Prop
## A wine cooler. There is always one more bottle in the ice.

const LINES: PackedStringArray = ["Straight from the bottle. Nobody saw.", "", "It is a very good year. The label doesn't say which.", ""]

var _bottle: Node3D
var _handle: Interactable


func _ready() -> void:
	_bottle = make_bottle()
	add_child(_bottle)
	_bottle.position = Vector3(0.01, 0.63, 0)
	_bottle.rotation = Vector3(0.12, 0.5, -0.24)
	_handle = handle("Take the champagne", Vector3(0.26, 0.42, 0.26), Vector3(0.03, 0.85, 0), _take)
	Blocks.light_from_probes(self)


static func make_bottle() -> Node3D:
	var root := Node3D.new()
	var models := (load("res://art/models/wine_bottles_01/wine_bottles_01.gltf") as PackedScene).instantiate()
	var one := models.get_node(^"wine_bottles_01_champagne") as Node3D
	models.remove_child(one)
	one.owner = null
	one.position = Vector3.ZERO
	root.add_child(one)
	models.free()
	return root


func _take(player: Player) -> void:
	_bottle.hide()
	_handle.enabled = false
	sound("ice_drop", Vector3(0, 0.7, 0), -10.0, 0.8)
	var held := Held.new(&"champagne", "Evenholm Brut", Vector3(0.09, 0.32, 0.09))
	held.add_child(make_bottle())
	held.pose = Transform3D(Basis.from_euler(Vector3(0.1, 0.4, 0.12)), Vector3(0.2, -0.36, -0.5))
	held.verb = "Pop the cork"
	held.data = {"sips": -1}
	held.on_use = func(by: Player) -> void:
		held.data.sips += 1
		var sips: int = held.data.sips
		if sips == 0:
			Sounds.play(by.camera, "hotel_cork", Vector3(0, 0, -0.4), -4.0)
			held.verb = "Drink"
		else:
			Sounds.play(by.camera, "slurp", Vector3(0, -0.1, -0.3), -16.0, 0.85)
			var line := LINES[(sips - 1) % LINES.size()]
			if not line.is_empty():
				Captions.say(by, line)
			HotelBarGlow.warm(by, 0.15)
			if sips >= 6:
				held.title = "Empty bottle"
				held.verb = ""
		Hands.of(by).describe()
	Hands.of(player).take(held)
	_replace_unseen()


func _replace_unseen() -> void:
	var away := 0.0
	while away < 5.0:
		await get_tree().create_timer(0.5, false).timeout
		if not is_inside_tree():
			return
		var hotel := Hotel.of(self)
		away = 0.0 if hotel != null and hotel.is_watched(global_position + Vector3.UP * 0.9) else away + 0.5
	_bottle.show()
	_handle.enabled = true
