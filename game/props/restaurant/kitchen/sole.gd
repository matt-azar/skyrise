class_name RestKitchenSole
extends RestKitchenWork
## Sole meunière, on the right of the great range. Quick where the consommé is slow: rub
## the fish in flour, listen for the butter to stop singing, baste, and turn it once with
## one flick. A stew of small timings, none of which can go badly wrong.

const PAN := Vector3(1.35, 0.94, 0.34)
const TRAY := Vector3(2.2, 0.902, 0.34)
const BUTTER := Vector3(2.52, 0.902, -0.02)
const LEMON := Vector3(2.55, 0.902, 0.32)
const PARSLEY := Vector3(2.54, 0.902, 0.56)
const SLOPS := Vector3(2.02, 0.902, -0.12)
const PLATE := Vector3(0.9, 0.902, 0.44)
const SPOON := Vector3(1.78, 0.915, 0.62)
const SOLE := Vector3(0.28, 0.022, 0.115)
const FOAMS := 0.4
const QUIET := 0.78
const COOKS_IN := 9.0
## How fast the mouse must go up, in pixels in one movement, to count as a flick.
const FLICK := 22.0

## flour, butter, first (side), second (side), dress or done.
var stage := "flour"
var floured := 0.0
## How brown the butter is: 1 is hazelnut, 1.5 is a pity. Below 0 the pan is empty.
var brown := -1.0
## The same, when the fish went in.
var laid_at := 0.0
var cooked := [0.0, 0.0]
var basted := [0, 0]
var lemon := false
var parsley := false

var _fish: Node3D
var _sides: Array[StandardMaterial3D] = []
var _lump: Node3D
var _pool: MeshInstance3D
var _pool_paint: StandardMaterial3D
var _foam: Array[MeshInstance3D] = []
var _flame: MeshInstance3D
var _pan: Node3D
var _spoon: Node3D
var _lemon: Node3D
var _green: Array[MeshInstance3D] = []
var _steam: CPUParticles3D
var _smoke: CPUParticles3D
var _butter_noise: AudioStreamPlayer3D
var _sizzle: AudioStreamPlayer3D
var _voice: Voice
var _beat := 0.0
var _flying := false
var _busy_spoon := false
var _rubbed := 0.0
var _told := ""


func _ready() -> void:
	remember()
	reach = Rect2(0.65, -0.3, 2.05, 1.0)
	top = 0.93
	_build()
	open_station("Cook the sole", Vector3(1.3, 0.42, 0.5), Vector3(1.78, 1.12, 0.42), Vector3(1.72, 1.76, 1.08), Vector3(1.75, 0.9, 0.24), 56.0)
	thing("fish", "Sole", TRAY + Vector3(0, 0.03, 0), 0.15)
	thing("butter", "Butter", BUTTER + Vector3(0, 0.03, 0), 0.09)
	thing("pan", "", PAN + Vector3(0, 0.02, 0), 0.19)
	thing("slops", "Slops", SLOPS + Vector3(0, 0.05, 0), 0.09)
	thing("lemon", "Lemon", LEMON + Vector3(0, 0.03, 0), 0.08)
	thing("parsley", "Parsley", PARSLEY + Vector3(0, 0.04, 0), 0.08)
	thing("plate", "", PLATE + Vector3(0, 0.03, 0), 0.15)
	Blocks.light_from_probes(self)
	_show()


func quality() -> float:
	var butter := clampf(1.0 - maxf(absf(laid_at - 0.93) - 0.16, 0.0) * 2.0, 0.0, 1.0)
	var total := 0.1 + 0.3 * butter + (0.06 if lemon else 0.0) + (0.06 if parsley else 0.0)
	for i: int in 2:
		total += 0.17 * clampf(1.0 - maxf(absf(cooked[i] - 1.0) - 0.22, 0.0) * 1.6, 0.0, 1.0)
		total += 0.07 * minf(basted[i] / 3.0, 1.0)
	return clampf(total, 0.2, 1.0)


func capture() -> Variant:
	return {"stage": stage, "floured": floured, "brown": brown, "laid_at": laid_at, "cooked": cooked, "basted": basted, "lemon": lemon, "parsley": parsley}


