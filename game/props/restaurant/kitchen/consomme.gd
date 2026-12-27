class_name RestKitchenConsomme
extends RestKitchenWork
## Clearing a cloudy stock, on the left of the great range. Whisk in the whites, bring the
## heat up slowly until the pot trembles, make a hole in the raft and ladle the broth
## through a cloth. The better the patience, the plainer the coin at the bottom reads.

const POT := Vector3(-1.35, 0.935, 0.34)
const TUREEN := Vector3(-2.2, 0.902, 0.36)
const WHITES := Vector3(-1.98, 0.902, -0.02)
const VALVE := Vector3(-0.93, 0.902, 0.6)
const LADLE := Vector3(-1.78, 0.915, 0.62)
const DEEP := 0.135
const TREMBLES := 0.78
const BOILS := 0.96
const CLEARS_IN := 13.0
const LADLES := 4.0
const EYE := Vector3(-1.62, 1.74, 1.08)

## cold, whisk, heat, ladle or done.
var stage := "cold"
var whisked := 0.0
var gas := 0.0
var heat := 0.0
## How far the raft has set, and how far the broth under it has cleared.
var raft := 0.0
var clear := 0.0
## What went less than perfectly, each from 0 up.
var rushed := 0.0
var boiled := 0.0
var spilled := 0.0
## Broth in the ladle, in the cloth and through it.
var ladled := 0.0
var cloth := 0.0
var strained := 0.0

var _pour := 0.0
var _broth: StandardMaterial3D
var _surface: MeshInstance3D
var _floats: Array[MeshInstance3D] = []
var _bubbles: Array[MeshInstance3D] = []
var _flame: MeshInstance3D
var _wheel: Node3D
var _whisk: Node3D
var _whites: Node3D
var _ladle: Node3D
var _scoop: MeshInstance3D
var _stream: MeshInstance3D
var _cloth: Node3D
var _in_cloth: MeshInstance3D
var _soup: MeshInstance3D
var _soup_paint: StandardMaterial3D
var _steam: CPUParticles3D
var _simmer: AudioStreamPlayer3D
var _hiss: AudioStreamPlayer3D
var _voice: Voice
var _swish := 0.0
var _beat := 0.0
var _turning := false
var _told := ""


func _ready() -> void:
	remember()
	top = 1.08
	reach = Rect2(-2.65, -0.25, 1.9, 0.95)
	_build()
	open_station("Clear the consommé", Vector3(1.3, 0.42, 0.5), Vector3(-1.75, 1.12, 0.42), EYE, Vector3(-1.66, 0.93, 0.27), 54.0)
	thing("whites", "Egg whites", WHITES + Vector3(0, 0.05, 0), 0.12)
	thing("pot", "", POT + Vector3(0, DEEP, 0), 0.19)
	thing("valve", "Gas", VALVE + Vector3(0, 0.06, 0), 0.1)
	thing("tureen", "", TUREEN + Vector3(0, 0.13, 0), 0.19)
	Blocks.light_from_probes(self)
	_show()


func quality() -> float:
	return clampf(0.25 + 0.75 * minf(clear, 1.0) - rushed * 0.5 - boiled * 0.5 - spilled * 0.4, 0.2, 1.0)


func capture() -> Variant:
	return {"stage": stage, "whisked": whisked, "gas": gas, "heat": heat, "raft": raft, "clear": clear, "rushed": rushed, "boiled": boiled, "spilled": spilled, "ladled": ladled, "cloth": cloth, "strained": strained}


func restore(state: Variant) -> void:
	var was: Dictionary = state
	stage = String(was.get("stage", "cold"))
	for each: StringName in [&"whisked", &"gas", &"heat", &"raft", &"clear", &"rushed", &"boiled", &"spilled", &"ladled", &"cloth", &"strained"]:
		set(each, float(was.get(each, 0.0)))
	_show()


# --- Building


