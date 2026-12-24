class_name DinerYardFuses
extends Prop
## The fuse box in the store room. Six switches, each with Mel's label. STARS works
## the sky outside. The others work what their labels say, or say why they don't.

const NAMES: Array[String] = ["STARS", "CRICKETS", "ALLEY LAMP", "COOLER", "MOON", "ICE SIGN"]
const NOTES: Array[String] = ["leave on", "don't ask", "", "NEVER", "not hooked up", "since '53"]

var on: Array[bool] = [true, true, true, true, true, true]

var _arms: Array[Node3D] = []
var _jewels: Array[StandardMaterial3D] = []
var _handles: Array[Interactable] = []
var _door: Node3D


func _ready() -> void:
	remember()
	for i: int in NAMES.size():
		var at := _place(i)
		var arm := pivot(at)
		var lever := BowlingAssembly.new()
		lever.rounded(Vector3(0.014, 0.05, 0.016), 0.004, Vector3(0, 0.0, 0.02), "#17191d r0.4")
		lever.rounded(Vector3(0.022, 0.018, 0.022), 0.006, Vector3(0, 0.0, 0.034), DinerYard.CHERRY if i == 0 else "#17191d r0.4")
		part(lever.build(), Vector3.ZERO, arm)
		_arms.append(arm)
		var glow := StandardMaterial3D.new()
		glow.albedo_color = Color("4a2a10")
		glow.emission_enabled = true
		glow.emission = Color("ff9a3c")
		glow.emission_energy_multiplier = 0.0
		_jewels.append(glow)
		var jewel := ball(0.008, at + Vector3(0, 0.062, 0.002), "#ffffff")
		jewel.material_override = glow
		words(NAMES[i], 0.0165, at + Vector3(0, -0.056, 0.002), Color("23262c"), "typed").visibility_range_end = 5.0
		if not NOTES[i].is_empty():
			words(NOTES[i], 0.022, at + Vector3(0, -0.076, 0.002), Color("a5332b"), "hand").visibility_range_end = 5.0
		var use := handle("", Vector3(0.115, 0.15, 0.06), at + Vector3(0, -0.005, 0.03), func(_by: Player) -> void: throw(i))
		use.name = "Switch%d" % (i + 1)
		_handles.append(use)
	for i: int in NAMES.size():
		_show(i, true)
	Blocks.light_from_probes(self)
	FloorManager.when_complete(func() -> void:
		var watch := DinerMoonwatch.of(self)
		if watch != null:
			on[0] = watch.stars_on
			_show(0, true))


static func _place(i: int) -> Vector3:
	return Vector3((i % 3 - 1) * 0.125, 0.105 - 0.2 * (i / 3), 0.092)


func throw(i: int) -> void:
	on[i] = not on[i]
	sound("diner_yard_breaker", _place(i), -4.0, randf_range(0.95, 1.05))
	_show(i)
	match i:
		0:
			var watch := DinerMoonwatch.of(self)
			if watch != null:
				watch.switch_stars(on[0])
			sound("diner_yard_stars_out", Vector3(-3, 1, 0), -8.0, 1.0 if not on[0] else 1.25)
			Captions.say(self, "Somewhere outside, the stars come back." if on[0] else "Somewhere outside, the stars go out.")
			fact("diner_stars_switch")
		1:
			_quiet_crickets(not on[1])
			Captions.say(self, "They start again, one at a time." if on[1] else "The crickets stop.")
		3:
			if not on[3]: # It puts itself back.
				Captions.say(self, "The switch goes back up by itself.")
				get_tree().create_timer(0.9, false).timeout.connect(func() -> void:
					on[3] = true
					sound("diner_yard_breaker", _place(3), -8.0, 1.2)
					_show(3))
		4:
			Captions.say(self, "The moon doesn't seem to be on this circuit.")
		2, 5:
			Captions.say(self, "A lamp on the panel goes %s. Nothing else does." % ("on" if on[i] else "out"))


func _quiet_crickets(quiet: bool) -> void:
	for node: Node in get_tree().get_nodes_in_group(&"diner_night"):
		(node as DinerYardNight).hush_crickets(quiet)


func _show(i: int, at_once := false) -> void:
	_handles[i].prompt = "Switch %s %s" % ["off" if on[i] else "on", NAMES[i].to_lower()]
	_jewels[i].emission_energy_multiplier = 1.6 if on[i] else 0.0
	var tilt := -0.5 if on[i] else 0.5
	if at_once:
		_arms[i].rotation.x = tilt
	else:
		create_tween().tween_property(_arms[i], ^"rotation:x", tilt, 0.08)


func capture() -> Variant:
	return on


func restore(state: Variant) -> void:
	for i: int in mini((state as Array).size(), on.size()):
		on[i] = bool(state[i])
		_show(i, true)
	if not on[1]:
		FloorManager.when_complete(_quiet_crickets.bind(true))