func restore(state: Variant) -> void:
	var was: Dictionary = state
	stage = String(was.get("stage", "flour"))
	floured = float(was.get("floured", 0.0))
	brown = float(was.get("brown", -1.0))
	laid_at = float(was.get("laid_at", 0.0))
	for i: int in 2:
		cooked[i] = float((was.get("cooked", [0.0, 0.0]) as Array)[i])
		basted[i] = int((was.get("basted", [0, 0]) as Array)[i])
	lemon = bool(was.get("lemon", false))
	parsley = bool(was.get("parsley", false))
	_settle_fish()
	_show()


# --- Building


func _build() -> void:
	_pan = pivot(PAN)
	part(RestKitchen.kept("sole_pan", func() -> Mesh:
		var oval := Vector2(1.0, 0.72)
		var out := Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.17, 0), Vector2(0.205, 0.038), Vector2(0.211, 0.041)]), Blocks.material(RestKitchen.COPPER), 32, oval)
		var inside := Shapes.lathe(PackedVector2Array([Vector2(0.211, 0.041), Vector2(0.2, 0.037), Vector2(0.167, 0.006), Vector2(0, 0.006)]), Blocks.material("#a9a49a r0.35 m0.75"), 32, oval)
		return RestKitchen.join([[out, Vector3.ZERO], [inside, Vector3.ZERO], [RestKitchen.bar([Vector3(0.05, 0.03, 0.14), Vector3(0.08, 0.055, 0.2), Vector3(0.17, 0.075, 0.38)], 0.009, RestKitchen.IRON), Vector3.ZERO]])), Vector3.ZERO, _pan)
	_flame = part(RestKitchen.flames(), PAN - Vector3(0, 0.03, 0))
	_flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_pool_paint = RestKitchen.wet(Color("f3d65e"), 0.08)
	_pool = part(Shapes.lathe(PackedVector2Array([Vector2(0.165, 0), Vector2(0.16, 0.003), Vector2(0, 0.0035)]), _pool_paint, 28, Vector2(1.0, 0.72)), Vector3(0, 0.0065, 0), _pan)
	for i: int in 34:
		var spot := Vector3(cos(i * 2.4) * 0.027 * sqrt(float(i)), 0.012, sin(i * 2.4) * 0.0195 * sqrt(float(i)))
		var puff := part(RestKitchen.orb(Vector3(0.036, 0.013, 0.032), "#fbf3d2 r0.5", 9), spot, _pan)
		puff.set_meta(&"home", spot)
		_foam.append(puff)
	_lump = pivot(BUTTER + Vector3(0, 0.014, 0))
	part(RestKitchen.block(Vector3(0.055, 0.032, 0.045), "#f3dc7c r0.35", 0.008), Vector3(0, 0.016, 0), _lump)
	part(RestKitchen.turned([0, 0, 0.055, 0, 0.078, 0.012, 0.075, 0.014, 0.052, 0.006, 0, 0.006], RestKitchen.CHINA), BUTTER)
	part(RestKitchen.block(Vector3(0.05, 0.03, 0.04), "#f3dc7c r0.35", 0.008), BUTTER + Vector3(-0.02, 0.02, 0.035))
	# The flour, and the fish on it.
	part(Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.17, 0), Vector2(0.2, 0.022), Vector2(0.196, 0.024), Vector2(0.165, 0.006), Vector2(0, 0.006)]), Blocks.material("#c3c1b8 r0.4 m0.6"), 28, Vector2(0.92, 0.66)), TRAY)
	part(Shapes.lathe(PackedVector2Array([Vector2(0.168, 0.004), Vector2(0.14, 0.013), Vector2(0.05, 0.01), Vector2(0, 0.012)]), Blocks.material("#f5f0e4 r0.98"), 24, Vector2(0.92, 0.62)), TRAY)
	_fish = pivot(TRAY + Vector3(0, 0.022, 0))
	for i: int in 2:
		_sides.append(RestKitchen.wet(Color("8f8672"), 0.35))
	for i: int in 2: # The side that is up first is 0.
		var up := 1.0 if i == 0 else -1.0
		var body := part(Shapes.sphere(Vector3(SOLE.x * 0.86, 0.016, SOLE.z * 0.86), _sides[i], 24), Vector3(0, up * 0.0035, 0), _fish)
		body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		part(Shapes.prism(_outline(), 0.0035, _sides[i]), Vector3(0, up * 0.0018, 0), _fish).rotation.x = -PI / 2.0
		for k: int in 5: # The line down the middle, and the scoring.
			var mark := box(Vector3(0.002 if k > 0 else 0.2, 0.0012, 0.05 if k > 0 else 0.0022), Vector3((k - 2.5) * 0.045 if k > 0 else 0.0, up * (0.0112 if k > 0 else 0.0118), 0), "#6a4a26 r0.6 a0.45", _fish)
			mark.rotation.y = 0.5 if k > 0 else 0.0
	ball(0.004, Vector3(-0.105, 0.0095, 0.018), "#14120f r0.1", _fish)
	_spoon = pivot(SPOON)
	part(RestKitchen.kept("basting_spoon", func() -> Mesh:
		return RestKitchen.join([[RestKitchen.turned([0, 0, 0.022, 0.004, 0.032, 0.014, 0.03, 0.014, 0.02, 0.006, 0, 0.002], RestKitchen.SILVER, 16), Vector3.ZERO], [RestKitchen.bar([Vector3(0.03, 0.012, 0), Vector3(0.08, 0.035, 0.02), Vector3(0.24, 0.06, 0.07)], 0.004, RestKitchen.SILVER), Vector3.ZERO]])), Vector3.ZERO, _spoon)
	part(RestKitchen.turned([0, 0, 0.05, 0, 0.062, 0.09, 0.058, 0.09, 0.046, 0.006, 0, 0.006], RestKitchen.COPPER), SLOPS)
	# Half a lemon, tied in muslin as a good house does, and a bowl of parsley.
	_lemon = pivot(LEMON)
	for i: int in 2:
		var half := pivot(Vector3(0.045 * i, 0, 0.06 * i - 0.03), _lemon)
		part(RestKitchen.turned([0, 0, 0.018, 0.004, 0.029, 0.018, 0.031, 0.034], "#e9cb35 r0.45", 18), Vector3.ZERO, half)
		part(RestKitchen.turned([0.031, 0.034, 0.027, 0.0345, 0, 0.035], "#f7ea9c r0.25", 18), Vector3.ZERO, half)
	part(RestKitchen.turned([0, 0, 0.03, 0, 0.055, 0.035, 0.051, 0.035, 0.028, 0.008, 0, 0.008], RestKitchen.CHINA), PARSLEY)
	for i: int in 9:
		part(RestKitchen.orb(Vector3(0.022, 0.014, 0.02), ["#3f7a2c r0.7", "#57943a r0.7"][i % 2], 7), PARSLEY + Vector3(cos(i * 2.4), 0, sin(i * 2.4)) * 0.011 * sqrt(float(i)) + Vector3(0, 0.032, 0))
	RestDish.draw(self, {"course": "sole", "left": 0.0}).position = PLATE
	for i: int in 9:
		_green.append(part(RestKitchen.orb(Vector3(0.008, 0.003, 0.006), "#3f7a2c r0.7", 6), Vector3(cos(i * 2.4) * 0.03 * sqrt(float(i)) * 0.9, 0.0135, sin(i * 2.4) * 0.011 * sqrt(float(i))), _fish))
	_steam = RestKitchen.steam(self, PAN + Vector3(0, 0.05, 0), 0.08, 12, 0.3)
	_smoke = RestKitchen.steam(self, PAN + Vector3(0, 0.06, 0), 0.07, 16, 0.4)
	_smoke.color = Color(0.3, 0.28, 0.26)
	_steam.emitting = false
	_smoke.emitting = false
	_butter_noise = loop("loop_restaurant_kitchen_butter", PAN, -12.0, 8.0)
	_sizzle = loop("loop_sizzle", PAN, -16.0, 8.0)
	_voice = Voice.add_to(self, Vector3(3.0, 1.5, 3.5))