func _build() -> void:
	part(RestKitchen.kept("consomme_pot", func() -> Mesh:
		return RestKitchen.join([[RestKitchen.turned([0, 0, 0.168, 0, 0.172, 0.008, 0.172, 0.2, 0.18, 0.206], RestKitchen.COPPER, 32), Vector3.ZERO],
			[RestKitchen.turned([0.178, 0.206, 0.163, 0.198, 0.163, 0.008, 0, 0.008], RestKitchen.TIN, 32), Vector3.ZERO],
			[RestKitchen.bar([Vector3(-0.17, 0.15, -0.05), Vector3(-0.215, 0.16, -0.035), Vector3(-0.215, 0.16, 0.035), Vector3(-0.17, 0.15, 0.05)], 0.008, RestKitchen.BRASS), Vector3.ZERO],
			[RestKitchen.bar([Vector3(0.17, 0.15, -0.05), Vector3(0.215, 0.16, -0.035), Vector3(0.215, 0.16, 0.035), Vector3(0.17, 0.15, 0.05)], 0.008, RestKitchen.BRASS), Vector3.ZERO]])), POT)
	_broth = RestKitchen.wet(Color("b9a277"))
	_broth.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_surface = cylinder(0.163, 0.004, POT + Vector3(0, DEEP, 0), RestKitchen.CHINA)
	_surface.material_override = _broth
	for i: int in 19: # The raft of egg white.
		var way := i * 2.4
		var far := 0.036 * sqrt(float(i)) * 0.98
		var lump := part(RestKitchen.orb(Vector3(0.078, 0.018, 0.066), ["#d9d0b8 r0.8", "#cbbf9f r0.85", "#e4dcc6 r0.75"][i % 3], 10), Vector3.ZERO)
		lump.set_meta(&"home", POT + Vector3(cos(way) * far, DEEP + 0.004, sin(way) * far))
		lump.rotation.y = way
		_floats.append(lump)
	for i: int in 9:
		_bubbles.append(part(RestKitchen.orb(Vector3.ONE * 0.022, "#efe4c6 r0.1 a0.6", 8), POT + Vector3(cos(i * 2.4) * 0.05 * sqrt(float(i)), DEEP + 0.002, sin(i * 2.4) * 0.05 * sqrt(float(i)))))
	_flame = part(RestKitchen.flames(), POT - Vector3(0, 0.025, 0))
	_flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cylinder(0.012, 0.05, VALVE + Vector3(0, 0.025, 0), RestKitchen.BRASS)
	_wheel = pivot(VALVE + Vector3(0, 0.055, 0))
	part(RestKitchen.kept("wheel", func() -> Mesh:
		var rim: Array = []
		for i: int in 17:
			rim.append(Vector3(cos(i * TAU / 16.0), 0, sin(i * TAU / 16.0)) * 0.042)
		return RestKitchen.join([[RestKitchen.bar(rim, 0.006, RestKitchen.BRASS), Vector3.ZERO], [RestKitchen.block(Vector3(0.08, 0.006, 0.01), RestKitchen.BRASS), Vector3.ZERO], [RestKitchen.block(Vector3(0.01, 0.006, 0.08), RestKitchen.BRASS), Vector3.ZERO],
			[RestKitchen.orb(Vector3(0.018, 0.018, 0.018), "#8c2f24 r0.4"), Vector3(0.042, 0.008, 0)]])), Vector3.ZERO, _wheel)
	part(RestKitchen.turned([0, 0, 0.045, 0, 0.05, 0.01, 0.085, 0.055, 0.098, 0.09, 0.093, 0.09, 0.08, 0.055, 0.04, 0.016, 0, 0.014], RestKitchen.CHINA, 24), WHITES)
	_whites = pivot(WHITES + Vector3(0, 0.055, 0))
	part(RestKitchen.turned([0, 0, 0.075, 0, 0.07, 0.006, 0, 0.012], "#f1eed8 r0.15 a0.85", 20), Vector3.ZERO, _whites)
	_whisk = pivot(Vector3.ZERO)
	var wires: Array = [[Blocks.cylinder_mesh(Vector3(0.016, 0.16, 0.016), RestKitchen.TIN), Vector3(0, 0.2, 0)]]
	for i: int in 4:
		var side := Vector3(cos(i * PI / 4.0), 0, sin(i * PI / 4.0))
		wires.append([RestKitchen.bar([Vector3(0, 0.13, 0), side * 0.028 + Vector3.UP * 0.05, side * 0.02 + Vector3.UP * 0.005, side * -0.02 + Vector3.UP * 0.005, side * -0.028 + Vector3.UP * 0.05, Vector3(0, 0.13, 0)], 0.0016, RestKitchen.TIN, 4), Vector3.ZERO])
	part(RestKitchen.join(wires), Vector3.ZERO, _whisk)
	_ladle = pivot(LADLE)
	part(RestKitchen.kept("ladle", func() -> Mesh:
		return RestKitchen.join([[RestKitchen.turned([0, 0, 0.03, 0.005, 0.047, 0.026, 0.049, 0.04, 0.045, 0.04, 0.028, 0.009, 0, 0.005], RestKitchen.TIN, 18), Vector3.ZERO],
			[RestKitchen.bar([Vector3(0.045, 0.035, 0), Vector3(0.075, 0.12, 0), Vector3(0.12, 0.3, 0)], 0.005, RestKitchen.TIN), Vector3.ZERO]])), Vector3.ZERO, _ladle)
	_scoop = cylinder(0.044, 0.003, Vector3(0, 0.033, 0), RestKitchen.CHINA, _ladle)
	_scoop.material_override = _broth
	_stream = cylinder(0.005, 1.0, Vector3.ZERO, RestKitchen.CHINA)
	_stream.material_override = _broth
	# A white soup plate with a coin in it, under a cloth tied to a hoop.
	part(RestKitchen.turned([0, 0, 0.06, 0, 0.066, 0.01, 0.125, 0.075, 0.15, 0.082, 0.15, 0.087, 0.12, 0.081, 0.058, 0.016, 0, 0.014], RestKitchen.CHINA, 32), TUREEN)
	part(RestKitchen.turned([0.135, 0.0835, 0.146, 0.0872], RestKitchen.PEACOCK, 32), TUREEN)
	var coin := pivot(TUREEN + Vector3(0.0, 0.0155, 0.0))
	cylinder(0.034, 0.003, Vector3.ZERO, "#c9b06a r0.3 m0.7", coin)
	part(RestKitchen.turned([0.028, 0.0015, 0.033, 0.0026], "#8f7a3f r0.4 m0.6", 24), Vector3.ZERO, coin)
	var date := words("1900", 0.021, Vector3(0, 0.0032, 0.0), Color("33260f"), "serif_bold", coin)
	date.rotation.x = -PI / 2.0
	_soup_paint = RestKitchen.wet(Color("b9a277"))
	_soup_paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_soup = cylinder(0.1, 0.002, TUREEN + Vector3(0, 0.055, 0), RestKitchen.CHINA)
	_soup.material_override = _soup_paint
	_cloth = pivot(TUREEN + Vector3(0, 0.17, 0))
	part(RestKitchen.turned([0, -0.055, 0.05, -0.05, 0.095, -0.022, 0.118, 0.004], "rest_linen", 24), Vector3.ZERO, _cloth)
	part(RestKitchen.turned([0.115, -0.03, 0.123, -0.03, 0.123, 0.01, 0.115, 0.01], "#a57f50 r0.62", 24), Vector3.ZERO, _cloth)
	for i: int in 3:
		var side := Vector3(cos(i * TAU / 3.0 + 0.5), 0, sin(i * TAU / 3.0 + 0.5))
		tube([side * 0.12 + Vector3(0, -0.01, 0), side * 0.155 + Vector3(0, -0.168, 0)], 0.004, RestKitchen.BRASS, _cloth)
	_in_cloth = cylinder(0.1, 0.003, Vector3.ZERO, RestKitchen.CHINA, _cloth)
	_in_cloth.material_override = _broth
	_steam = RestKitchen.steam(self, POT + Vector3(0, 0.22, 0), 0.08, 14, 0.24)
	_steam.emitting = false
	_simmer = loop("loop_hotel_simmer", POT, -14.0, 8.0)
	_hiss = loop("loop_hotel_gas", POT, -24.0, 6.0)
	_voice = Voice.add_to(self, Vector3(3.0, 1.5, 3.5))


