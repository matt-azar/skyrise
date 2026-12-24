class_name FeatureLocker
extends Prop
## A film exchange's delivery locker with a wall telephone. Call to order the
## feature. The dial shows it coming, then the can is behind the door.
##
## The origin is on the floor. It faces +Z, with its back to the wall.

@export var film := "bat_whispers"

const PHONE := Vector3(0.3, 1.38, 0.2)
const DIAL := Vector3(0.3, 0.98, 0.185)
const SHELF := Vector3(-0.2, 1.02, 0.0)
const SURE := 9.0 # Seconds to say yes.

var _feature: Feature
var _phone: Interactable
var _slot: Interactable
var _door: Node3D
var _can: Node3D
var _needle: Node3D
var _receiver: Node3D
var _slip: Label3D
var _lamp: StandardMaterial3D
var _light: OmniLight3D
var _in := true # The can is in the locker, once the film has come.
var _asked := 0.0 # Counts down while waiting for a yes.
var _talking := 0.0


func _ready() -> void:
	remember()
	_feature = Feature.order(film)
	_build()
	Blocks.light_from_probes(self)
	_feature.changed.connect(_on_changed)
	_update()
	_door.rotation.y = _door_turn()


func _build() -> void:
	words("FILM EXCHANGE", 0.075, Vector3(0, 1.79, 0.186), Color(0.93, 0.78, 0.45), "deco")
	# The telephone: a walnut box with bells, a mouthpiece and a receiver on its hook.
	rounded(Vector3(0.22, 0.36, 0.1), 0.012, PHONE + Vector3(0, 0, 0.03), "walnut")
	for side: float in [-1.0, 1.0]:
		ball(0.034, PHONE + Vector3(side * 0.045, 0.125, 0.09), "brass")
	cylinder(0.014, 0.09, PHONE + Vector3(0, 0.01, 0.12), "metal_dark").rotation.x = PI / 2.0
	var cup: Array[Vector2] = [Vector2(0.014, 0), Vector2(0.02, 0.015), Vector2(0.038, 0.045), Vector2(0.034, 0.045), Vector2(0.012, 0.012)]
	lathe(cup, PHONE + Vector3(0, 0.01, 0.155), "plastic_black").rotation.x = PI / 2.0
	box(Vector3(0.05, 0.012, 0.014), PHONE + Vector3(-0.13, 0.055, 0.04), "brass")
	_receiver = pivot(PHONE + Vector3(-0.15, 0.06, 0.045))
	cylinder(0.014, 0.15, Vector3(0, -0.055, 0), "plastic_black", _receiver)
	cylinder(0.028, 0.03, Vector3(0, 0.03, 0), "plastic_black", _receiver)
	tube([PHONE + Vector3(-0.15, -0.07, 0.045), PHONE + Vector3(-0.14, -0.21, 0.05), PHONE + Vector3(-0.08, -0.24, 0.04),
			PHONE + Vector3(-0.05, -0.17, 0.03)], 0.004, "#1a1412 r0.8")
	# The dial.
	cylinder(0.088, 0.02, DIAL + Vector3(0, 0, 0.0), "brass").rotation.x = PI / 2.0
	cylinder(0.078, 0.022, DIAL + Vector3(0, 0, 0.001), "#e9dfc4 r0.7").rotation.x = PI / 2.0
	for i: int in 11:
		var turn := _needle_turn(i / 10.0)
		var mark := box(Vector3(0.003, 0.014 if i % 5 == 0 else 0.008, 0.001), DIAL + Vector3(-sin(turn), cos(turn), 0) * 0.066 + Vector3(0, 0, 0.013), "#1a1412 r0.8")
		mark.rotation.z = turn
	_needle = pivot(DIAL + Vector3(0, 0, 0.015))
	box(Vector3(0.004, 0.062, 0.002), Vector3(0, 0.026, 0), "#8d1414 r0.4", _needle)
	cylinder(0.007, 0.006, Vector3.ZERO, "brass", _needle).rotation.x = PI / 2.0
	_slip = words("", 0.026, DIAL + Vector3(0, -0.185, 0.0), Color(0.93, 0.85, 0.66), "typed")
	_slip.line_spacing = 6.0
	# The compartment: a can standing on its edge, a small lamp and the door.
	_can = pivot(SHELF + Vector3(0, 0.2, 0.0))
	_can.rotation.x = deg_to_rad(80)
	_can.add_child(Reels.can(film))
	_light = lamp(SHELF + Vector3(0, 0.4, 0.1), Color(1.0, 0.8, 0.55), 0.5, 0.7)
	_door = pivot(SHELF + Vector3(-0.235, 0.215, 0.18))
	box(Vector3(0.47, 0.45, 0.02), Vector3(0.235, 0, 0), "metal_dark", _door)
	box(Vector3(0.41, 0.39, 0.006), Vector3(0.235, 0, 0.011), "#3d4a43 r0.45 m0.4", _door)
	box(Vector3(0.018, 0.1, 0.03), Vector3(0.42, 0, 0.03), "chrome", _door)
	words("PRINTS", 0.04, Vector3(0.21, 0.08, 0.0155), Color(0.93, 0.78, 0.45), "deco", _door)
	_lamp = StandardMaterial3D.new()
	_lamp.albedo_color = Color(0.25, 0.05, 0.03)
	_lamp.emission_enabled = true
	var bulb := ball(0.016, Vector3(-0.2, 1.545, 0.185), "chrome")
	bulb.material_override = _lamp
	_phone = handle("", Vector3(0.38, 0.72, 0.16), Vector3(0.3, 1.23, 0.24), func(_by: Player) -> void: _call())
	_slot = handle("", Vector3(0.46, 0.46, 0.14), SHELF + Vector3(0, 0.215, 0.14), _use_slot)