static func _outline() -> PackedVector2Array:
	var points := PackedVector2Array()
	for i: int in 26: # The frill of fins, and a tail at +X.
		var way := lerpf(0.13, TAU - 0.13, i / 25.0)
		var ripple := 1.0 + 0.03 * (i % 2)
		points.append(Vector2(cos(way) * SOLE.x * 0.47, sin(way) * SOLE.z * 0.52 * ripple))
	points.append_array([Vector2(0.142, -0.01), Vector2(0.172, -0.03), Vector2(0.168, 0.0), Vector2(0.172, 0.03), Vector2(0.142, 0.01)])
	return points


# --- At work


func _begin() -> void:
	_told = ""
	_guide()


func _end() -> void:
	for speaker: AudioStreamPlayer3D in [_butter_noise, _sizzle]:
		speaker.stop()
	_steam.emitting = false
	_smoke.emitting = false


func _guide() -> void:
	var text: String = {
		"flour": "Hold, and rub the sole in the flour",
		"butter": "Butter in the pan.  When the foam falls and it goes quiet, lay in the fish",
		"first": "Click the pan to baste.  When the edge is golden, hold and flick up, or [W], to turn it",
		"second": "Baste again.  Then lift it onto the plate",
		"dress": "Lemon, parsley, and out",
	}[stage]
	if text != _told:
		_told = text
		work.say_hint(text + "      [Q]  Step back")


