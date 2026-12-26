extends Prop
## The kitchen range, with a kettle that takes water from a tap or a cup. The rest
## is the prop's model.

const Pieces := preload("res://game/props/mall/pieces.gd")
const BOIL := 14.0

var is_on := false
var heat := 0.0

var _ring: MeshInstance3D
var _kettle: Node3D
var _steam: MeshInstance3D
var _whistle: AudioStreamPlayer3D
var _knob: Interactable
var _said := false


func _ready() -> void:
	remember()
	_ring = cylinder(0.112, 0.008, Vector3(-0.22, 0.922, 0.08), "#ff5a24 r0.6 g2.2")
	_kettle = pivot(Vector3(-0.22, 0.925, 0.08))
	part(Pieces.of("shelter_range", "Kettle"), Vector3.ZERO, _kettle)
	_steam = lathe([Vector2(0, 0), Vector2(0.012, 0.02), Vector2(0.05, 0.2), Vector2(0, 0.26)], Vector3(-0.055, 1.05, 0.08), "#ffffff r1 a0.12")
	_whistle = loop("loop_hotel_kettle", Vector3(-0.22, 1.05, 0.08), -8.0, 20.0)
	_knob = handle("Light the range", Vector3(0.7, 0.14, 0.12), Vector3(0, 0.8, 0.36), func(_player: Player) -> void:
		is_on = not is_on
		sound("penthouse_kitchen_ignite" if is_on else "vault_tick", Vector3(0, 0.8, 0.3), -8.0)
		_said = false
		_show())
	handle("Pour from the kettle", Vector3(0.36, 0.26, 0.28), Vector3(-0.2, 1.04, 0.08), func(player: Player) -> void:
		var held := Hands.carried(self)
		if held != null and held.data.has("water"):
			held.data["water"] = 1.0
			if held.has_meta(&"water"):
				(held.get_meta(&"water") as Node3D).show()
			sound("greenhouse_tea_pour", Vector3(-0.2, 1.0, 0.1), -8.0)
			Hands.of(player).describe()
			Captions.say(self, "The water is hot." if heat > 0.7 else "The water is warm.")
		else:
			Captions.say(self, "The kettle is warm. You need a cup."))
	_show()


func capture() -> Variant:
	return is_on


func restore(state: Variant) -> void:
	is_on = bool(state)
	_show()


func _process(delta: float) -> void:
	if not is_on and heat <= 0.0:
		return
	heat = clampf(heat + delta / (BOIL if is_on else -30.0), 0.0, 1.0)
	_steam.visible = heat > 0.8
	_steam.scale = Vector3.ONE * (0.8 + 0.2 * sin(Time.get_ticks_msec() / 130.0))
	if is_on and heat >= 1.0:
		if not _whistle.playing:
			_whistle.play()
		if not _said:
			_said = true
			Captions.say(self, "The kettle is boiling.")
	elif _whistle.playing and not is_on:
		_whistle.stop()


func _show() -> void:
	_ring.visible = is_on
	_steam.visible = heat > 0.8
	_knob.prompt = "Turn off the range" if is_on else "Light the range"
	if not is_on:
		_whistle.stop()