# --- At work


func _begin() -> void:
	_told = ""
	_guide()


func _end() -> void:
	for speaker: AudioStreamPlayer3D in [_simmer, _hiss]:
		speaker.stop()
	_steam.emitting = false
	_pour = 0.0
	_stream.hide()


func _guide() -> void:
	var text: String = {
		"cold": "Pour the egg whites into the cold stock",
		"whisk": "Hold, and move in circles to whisk",
		"heat": "[A] [D], or drag the brass wheel, to turn up the gas.  Heat it slowly until it just trembles",
		"ladle": "Hold over the cloth to pour.  Let it drain before it runs over",
		"done": "Look for the date on the coin.  Then send it out",
	}[stage]
	if stage == "heat":
		text = _guide_heat(text)
	if text != _told:
		_told = text
		work.say_hint(text + "      [Q]  Step back")


## What the pot needs now, while it heats.
func _guide_heat(first: String) -> String:
	if heat > BOILS:
		return "It is boiling, and the broth turns cloudy.  [A]  Turn the gas down"
	if clear >= 1.0:
		return "The broth is clear.  Make a hole in the raft"
	if heat > TREMBLES:
		return "It trembles.  Keep it like this until the broth clears"
	if (gas * 1.15 - heat) * 0.11 > 0.066 and heat > 0.3 and heat < 0.75:
		return "It is heating too fast.  [A]  Turn the gas down a little"
	if gas * 1.15 < TREMBLES + 0.02 and heat > gas * 1.15 - 0.06:
		return "This is not hot enough.  [D]  Turn the gas up a little"
	return first