func _offers(id: String) -> String:
	if _flying:
		return ""
	match id:
		"fish":
			if stage == "flour":
				return "Hold and rub"
			return "Lay it in the butter" if stage == "butter" and brown > 0.2 else ""
		"butter":
			return "Into the pan" if stage == "butter" and brown < 0.0 else ""
		"slops":
			return "Tip the butter out" if stage == "butter" and brown > 0.0 else ""
		"pan":
			return "Baste" if stage in ["first", "second"] else ""
		"plate":
			return "Lift it out" if stage == "second" and cooked[1] > 0.3 else "Send it out" if stage == "dress" else ""
		"lemon":
			return "Squeeze" if stage == "dress" and not lemon else ""
		"parsley":
			return "Scatter" if stage == "dress" and not parsley else ""
	return ""


func _click(id: String) -> void:
	if _flying:
		return
	match id:
		"butter":
			_melt()
		"slops":
			sound("splat", SLOPS, -12.0, 0.9)
			brown = -1.0
			_lump.scale = Vector3.ONE
			_lump.position = BUTTER + Vector3(0, 0.014, 0)
			Captions.say(self, "Out it goes. There is more butter. There is always more butter.")
		"fish":
			if stage == "butter":
				_lay()
		"pan":
			_baste()
		"plate":
			if stage == "second":
				_lift()
			elif stage == "dress":
				_take()
		"lemon":
			lemon = true
			sound("hotel_odd_splash", LEMON, -18.0, 1.6)
			var squeeze := create_tween()
			squeeze.tween_property(_lemon, "position", PLATE + Vector3(0.02, 0.16, 0.03), 0.3).set_trans(Tween.TRANS_SINE)
			squeeze.tween_property(_lemon, "scale", Vector3(0.75, 1.1, 1.0), 0.25)
			squeeze.tween_property(_lemon, "scale", Vector3.ONE, 0.2)
			squeeze.tween_property(_lemon, "position", LEMON, 0.35).set_trans(Tween.TRANS_SINE)
		"parsley":
			parsley = true
			sound("page", PLATE, -20.0, 1.8)


func _moved(by: Vector2) -> void:
	if down and stage == "first" and by.y < -FLICK:
		turn_over()


func _on_event(event: InputEvent) -> void:
	if stage == "first" and event.is_action_pressed(&"forward") and not event.is_echo():
		turn_over()
		return
	super(event)


func _melt() -> void:
	brown = 0.0
	sound("splat", PAN, -18.0, 1.4)
	create_tween().tween_property(_lump, "position", PAN + Vector3(0.02, 0.008, 0.0), 0.35).set_trans(Tween.TRANS_SINE)


func _lay() -> void:
	laid_at = brown
	stage = "first"
	_fish.rotation.x = 0.0 # It has been all the way round.
	_fly(PAN + Vector3(0, 0.017, 0), 0.0, 0.5)
	sound("restaurant_kitchen_baste", PAN, -4.0)
	Captions.say(self, "Hazelnuts. Now." if absf(brown - 0.93) < 0.17 else "The foam was still singing. It will sing a little less." if brown < 0.76 else "The butter was past its best moment. So are most things.")
	_guide()