func _call() -> void:
	if Feature.is_here(film) and _feature.stage == Feature.DONE:
		Captions.say(self, "\"Your film is in the locker.\"" if _in else "\"You already have that one.\"")
	elif _feature.is_busy():
		_feature.cancel()
		Captions.say(self, "\"Order stopped. We'll keep your place.\"")
	elif _asked <= 0.0:
		_asked = SURE
		Captions.say(self, "\"Film exchange. %s is a %d MB download, and it stays on this computer. Shall we send it?\"" \
				% [Theater.reel_title(film), Feature.megabytes(film)], SURE)
	else:
		_asked = 0.0
		_feature.start()
		if _feature.is_busy():
			Captions.say(self, "\"It's on its way. Watch the dial.\"")
	_talking = 1.6
	sound("switch", PHONE, -12.0)
	_update()


func _use_slot(player: Player) -> void:
	var theater := Theater.of(self)
	if _in:
		_in = false
		Hands.of(player).take(Reels.held(film))
		fact("feature_reel")
	elif Reels.carried(self) == film:
		Hands.of(player).discard()
		_in = true
	elif theater != null and theater.reel == film:
		Captions.say(self, "That one is on the projector.")
	else: # Put down somewhere. It finds its way back.
		_in = true
	sound("film_can", SHELF, -10.0)
	_update()


func _on_changed() -> void:
	match _feature.stage:
		Feature.DONE:
			_in = true
			sound("order_bell", PHONE, -8.0)
			Captions.say(self, "%s is in the film locker." % Theater.reel_title(film))
		Feature.STOPPED:
			Captions.say(self, _feature.trouble)
	_update()


func _update() -> void:
	var here := _feature.stage == Feature.DONE
	_can.visible = here and _in
	_light.visible = here
	_slot.enabled = here
	_slot.prompt = ("Take " if _in else "Return ") + Theater.reel_title(film)
	if here:
		_phone.prompt = "Call the film exchange"
	elif _feature.is_busy():
		_phone.prompt = "Stop the order"
	elif _asked > 0.0:
		_phone.prompt = "Yes, send it (%d MB)" % Feature.megabytes(film)
	else:
		_phone.prompt = "%s %s (%d MB)" % ["Go on with" if _feature.progress() > 0.0 else "Order", Theater.reel_title(film), Feature.megabytes(film)]
	_lamp.emission = Color(0.2, 1.0, 0.3) if here else Color(1.0, 0.45, 0.1)
	_lamp.emission_energy_multiplier = 1.6 if here or _feature.is_busy() else 0.0


func _process(delta: float) -> void:
	if _asked > 0.0:
		_asked -= delta
		if _asked <= 0.0:
			_update()
	_talking = maxf(_talking - delta, 0.0)
	var ease_in := 1.0 - exp(-7.0 * delta)
	_receiver.position = _receiver.position.lerp(PHONE + (Vector3(-0.15, 0.06, 0.045) if _talking <= 0.0 else Vector3(-0.17, 0.11, 0.14)), ease_in)
	_door.rotation.y = lerp_angle(_door.rotation.y, _door_turn(), ease_in * 0.6)
	var done := _feature.progress()
	_needle.rotation.z = lerp_angle(_needle.rotation.z, _needle_turn(done), ease_in)
	var note := "CALL TO ORDER"
	match _feature.stage:
		Feature.DONE:
			note = "DELIVERED"
		Feature.FETCHING:
			note = "ON ITS WAY\n%d OF %d MB" % [int(done * Feature.megabytes(film)), Feature.megabytes(film)]
		Feature.CHECKING:
			note = "INSPECTING PRINT"
		Feature.STOPPED:
			note = "NOT DELIVERED"
	if _slip.text != note:
		_slip.text = note


func _door_turn() -> float:
	return deg_to_rad(-112.0) if _feature.stage == Feature.DONE else 0.0


func _needle_turn(done: float) -> float:
	return deg_to_rad(lerpf(120.0, -120.0, done))


func capture() -> bool:
	return _in


func restore(state: bool) -> void:
	var theater := Theater.of(self)
	_in = state or theater == null or theater.reel != film
	_update()