func _offers(id: String) -> String:
	match id:
		"whites":
			return "Pour them in" if stage == "cold" else ""
		"pot":
			if stage == "whisk":
				return "Hold to whisk"
			if stage == "heat" and raft > 0.9 and clear > 0.35:
				return "Make a hole in the raft" if heat < BOILS else ""
			return "Fill the ladle" if stage == "ladle" and ladled <= 0.0 else ""
		"valve":
			return "Turn it" if stage == "heat" else ""
		"tureen":
			if stage == "ladle":
				return "Hold to pour" if ladled > 0.0 else ""
			return "Send it out" if stage == "done" and not _turning else ""
	return ""


func _click(id: String) -> void:
	match id:
		"whites":
			_pour_whites()
		"pot":
			if stage == "heat":
				_open_raft()
			elif stage == "ladle":
				_fill()
		"tureen":
			if stage == "done" and not _turning:
				_take()


func _pour_whites() -> void:
	stage = "whisk"
	sound("hotel_pour", POT, -12.0, 1.2)
	create_tween().tween_property(_whites, "scale", Vector3(0.6, 0.05, 0.6), 0.6)
	_guide()


func _open_raft() -> void:
	stage = "ladle"
	gas = minf(gas, 0.35)
	sound("hotel_slosh", POT, -14.0, 1.3)
	if clear < 0.95:
		Captions.say(self, "The broth is still a little cloudy.")
	_guide()


func _fill() -> void:
	if ladled > 0.0:
		return
	ladled = 1.0
	sound("hotel_slosh", POT, -10.0, 1.1)


func _process(delta: float) -> void:
	if stage == "heat" and work.in_use(): # Here the stick turns the gas, not the hand.
		var push := work.stick().x
		gas = clampf(gas + push * delta * 0.5, 0.0, 1.0)
		if down and hand.distance_to(Vector3(VALVE.x, top, VALVE.z)) < 0.3:
			gas = clampf(gas + (hand.x - _before.x) * 2.5, 0.0, 1.0)
	super(delta)


func _on_event(event: InputEvent) -> void:
	if stage == "heat" and event is InputEventMouseButton and event.is_pressed():
		var way := {MOUSE_BUTTON_WHEEL_UP: 0.05, MOUSE_BUTTON_WHEEL_DOWN: -0.05}.get((event as InputEventMouseButton).button_index, 0.0) as float
		gas = clampf(gas + way, 0.0, 1.0)
	super(event)


func _work(delta: float) -> void:
	_beat += delta
	match stage:
		"whisk":
			_do_whisk(delta)
		"heat":
			_do_heat(delta)
		"ladle":
			_do_ladle(delta)
	_guide()
	_show()


func _do_whisk(delta: float) -> void:
	if is_working():
		whisked = minf(whisked + effort * 0.45, 1.0)
		_swish -= effort
		if _swish < 0.0:
			_swish = 0.28
			sound("restaurant_kitchen_whisk", POT, -10.0, randf_range(0.9, 1.1))
		clear = 0.0
	if whisked >= 1.0:
		stage = "heat"
		gas = maxf(gas, 0.15)
		sound("hotel_gas_on", POT, -10.0)
		Captions.say(self, "The egg whites are mixed in. Now heat it slowly.")
	_surface.rotation.y += delta