func _baste() -> void:
	if _busy_spoon or stage not in ["first", "second"]:
		return
	_busy_spoon = true
	basted[0 if stage == "first" else 1] += 1
	var dip := create_tween().set_trans(Tween.TRANS_SINE)
	dip.tween_property(_spoon, "position", PAN + Vector3(0.11, 0.02, 0.09), 0.16)
	dip.tween_property(_spoon, "position", PAN + Vector3(0.05, 0.09, 0.02), 0.18)
	dip.tween_callback(func() -> void: sound("restaurant_kitchen_baste", PAN, -10.0, randf_range(0.95, 1.15)))
	dip.tween_property(_spoon, "rotation:z", 0.9, 0.14)
	dip.parallel().tween_property(_spoon, "position:x", PAN.x - 0.07, 0.3)
	dip.tween_property(_spoon, "rotation:z", 0.0, 0.1)
	dip.tween_property(_spoon, "position", SPOON, 0.2)
	dip.tween_callback(func() -> void: _busy_spoon = false)


## One flick of the wrist.
func turn_over() -> void:
	if _flying or stage != "first":
		return
	stage = "second"
	sound("restaurant_kitchen_flick", PAN, -4.0)
	var hop := create_tween()
	hop.tween_property(_pan, "rotation:x", -0.22, 0.12)
	hop.tween_property(_pan, "rotation:x", 0.0, 0.25)
	_fly(PAN + Vector3(0, 0.017, 0), PI, 0.46, 0.3)
	Captions.say(self, "Golden, right to the frill." if absf(cooked[0] - 1.0) < 0.23 else "Pale. It was in a hurry, or you were." if cooked[0] < 1.0 else "Brown. We will serve it the other way up.")
	_guide()


func _lift() -> void:
	stage = "dress"
	_fly(PLATE + Vector3(0, 0.024, 0), PI, 0.7, 0.08)
	sound("hotel_china", PLATE, -14.0)
	brown = -1.0
	_guide()


func _take() -> void:
	var player := work.player
	var good := quality()
	work.leave()
	sound("hotel_china", PLATE, -10.0)
	if good > 0.85:
		_voice.speak("restaurant_kitchen/golden")
	else:
		Captions.say(self, "It is a good fish. It forgives you." if good > 0.55 else "It is a fish. That much is sure.")
	var made := RestDish.held("sole", good, {"lemon": lemon, "parsley": parsley, "done": cooked[0]})
	reset()
	Hands.of(player).take(made)


func reset() -> void:
	stage = "flour"
	floured = 0.0
	brown = -1.0
	laid_at = 0.0
	cooked = [0.0, 0.0]
	basted = [0, 0]
	lemon = false
	parsley = false
	_lump.scale = Vector3.ONE
	_lump.position = BUTTER + Vector3(0, 0.014, 0)
	_settle_fish()
	_show()


func _settle_fish() -> void:
	_fish.position = {"first": PAN + Vector3(0, 0.017, 0), "second": PAN + Vector3(0, 0.017, 0), "dress": PLATE + Vector3(0, 0.024, 0)}.get(stage, TRAY + Vector3(0, 0.022, 0))
	_fish.rotation = Vector3(PI if stage in ["second", "dress"] else 0.0, 0, 0)


func _fly(to: Vector3, turned: float, seconds: float, high := 0.12) -> void:
	_flying = true
	var from := _fish.position
	var was := _fish.rotation.x
	var way := create_tween()
	way.tween_method(func(t: float) -> void:
		_fish.position = from.lerp(to, t) + Vector3(0, sin(t * PI) * high, 0)
		_fish.rotation.x = lerpf(was, turned, t), 0.0, 1.0, seconds)
	way.tween_callback(func() -> void: _flying = false)


func _work(delta: float) -> void:
	_beat += delta
	if stage == "flour":
		_do_flour(delta)
	if brown >= 0.0:
		var before := brown
		if stage == "butter":
			brown = minf(brown + delta * (0.075 if brown < 1.1 else 0.045), 1.7)
		else: # The fish cools it, and it browns slowly from there.
			brown = minf(brown + delta * 0.006, 1.7)
		if before < 1.45 and brown >= 1.45 and stage == "butter":
			_voice.speak("restaurant_kitchen/black")
		if before < QUIET + 0.05 and brown >= QUIET + 0.05 and stage == "butter":
			Captions.say(self, "It has gone quiet.")
	if not _flying and stage in ["first", "second"]:
		var side := 0 if stage == "first" else 1
		cooked[side] = minf(cooked[side] + delta / COOKS_IN, 2.0)
	_guide()
	_show()


