extends Prop
## An electric kettle on its base, and a tin of tea. The kettle is carried to
## the tap. A mug held out to it, once it has boiled, gets tea.

const BASE := Vector3(0, 0.03, 0)
const SECONDS := 9.0

var water := 0.6
var heat := 0.0
var on := false

var _kettle: Held
var _switch: Interactable
var _body: Interactable
var _light: MeshInstance3D
var _boil: AudioStreamPlayer3D
var _steam: CPUParticles3D


func _ready() -> void:
	remember()
	_light = box(Vector3(0.03, 0.012, 0.004), Vector3(0, 0.016, 0.108), "#3a2c18 r0.3")
	_body = handle("", Vector3(0.24, 0.27, 0.2), BASE + Vector3(0, 0.14, 0), _use_kettle)
	_body.name = "Kettle"
	_switch = handle("", Vector3(0.2, 0.05, 0.05), Vector3(0, 0.016, 0.125), func(_player: Player) -> void: switch_to(not on))
	_switch.name = "Switch"
	_boil = loop("loop_security_break_boil", BASE, -20.0, 9.0)
	_steam = CPUParticles3D.new()
	_steam.emitting = false
	_steam.amount = 10
	_steam.lifetime = 1.4
	_steam.direction = Vector3.UP
	_steam.spread = 12.0
	_steam.gravity = Vector3(0, 0.12, 0)
	_steam.initial_velocity_min = 0.12
	_steam.initial_velocity_max = 0.22
	_steam.mesh = Blocks.box_mesh(Vector3(0.018, 0.018, 0.018), "#ffffff r1 a0.1")
	_steam.position = Vector3(0.09, 0.2, 0)
	add_child(_steam)
	_set_kettle(_make())
	_refresh()


func capture() -> Variant:
	if _kettle != null:
		water = float(_kettle.data.water)
	return {"water": water}


func restore(state: Variant) -> void:
	water = float(state.get("water", 0.6))
	if _kettle != null:
		_kettle.data["water"] = water


func _make() -> Held:
	var made := Held.new(&"kettle", "Kettle", Vector3(0.2, 0.24, 0.17))
	var joined := Office80Weld.new()
	joined.lathe([Vector2(0, 0), Vector2(0.078, 0), Vector2(0.082, 0.01), Vector2(0.074, 0.1), Vector2(0.056, 0.16), Vector2(0.03, 0.172), Vector2(0, 0.174)], Vector3.ZERO, "#c9ced0 r0.18 m0.85")
	joined.tube(PackedVector3Array([Vector3(0.068, 0.07, 0), Vector3(0.1, 0.1, 0), Vector3(0.118, 0.15, 0)]), 0.013, "#c9ced0 r0.18 m0.85")
	joined.tube(PackedVector3Array([Vector3(-0.05, 0.155, 0), Vector3(-0.055, 0.21, 0), Vector3(0, 0.228, 0), Vector3(0.05, 0.21, 0), Vector3(0.045, 0.16, 0)]), 0.009, "#15120f r0.3")
	joined.lathe([Vector2(0.008, 0), Vector2(0.012, 0.01), Vector2(0, 0.02)], Vector3(0, 0.172, 0), "#15120f r0.3")
	var node := MeshInstance3D.new()
	node.mesh = joined.done()
	made.add_child(node)
	made.data = {"water": water, "heat": 0.0, "metal": true}
	return made


func _set_kettle(held: Held) -> void:
	_kettle = held
	add_child(held)
	held.transform = Transform3D(Basis.IDENTITY, BASE)
	Blocks.light_from_probes(held)


func switch_to(now: bool) -> void:
	if now and (_kettle == null or float(_kettle.data.water) < 0.1):
		sound("security_break_pop", BASE, -6.0)
		Captions.say(self, "There is no kettle on it." if _kettle == null else "The kettle is empty. It knows, and switches itself off.")
		return
	on = now
	sound("security_break_pop", BASE, -10.0, 1.1)
	(_light.mesh as BoxMesh).material = Blocks.material("#ff7a30 g2.4" if on else "#3a2c18 r0.3")
	_boil.playing = on
	_refresh()


func _use_kettle(player: Player) -> void:
	var hands := Hands.of(player)
	var held := hands.item
	if _kettle == null:
		if held != null and held.id == &"kettle":
			_set_kettle(hands.give())
			_kettle.data["heat"] = 0.0
		elif held == null:
			_set_kettle(_make()) # It was left somewhere. Here it is.
			Captions.say(self, "It is back on its base. You didn't see it move.")
	elif held is SecurityMug:
		var mug := held as SecurityMug
		if float(_kettle.data.heat) < 1.0:
			Captions.say(self, "Not hot yet." if on else "The water is cold. Switch it on.")
		elif float(_kettle.data.water) < 0.1:
			Captions.say(self, "Empty.")
		else:
			_kettle.data["water"] = float(_kettle.data.water) - 0.2
			sound("radio_pour", BASE, -6.0)
			mug.pour_tea()
			hands.describe()
			Captions.say(self, "Tea. The bag is on a string, and the string is very long.")
	else:
		if on:
			switch_to(false)
		var out := _kettle
		_kettle = null
		remove_child(out)
		_steam.emitting = false
		hands.take(out)
	sound("clink", BASE, -16.0, 0.7)
	_refresh()


func _process(delta: float) -> void:
	_refresh()
	if not on or _kettle == null:
		return
	heat = minf(float(_kettle.data.heat) + delta / SECONDS, 1.0)
	_kettle.data["heat"] = heat
	_boil.volume_db = lerpf(-24.0, -10.0, heat)
	if heat >= 1.0:
		switch_to(false)
		_steam.emitting = true


func _refresh() -> void:
	var held := Hands.carried(self) if is_inside_tree() else null
	_switch.prompt = "Switch the kettle off" if on else "Switch the kettle on"
	if _kettle == null:
		_body.prompt = "Put the kettle back" if held != null and held.id == &"kettle" else "Look for the kettle"
	elif held is SecurityMug:
		_body.prompt = "Make tea"
	else:
		_body.prompt = "Take the kettle"
	_body.enabled = _kettle != null or held == null or held.id == &"kettle"