func _do_heat(delta: float) -> void:
	var rise := (gas * 1.15 - heat) * 0.11
	heat = clampf(heat + rise * delta, 0.0, 1.15)
	if rise > 0.066 and heat > 0.3 and heat < 0.75: # Too fast for the whites to catch hold.
		rushed = minf(rushed + delta * 0.06, 0.3)
	raft = maxf(raft, smoothstep(0.42, 0.76, heat))
	if heat > BOILS:
		if boiled <= 0.0:
			_voice.speak("restaurant_kitchen/boil")
		boiled = minf(boiled + delta * 0.05, 0.5)
		clear = maxf(clear - delta * 0.07, 0.0)
	elif heat > TREMBLES:
		var before := clear
		clear = minf(clear + delta / CLEARS_IN, 1.0)
		if before < 1.0 and clear >= 1.0:
			Captions.say(self, "It has cleared at the edge. Make a hole in the raft.")
			sound("hotel_clink", POT, -20.0, 1.3)


func _do_ladle(delta: float) -> void:
	heat = move_toward(heat, 0.8, delta * 0.05)
	var over := Vector2(hand.x - TUREEN.x, hand.z - TUREEN.z).length() < 0.2
	if ladled <= 0.0 and is_working() and Vector2(hand.x - POT.x, hand.z - POT.z).length() < 0.2:
		_fill()
	var pours := ladled > 0.0 and over and is_working()
	_pour = _pour + delta if pours else 0.0
	if pours:
		var run := minf((0.3 + _pour * 0.75) * delta, ladled) # The longer it tips, the faster it runs.
		ladled -= run
		cloth += run
		if ladled <= 0.001:
			ladled = 0.0
	var drip := minf(0.34 * delta, cloth)
	cloth -= drip
	strained += drip / LADLES
	if cloth > 0.62: # Over the hoop and past the cloth.
		var over_rim := cloth - 0.62
		cloth = 0.62
		strained += over_rim / LADLES
		if spilled <= 0.0:
			Captions.say(self, "Some broth ran past the cloth. Pour more slowly.")
			sound("hotel_splash", TUREEN, -16.0, 1.4)
		spilled = minf(spilled + over_rim * 0.5, 0.5)
	if strained >= 0.985:
		_finish_it()


func _finish_it() -> void:
	stage = "done"
	strained = 1.0
	ladled = 0.0
	cloth = 0.0
	gas = 0.0
	_turning = true
	_tag.hide()
	var lean := create_tween().set_trans(Tween.TRANS_SINE)
	var low := Transform3D(Basis.looking_at(Vector3(0, -0.4, -0.16), Vector3.UP), TUREEN + Vector3(0, 0.42, 0.2) - work.position)
	var from := work.view.transform
	lean.tween_interval(0.4)
	lean.tween_property(_cloth, "position:y", TUREEN.y + 0.75, 0.7)
	lean.parallel().tween_method(func(way: float) -> void: work.view.transform = from.interpolate_with(low, way), 0.0, 1.0, 1.4)
	lean.tween_interval(1.4)
	lean.tween_callback(func() -> void:
		_turning = false
		if quality() > 0.85:
			_voice.speak("restaurant_kitchen/clear")
		else:
			Captions.say(self, "The broth is a little cloudy, but the date can be read." if quality() > 0.55 else "The broth is too cloudy to read the date."))


func _take() -> void:
	var player := work.player
	var made := RestDish.held("consomme", quality())
	work.leave()
	sound("hotel_china", TUREEN, -10.0)
	reset()
	Hands.of(player).take(made)


## A fresh pot of cloudy stock.
func reset() -> void:
	stage = "cold"
	for each: StringName in [&"whisked", &"gas", &"heat", &"raft", &"clear", &"rushed", &"boiled", &"spilled", &"ladled", &"cloth", &"strained"]:
		set(each, 0.0)
	_whites.scale = Vector3.ONE
	_show()