func _do_flour(_delta: float) -> void:
	if _flying or not is_working() or Vector2(hand.x - TRAY.x, hand.z - TRAY.z).length() > 0.24:
		return
	var before := floured
	floured = minf(floured + effort * 0.42, 1.0)
	_fish.position = TRAY + Vector3(clampf(hand.x - TRAY.x, -0.03, 0.03), 0.02, clampf(hand.z - TRAY.z, -0.02, 0.02))
	_rubbed -= effort
	if _rubbed < 0.0:
		_rubbed = 0.16
		sound("restaurant_kitchen_rub", TRAY, -20.0, randf_range(0.9, 1.2))
	if before < 0.5 and floured >= 0.5: # And the other side.
		_fly(TRAY + Vector3(0, 0.022, 0), PI, 0.4)
	elif before < 1.0 and floured >= 1.0:
		_fly(TRAY + Vector3(0, 0.022, 0), TAU, 0.45, 0.16)
		stage = "butter"
		sound("hotel_wipe", TRAY, -16.0, 1.4)
		Captions.say(self, "Shaken off. Now the butter.")


func _show() -> void:
	var busy := work != null and work.in_use()
	for i: int in 2:
		# Side 0 is up in the flour, and lies in the butter second.
		var baked: float = cooked[1 - i]
		var coat := clampf(floured * 2.0 - (1 - i), 0.0, 1.0)
		var paint := Color("948a72" if i == 0 else "e6dcc8").lerp(Color("efe8d6"), coat * 0.85)
		paint = paint.lerp(Color("cf9038"), smoothstep(0.15, 1.0, baked)).lerp(Color("4a2812"), smoothstep(1.15, 2.0, baked))
		_sides[i].albedo_color = paint
		_sides[i].roughness = lerpf(0.3, 0.9, coat) if baked < 0.1 else 0.34
	var melted := smoothstep(0.0, 0.35, brown)
	_pool.visible = brown >= 0.0
	_pool.scale = Vector3(0.2 + 0.8 * melted, 1, 0.2 + 0.8 * melted)
	var butter := Color("f6dc6c").lerp(Color("e9b440"), smoothstep(0.3, 0.7, brown)).lerp(Color("a8621f"), smoothstep(0.65, 1.0, brown)).lerp(Color("22100a"), smoothstep(1.1, 1.5, brown))
	_pool_paint.albedo_color = butter
	if brown >= 0.0:
		_lump.scale = Vector3.ONE * (1.0 - smoothstep(0.02, 0.32, brown))
		_lump.visible = brown < 0.32
	else:
		_lump.visible = stage in ["flour", "butter"]
	var foam := smoothstep(0.25, FOAMS + 0.1, brown) * (1.0 - smoothstep(QUIET - 0.14, QUIET + 0.08, brown))
	if stage in ["first", "second"]:
		foam = 0.35
	for i: int in _foam.size():
		var swell := foam * (0.75 + 0.35 * sin(_beat * (5.0 + i % 5) + i * 1.9))
		_foam[i].visible = swell > 0.05
		_foam[i].scale = Vector3.ONE * maxf(swell, 0.01)
	_flame.visible = brown >= 0.0
	for i: int in _green.size():
		_green[i].visible = parsley and stage == "dress"
		_green[i].position.y = -0.0135
	if not busy:
		return
	if brown >= 0.0:
		_flame.scale.y = 1.0 + 0.1 * sin(_beat * 19.0)
	_steam.emitting = stage in ["first", "second"] or foam > 0.3
	_smoke.emitting = brown > 1.25
	RestKitchen.play(_butter_noise, brown > 0.1)
	_butter_noise.volume_db = lerpf(-34.0, -6.0, foam) if stage == "butter" else -16.0
	_butter_noise.pitch_scale = 0.9 + 0.25 * foam
	RestKitchen.play(_sizzle, stage in ["first", "second"] and not _flying)