func _show() -> void:
	var busy := work != null and work.in_use()
	var seen := clear if stage != "whisk" else 0.0
	# Cloudy is thick and gray. Clear is amber, and the bottom of the pot shows.
	var paint := Color("b8a47e").lerp(Color("d08a24"), smoothstep(0.1, 1.0, seen))
	paint.a = lerpf(0.98, 0.42, smoothstep(0.2, 1.0, seen))
	_broth.albedo_color = paint
	var good := quality()
	var soup := Color("b8a47e").lerp(Color("dd9226"), smoothstep(0.3, 0.95, good))
	soup.a = lerpf(0.97, 0.3, smoothstep(0.35, 0.95, good))
	_soup_paint.albedo_color = soup
	_soup.visible = strained > 0.02
	var level := clampf(strained, 0.02, 1.0)
	_soup.position.y = TUREEN.y + 0.022 + 0.036 * level
	_soup.scale = Vector3(0.66 + 0.4 * level, 1, 0.66 + 0.4 * level)
	_flame.visible = gas > 0.02
	_flame.scale = Vector3(1, 0.35 + 1.1 * gas, 1)
	_wheel.rotation.y = -gas * TAU * 0.8
	var trembles := smoothstep(0.6, 0.85, heat) if busy else 0.0
	var boils := smoothstep(0.93, 1.03, heat) if busy else 0.0
	_surface.position.y = POT.y + DEEP * (1.0 - 0.28 * strained) + 0.0006 * trembles * sin(_beat * 31.0)
	for i: int in _floats.size():
		var lump := _floats[i]
		var home: Vector3 = lump.get_meta(&"home")
		var foam := whisked * (1.0 - raft)
		lump.visible = stage != "cold" and foam + raft > 0.03
		var size := maxf(0.45 * foam, raft)
		if stage in ["ladle", "done"] and i < 5: # The hole, off the middle where the ladle goes.
			size = 0.0
			lump.visible = false
		lump.scale = Vector3(size, clampf(0.4 + size, 0.4, 1.2), size)
		var shove := (home - POT) * (0.12 * boils) + Vector3(sin(_beat * 9.0 + i), 0, cos(_beat * 7.0 + i * 2.0)) * 0.006 * boils
		lump.position = home + shove + Vector3(0, _surface.position.y - POT.y - DEEP + 0.0012 * trembles * sin(_beat * 23.0 + i * 1.7) + 0.008 * boils * absf(sin(_beat * 6.0 + i)), 0)
	for i: int in _bubbles.size():
		var swell := fposmod(_beat * (0.7 + 0.13 * i) + i * 0.37, 1.0) * maxf(boils, trembles * 0.3)
		_bubbles[i].visible = swell > 0.02
		_bubbles[i].scale = Vector3.ONE * (0.3 + swell * 1.4)
		_bubbles[i].position.y = _surface.position.y + 0.006
	_whisk.visible = stage == "whisk"
	if _whisk.visible:
		var way := Vector3(hand.x - POT.x, 0, hand.z - POT.z).limit_length(0.1) if busy else Vector3(0.06, 0, 0.04)
		if busy and work.is_held() and not down:
			way = Vector3(cos(_beat * 9.0), 0, sin(_beat * 9.0)) * 0.08
		_whisk.position = POT + way + Vector3(0, 0.05 if is_working() else 0.13, 0)
		_whisk.rotation = Vector3(way.z * 2.5, 0, -way.x * 2.5)
	_scoop.visible = ladled > 0.02
	_scoop.position.y = 0.012 + 0.021 * ladled
	_scoop.scale = Vector3(0.6 + 0.4 * ladled, 1, 0.6 + 0.4 * ladled)
	if stage == "ladle" and busy:
		var up := 0.07 if ladled > 0.0 or Vector2(hand.x - POT.x, hand.z - POT.z).length() > 0.13 else -0.05
		_ladle.position = Vector3(hand.x, 1.14 + up, hand.z)
		_ladle.rotation = Vector3(0, 0, clampf(_pour * 0.9, 0.0, 1.1) if _pour > 0.0 else 0.0)
	else:
		_ladle.position = LADLE
		_ladle.rotation = Vector3(0, 0, -1.05)
	_stream.visible = _pour > 0.0
	if _pour > 0.0:
		var spout := _ladle.position + Vector3(-0.045, 0.01, 0)
		var bottom := TUREEN.y + 0.15
		_stream.position = Vector3(spout.x, (spout.y + bottom) / 2.0, spout.z)
		_stream.scale = Vector3(0.6 + _pour * 0.6, spout.y - bottom, 0.6 + _pour * 0.6)
	if stage != "done":
		_cloth.position.y = TUREEN.y + 0.17
	_cloth.visible = stage != "done" or _turning
	_in_cloth.visible = cloth > 0.01
	_in_cloth.position.y = -0.045 + 0.05 * cloth / 0.62
	_in_cloth.scale = Vector3.ONE * (0.5 + 0.55 * cloth / 0.62)
	if not busy:
		return
	_steam.emitting = heat > 0.4
	RestKitchen.play(_hiss, gas > 0.02)
	RestKitchen.play(_simmer, heat > 0.55)
	_simmer.volume_db = lerpf(-34.0, -6.0, smoothstep(0.55, 1.05, heat))
	_simmer.pitch_scale = 0.85 + 0.35 * boils
