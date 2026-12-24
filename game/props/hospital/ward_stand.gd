class_name HospitalWardStand
extends Prop
## A bedside table. The still things on it come from data. This makes the drawer, the
## vase, the medicine and whatever its patient left that can be used.

const TOP := 0.76
const VASE := Vector3(-0.15, TOP, -0.13)
const DOSE := Vector3(0.14, TOP, -0.12)
const GLASS_BLUE := "#1b3fb0 r0.08 a0.75"
const BRASS := "#b58a3e r0.32 m0.85"
const STEEL := "#b9bcbc r0.28 m0.85"
const TURNS := 4 ## Of the key.
const TEMPOS: Array[float] = [1.45, 0.95, 0.6]

@export var bed := 1

var who := ""
var given := "" ## The medicine standing here.
var has_flowers := false
var need := true ## The patient's small thing still wants doing.
var steps := 0

var _ward: HospitalWard
var _facts: Dictionary = {}
var _holding := ""
var _drop: Interactable
var _bottle: Node3D
var _flowers: Node3D
var _drawer: Node3D
var _drawer_handle: Interactable
var _is_open := false
var _mint: Node3D
var _own: Interactable
var _moving: Node3D
var _more: Node3D
var _sound: AudioStreamPlayer3D
var _voice: Voice
var _clock := 0.0
var _tween: Tween
var _beam: MeshInstance3D


func _ready() -> void:
	remember()
	who = Hospital.in_bed(bed)
	_facts = HospitalWard.about(who)
	_make_drawer()
	part(HotelParts.shared("hospital_ward_vase", func() -> Array:
		return [HotelParts.lathe([Vector2(0.024, 0), Vector2(0.034, 0.02), Vector2(0.033, 0.05), Vector2(0.015, 0.09), Vector2(0.019, 0.125), Vector2(0.015, 0.125), Vector2(0.011, 0.09), Vector2(0, 0.03)] as Array[Vector2], 0, 0, 0, GLASS_BLUE)]), VASE)
	_drop = handle("", Vector3(0.44, 0.34, 0.42), Vector3(0, TOP + 0.16, 0), _on_drop)
	HotelParts.allow(_drop, false)
	set_process(false)
	var maker := "_make_" + who
	if has_method(maker):
		call(maker)
	Blocks.light_from_probes(self)
	_show()
	FloorManager.when_complete(_join)


func _join() -> void:
	_ward = HospitalWard.of(self)
	if _ward == null:
		return
	_ward.carrying.connect(_on_carrying)
	_ward.round_began.connect(func() -> void:
		need = true
		steps = 0
		_show())
	var hospital := Hospital.of(self)
	if hospital != null:
		hospital.news.connect(func(what: StringName, about: Dictionary) -> void:
			if what == &"ward_answered" and int(about.get("bed", 0)) == bed:
				_leave_mint())


func capture() -> Variant:
	return {"given": given, "flowers": has_flowers, "need": need, "steps": steps, "mint": _mint != null}


func restore(state: Variant) -> void:
	var saved: Dictionary = state if state is Dictionary else {}
	need = bool(saved.get("need", true))
	steps = int(saved.get("steps", 0))
	if who == "renner" and steps == 1: # A carafe that was carried off and lost comes back.
		steps = 0
	_stand_medicine(String(saved.get("given", "")))
	if bool(saved.get("flowers", false)) and not has_flowers:
		_arrange(_own_flowers())
	if bool(saved.get("mint", false)):
		_leave_mint()
	_show()


func _done() -> void:
	need = false
	if _ward != null:
		_ward.did(bed)
	else:
		Captions.say(self, String(_facts.get("done", "")))


# What is brought here

func _on_carrying(id: String) -> void:
	_holding = id
	var words_for := ""
	if id.begins_with("hospital_medicine:"):
		words_for = "Set the medicine down here" if given.is_empty() else ""
	elif id.begins_with("hospital_front_bouquet"):
		words_for = "" if has_flowers else "Put the flowers in the vase"
	elif id == "ward_carafe" and who == "renner":
		words_for = "Set down the carafe"
	HotelParts.allow(_drop, not words_for.is_empty())
	_drop.prompt = words_for


func _on_drop(player: Player) -> void:
	var held := Hands.of(player).item
	if held == null:
		return
	if _holding == "ward_carafe":
		var full := float(held.data.get("water", 0.0)) > 0.0
		Hands.of(player).discard()
		sound("hotel_glass", DOSE, -14.0)
		steps = 2 if full else 0
		if full and need:
			_done()
		elif not full:
			Captions.say(self, "Still empty. The sink is by the north door.")
		_show()
	elif _holding.begins_with("hospital_medicine:"):
		_give(player, _holding.get_slice(":", 1))
	else:
		_arrange(Hands.of(player).give())
		sound("moby_town_paper", VASE, -14.0, 1.2)
		Captions.say(self, String(_facts.get("flowers", "They lean toward the pillow at once.")))
	_on_carrying("")


func _give(player: Player, medicine: String) -> void:
	var wanted := String(Hospital.patient(who).get("medicine", ""))
	if medicine != wanted:
		sound("hotel_glass", DOSE, -20.0, 0.8)
		Captions.say(self, _refusal(medicine), 5.0)
		return
	Hands.of(player).discard()
	_stand_medicine(medicine)
	sound("hotel_glass", DOSE, -12.0, 1.1)
	var hospital := Hospital.of(self)
	if hospital != null:
		hospital.tell(&"given", {"bed": bed, "medicine": medicine})
		var all: Dictionary = hospital.memory.get_or_add("ward_given", {})
		all[str(bed)] = medicine
		if all.size() == 9:
			hospital.remark("Gave out every medicine. Got every bed right.")
	await get_tree().create_timer(0.9, false).timeout
	if is_inside_tree():
		sound("hospital_ward_thanks", Vector3(0, 1.0, 0), -10.0, 0.9 + bed * 0.03)
		Captions.say(self, String(_facts.get("thanks", "")), 5.0)


func _refusal(medicine: String) -> String:
	if who == "ivy":
		return "Nothing is written up for bed 9. Miss Greer says company is what works."
	for number: int in range(1, 11):
		var other := Hospital.patient(Hospital.in_bed(number))
		if String(other.get("medicine", "")) == medicine:
			if number == 7:
				break
			return "%s would take it, to be polite. But that is for bed %d." % [Hospital.patient(who).name, number]
	return "Not this bed. Somebody is waiting for it, though."


func _stand_medicine(medicine: String) -> void:
	given = medicine
	if _bottle != null:
		_bottle.queue_free()
		_bottle = null
	if medicine.is_empty() or Hospital.medicine(medicine).is_empty():
		return
	_bottle = HospitalThings.make("hospital_medicine:" + medicine)
	_bottle.position = DOSE
	_bottle.rotation.y = 0.15
	add_child(_bottle)


## Any bouquet, its paper hidden in the neck of the vase.
func _arrange(bouquet: Node3D) -> void:
	has_flowers = true
	_flowers = pivot(VASE + Vector3(0, 0.1, 0))
	_flowers.add_child(bouquet)
	bouquet.transform = Transform3D.IDENTITY
	if bouquet is Held: # It was made to lie or stand with its stems at the origin.
		var tall := maxf((bouquet as Held).size.y, (bouquet as Held).size.z)
		bouquet.scale = Vector3.ONE * minf(1.0, 0.3 / maxf(tall, 0.01))
	var picked := handle("Smell the flowers", Vector3(0.18, 0.22, 0.18), VASE + Vector3(0, 0.24, 0), func(_player: Player) -> void:
		Captions.say(self, "Outside, somewhere, it is a garden."))
	picked.reparent(_flowers)


func _own_flowers() -> Node3D:
	var bunch := Node3D.new()
	for i: int in 7:
		var turn := i * 2.4
		var tip := Vector3(sin(turn) * 0.05, 0.13 + 0.02 * (i % 3), cos(turn) * 0.05)
		tube([Vector3.ZERO, tip * Vector3(0.4, 0.6, 0.4), tip], 0.0025, "#3f6a3a r0.8", bunch)
		ball(0.02, tip, ["#f3efe2 r0.8", "#1c3a94 r0.8", "#d8a838 r0.8"][i % 3], bunch)
	return bunch


func _leave_mint() -> void:
	if _mint != null:
		return
	_mint = pivot(Vector3(0.03, TOP + 0.008, 0.16))
	part(HotelParts.shared("hospital_ward_mint", func() -> Array:
		return [HotelParts.lathe([Vector2(0.008, 0), Vector2(0.014, 0.004), Vector2(0.014, 0.009), Vector2(0, 0.014)] as Array[Vector2], 0, -0.006, 0, "#f3efe2 r0.5"),
				HotelParts.box(0.016, 0.003, 0.014, -0.02, -0.001, 0, "#17307f r0.4"), HotelParts.box(0.016, 0.003, 0.014, 0.02, -0.001, 0, "#17307f r0.4")]), Vector3.ZERO, _mint)
	handle("Take the peppermint", Vector3(0.1, 0.07, 0.08), Vector3(0, 0.02, 0), func(player: Player) -> void:
		_mint.queue_free()
		_mint = null
		Sounds.play(player.camera, "pier_food_paper", Vector3(0, -0.1, -0.3), -14.0)
		Captions.say(self, "Somebody answered the bell while you were not looking, and left this. Peppermint."), _mint)


# The drawer

func _make_drawer() -> void:
	_drawer = pivot(Vector3(0, 0.6, 0.0))
	part(HotelParts.shared("hospital_ward_drawer", func() -> Array:
		return [HotelParts.box(0.37, 0.12, 0.018, 0, -0.06, 0.2, "#ece9de r0.22", 0.006), HotelParts.box(0.34, 0.008, 0.34, 0, -0.05, 0.02, "#dcd6c4 r0.5"),
				HotelParts.box(0.008, 0.08, 0.34, -0.17, -0.05, 0.02, "#dcd6c4 r0.5"), HotelParts.box(0.008, 0.08, 0.34, 0.17, -0.05, 0.02, "#dcd6c4 r0.5"),
				HotelParts.turned(HotelParts.cylinder(0.026, 0.022, 0, -0.011, 0.22, STEEL), Vector3(90, 0, 0)),
				HotelParts.box(0.12, 0.022, 0.2, -0.095, -0.042, 0.04, "#efece2 r0.95", 0.008), HotelParts.box(0.17, 0.002, 0.13, 0.065, -0.041, 0.08, "#f3edd8 r0.9")]), Vector3.ZERO, _drawer)
	var note := words(String(_facts.get("drawer", "")), 0.0165, Vector3(0.065, -0.037, 0.08), Color("25356b"), "hand", _drawer)
	note.rotation.x = -PI / 2.0
	note.line_spacing = -14.0
	note.hide()
	_drawer_handle = handle("Open the drawer", Vector3(0.38, 0.14, 0.06), Vector3(0, 0, 0.21), func(_player: Player) -> void:
		_is_open = not _is_open
		note.show()
		_drawer_handle.prompt = "Close the drawer" if _is_open else "Open the drawer"
		sound("hotel_drawer", Vector3(0, 0.6, 0.2), -14.0, 1.1 if _is_open else 0.95)
		var slide := create_tween().set_trans(Tween.TRANS_SINE)
		slide.tween_property(_drawer, ^"position:z", 0.22 if _is_open else 0.0, 0.4)
		if not _is_open:
			slide.tween_callback(note.hide), _drawer)


# What each patient left

func _show() -> void:
	match who:
		"quill":
			_own.prompt = "Wind the clock" if need else "Listen to the clock"
			_run(not need, "loop_hotel_tick", 1.0)
		"renner":
			_moving.visible = steps != 1 and need
			_more.visible = not need
			_own.prompt = "Take the empty carafe" if need else "Pour a glass of water"
			HotelParts.allow(_own, steps != 1)
		"tull":
			_run(true, "loop_hospital_ward_stations", 1.0)
			_tune()
		"moss":
			_own.prompt = "Turn the page"
			_show_page()
		"abbott":
			_own.prompt = "Slow the metronome" if need else "Start the metronome"
			set_process(need)
		"crane":
			_own.prompt = "Put the glasses in their case" if need else "Open the glasses case"
			_moving.position = Vector3(-0.02, 0.012, 0.15) if need else Vector3(0.12, 0.012, 0.06)
			_moving.visible = need
			_more.rotation.x = deg_to_rad(-105.0) if need else 0.0


func _run(now: bool, id: String, pitch: float) -> void:
	if _sound == null:
		_sound = loop(id, Vector3(0, TOP + 0.08, 0.05), -16.0, 6.0)
	_sound.pitch_scale = pitch
	if now and not _sound.playing:
		_sound.play()
	elif not now:
		_sound.stop()
	set_process(now and who == "quill")


## Mr. Quill's clock, Mrs. Abbott's metronome and Miss Moss's hiccups. Asleep otherwise.
func _process(delta: float) -> void:
	_clock += delta
	if who == "quill":
		_more.rotation.z = -floorf(_clock * 2.0) * TAU / 120.0
	elif who == "abbott":
		var tempo := TEMPOS[mini(steps, TEMPOS.size() - 1)]
		var before := sin((_clock - delta) * PI * tempo)
		var swing := sin(_clock * PI * tempo)
		_moving.rotation.z = swing * 0.42
		if signf(before) != signf(swing):
			sound("mall_metronome", Vector3(0.03, TOP + 0.1, 0.05), -20.0, 0.85)


func _make_quill() -> void:
	var clock := pivot(Vector3(0.1, TOP, 0.06))
	clock.rotation.y = -0.15
	part(HotelParts.shared("hospital_ward_alarm", func() -> Array:
		var made: Array = [HotelParts.turned(HotelParts.cylinder(0.115, 0.055, 0, 0.045, 0, "#17307f r0.25"), Vector3(90, 0, 0)), HotelParts.turned(HotelParts.cylinder(0.1, 0.003, 0, 0.071, 0.028, "#f6f1e2 r0.5"), Vector3(90, 0, 0)),
			HotelParts.turned(HotelParts.cylinder(0.008, 0.03, -0.04, 0, 0.0, BRASS), Vector3(0, 0, -25)), HotelParts.turned(HotelParts.cylinder(0.008, 0.03, 0.04, 0, 0.0, BRASS), Vector3(0, 0, 25)),
			HotelParts.lathe([Vector2(0.022, 0), Vector2(0.02, 0.01), Vector2(0.008, 0.017), Vector2(0, 0.018)] as Array[Vector2], -0.03, 0.127, 0, BRASS), HotelParts.lathe([Vector2(0.022, 0), Vector2(0.02, 0.01), Vector2(0.008, 0.017), Vector2(0, 0.018)] as Array[Vector2], 0.03, 0.127, 0, BRASS)]
		for i: int in 12:
			var turn := TAU * i / 12.0
			made.append(HotelParts.turned(HotelParts.box(0.003, 0.009, 0.001, sin(turn) * 0.042, 0.068 + cos(turn) * 0.042, 0.03, "#23211f r0.6"), Vector3(0, 0, -rad_to_deg(turn))))
		return made), Vector3.ZERO, clock)
	_more = pivot(Vector3(0, 0.0725, 0.032), clock)
	box(Vector3(0.003, 0.036, 0.001), Vector3(0, 0.014, 0), "#23211f r0.6", _more)
	var hour := box(Vector3(0.004, 0.024, 0.001), Vector3(0.008, -0.005, -0.001), "#23211f r0.6", clock)
	hour.position = Vector3(0.0085, 0.0665, 0.031)
	hour.rotation.z = -deg_to_rad(125)
	_moving = pivot(Vector3(0, 0.072, -0.03), clock)
	part(HotelParts.shared("hospital_ward_key", func() -> Array:
		return [HotelParts.turned(HotelParts.cylinder(0.007, 0.02, 0, -0.01, -0.01, BRASS), Vector3(90, 0, 0)), HotelParts.box(0.036, 0.018, 0.003, 0, -0.009, -0.021, BRASS, 0.001)]), Vector3.ZERO, _moving)
	_own = handle("", Vector3(0.16, 0.18, 0.12), Vector3(0.1, TOP + 0.09, 0.06), func(_player: Player) -> void:
		if not need:
			Captions.say(self, "Tick. And from the pillow, half a beat behind it, tock.")
			return
		steps += 1
		sound("office80_clock_wind", Vector3(0.1, TOP, 0), -12.0, 0.9 + steps * 0.06)
		create_tween().tween_property(_moving, ^"rotation:z", _moving.rotation.z + PI, 0.45)
		if steps >= TURNS:
			_done()
			_show()
		else:
			Captions.say(self, ["One turn.", "Two.", "Three. It is thinking about it."][steps - 1], 1.4))


func _make_renner() -> void:
	_moving = pivot(DOSE + Vector3(0, 0, 0.13))
	part(carafe_mesh(false), Vector3.ZERO, _moving)
	_more = pivot(DOSE + Vector3(0, 0, 0.13))
	part(carafe_mesh(true), Vector3.ZERO, _more)
	_own = handle("", Vector3(0.14, 0.26, 0.14), DOSE + Vector3(0, 0.12, 0.13), func(player: Player) -> void:
		if not need:
			sound("hotel_pour", DOSE, -16.0, 1.2)
			Captions.say(self, "You pour one, and drink it. Cold, and a little bit cobalt.")
			return
		steps = 1
		var held := Held.new(&"ward_carafe", "Carafe", Vector3(0.12, 0.24, 0.12))
		var mesh := MeshInstance3D.new()
		mesh.mesh = carafe_mesh(false)
		held.add_child(mesh)
		held.data = {"water": 0.0}
		held.pose = Transform3D(Basis.IDENTITY, Vector3(0.22, -0.34, -0.5))
		Hands.of(player).take(held)
		sound("hotel_glass", DOSE, -18.0)
		_show())


static func carafe_mesh(full: bool) -> ArrayMesh:
	return HotelParts.shared("hospital_ward_carafe %s" % full, func() -> Array:
		var made: Array = [HotelParts.lathe([Vector2(0.048, 0), Vector2(0.056, 0.02), Vector2(0.056, 0.08), Vector2(0.028, 0.14), Vector2(0.024, 0.19), Vector2(0.032, 0.205), Vector2(0.029, 0.205), Vector2(0.02, 0.19), Vector2(0.024, 0.14), Vector2(0.052, 0.08), Vector2(0.05, 0.01), Vector2(0, 0.006)] as Array[Vector2], 0, 0, 0, "#dcecf0 r0.05 a0.35")]
		if full:
			made.push_front(HotelParts.lathe([Vector2(0.049, 0), Vector2(0.051, 0.07), Vector2(0.03, 0.118), Vector2(0, 0.118)] as Array[Vector2], 0, 0.008, 0, "#bcd8e4 r0.02 a0.5"))
		return made)


func _make_tull() -> void:
	_moving = pivot(Vector3(0.075, TOP + 0.05, 0.125))
	part(HotelParts.shared("hospital_ward_knob", func() -> Array:
		return [HotelParts.turned(HotelParts.cylinder(0.034, 0.016, 0, -0.008, 0, "#ece9de r0.3"), Vector3(90, 0, 0)), HotelParts.box(0.003, 0.012, 0.003, 0, 0.002, 0.008, "#17307f r0.3")]), Vector3.ZERO, _moving)
	_voice = Voice.add_to(self, Vector3(0, TOP + 0.08, 0.1), -8.0)
	_own = handle("Turn the radio down", Vector3(0.28, 0.2, 0.18), Vector3(0, TOP + 0.09, 0.05), func(_player: Player) -> void:
		sound("office80_dial_tick", Vector3(0, TOP, 0.1), -14.0)
		if steps >= 3:
			steps = 0
			_tune()
			return
		steps += 1
		_tune()
		if steps < 3:
			_voice.speak("hospital_ward/stations_%d" % steps)
			return
		_voice.quiet()
		if need:
			_done()
		)
	handle("Blow the whistle", Vector3(0.09, 0.06, 0.09), Vector3(-0.15, TOP + 0.03, 0.14), func(_player: Player) -> void:
		sound("subway_far_whistle", Vector3(-0.1, TOP, 0.1), -12.0, 1.15)
		Captions.say(self, "You blow it as softly as a whistle goes. Far off, something pulls out."))


func _tune() -> void:
	_own.prompt = "Turn the radio up" if steps >= 3 else "Turn the radio down"
	_sound.volume_db = [-15.0, -20.0, -26.0, -80.0][steps]
	_moving.rotation.z = -steps * 0.8


func _make_moss() -> void:
	var book := pivot(Vector3(0.08, TOP + 0.02, 0.09))
	book.rotation.y = 0.12
	for side: float in [-1.0, 1.0]:
		var label := words("", 0.0088, Vector3(side * 0.057, 0.0145, 0), Color("2a2622"), "serif", book)
		label.rotation.x = -PI / 2.0
		label.line_spacing = -8.0
		label.name = "Page%d" % (0 if side < 0.0 else 1)
	_more = book
	_moving = pivot(Vector3(0, 0.0125, 0), book)
	_moving.hide()
	box(Vector3(0.108, 0.0008, 0.16), Vector3(0.056, 0, 0), "#f3edd8 r0.9", _moving)
	_own = handle("", Vector3(0.24, 0.08, 0.18), Vector3(0.08, TOP + 0.04, 0.09), func(_player: Player) -> void:
		if _tween != null and _tween.is_running():
			return
		sound("page", Vector3(0, TOP, 0.1), -8.0)
		steps = (steps + 1) % (_facts.pages as Array).size()
		_moving.show()
		_moving.rotation.z = 0.0
		_tween = create_tween().set_trans(Tween.TRANS_SINE)
		_tween.tween_property(_moving, ^"rotation:z", PI, 0.6)
		_tween.tween_callback(func() -> void:
			_moving.hide()
			_show_page()
			if need:
				_done()))


func _show_page() -> void:
	var pages: Array = _facts.get("pages", ["", ""])
	var spread: Array = pages[steps % pages.size()]
	for i: int in 2:
		(_more.get_node("Page%d" % i) as Label3D).text = spread[i]


func _make_abbott() -> void:
	_moving = pivot(Vector3(0.03, TOP + 0.05, 0.075))
	part(HotelParts.shared("hospital_ward_arm", func() -> Array:
		return [HotelParts.box(0.004, 0.13, 0.002, 0, 0, 0, STEEL), HotelParts.box(0.016, 0.018, 0.006, 0, 0.085, 0, BRASS, 0.002)]), Vector3.ZERO, _moving)
	_own = handle("", Vector3(0.14, 0.24, 0.14), Vector3(0.03, TOP + 0.11, 0.05), func(_player: Player) -> void:
		if not need:
			need = true
			steps = 0
			_show()
			return
		steps += 1
		sound("click", Vector3(0, TOP, 0), -18.0, 1.4)
		if steps < TEMPOS.size():
			Captions.say(self, ["", "Andante.", "Adagio. The room slows down with it."][steps], 1.8)
			return
		set_process(false)
		create_tween().tween_property(_moving, ^"rotation:z", 0.0, 0.8).set_trans(Tween.TRANS_SINE)
		_done()
		_show())


func _make_ivy() -> void:
	var milk := handle("Touch the glass", Vector3(0.1, 0.16, 0.1), Vector3(0.1, TOP + 0.08, 0.08), func(_player: Player) -> void:
		sound("hotel_glass", Vector3(0.1, TOP, 0), -24.0)
		Captions.say(self, "Empty. She drank it after all." if _ward != null and _ward.ivy_sleeps() else "Warm. It is always just this warm."))
	milk.name = "Milk"
	_moving = cylinder(0.026, 0.072, Vector3(0.1, TOP + 0.042, 0.08), "#f8f4ea r0.4")


## Bed 9's milk, all night untouched.
func drink(empty: bool) -> void:
	if who == "ivy":
		_moving.visible = not empty


func _make_crane() -> void:
	var case := pivot(Vector3(0.1, TOP, 0.1))
	case.rotation.y = 0.2
	part(HotelParts.shared("hospital_ward_case", func() -> Array: return [HotelParts.box(0.16, 0.022, 0.065, 0, 0, 0, "#4c1712 r0.5", 0.009), HotelParts.box(0.14, 0.002, 0.046, 0, 0.0215, 0, "#17307f r0.9")]), Vector3.ZERO, case)
	_more = pivot(Vector3(0, 0.023, -0.032), case)
	part(HotelParts.shared("hospital_ward_case_lid", func() -> Array: return [HotelParts.box(0.16, 0.014, 0.065, 0, 0, 0.032, "#4c1712 r0.5", 0.006)]), Vector3.ZERO, _more)
	_moving = pivot(Vector3.ZERO, case)
	part(HotelParts.shared("hospital_ward_glasses", func() -> Array:
		var made: Array = []
		for side: float in [-1.0, 1.0]:
			var rim: Array[Vector3] = []
			for i: int in 17:
				rim.append(Vector3(side * 0.031 + cos(TAU * i / 16.0) * 0.022, 0.022 + sin(TAU * i / 16.0) * 0.019, 0.0))
			made.append(HotelParts.tube(rim, 0.0016, "#23211f r0.4"))
			made.append(HotelParts.tube([Vector3(side * 0.054, 0.026, 0), Vector3(side * 0.056, 0.024, -0.09), Vector3(side * 0.054, 0.01, -0.105)] as Array[Vector3], 0.0014, "#23211f r0.4"))
		made.append(HotelParts.tube([Vector3(-0.01, 0.026, 0), Vector3(0, 0.029, 0.002), Vector3(0.01, 0.026, 0)] as Array[Vector3], 0.0014, "#23211f r0.4"))
		return made), Vector3.ZERO, _moving)
	_own = handle("", Vector3(0.24, 0.12, 0.2), Vector3(0.09, TOP + 0.05, 0.11), func(_player: Player) -> void:
		if _tween != null and _tween.is_running():
			return
		_tween = create_tween().set_trans(Tween.TRANS_SINE)
		if not need:
			need = true
			_moving.show()
			_tween.tween_property(_more, ^"rotation:x", deg_to_rad(-105.0), 0.4)
			_tween.tween_property(_moving, ^"position", Vector3(-0.02, 0.012, 0.15), 0.5)
			_tween.tween_callback(_show)
			return
		_tween.tween_property(_moving, ^"position", Vector3(0, 0.05, 0.04), 0.35)
		_tween.tween_property(_moving, ^"position", Vector3(0, 0.004, 0.0), 0.3)
		_tween.parallel().tween_property(_moving, ^"scale:y", 0.3, 0.3)
		_tween.tween_property(_more, ^"rotation:x", 0.0, 0.3)
		_tween.tween_callback(func() -> void:
			sound("hotel_lib_piece", Vector3(0.1, TOP, 0.1), -10.0, 0.8)
			_moving.scale.y = 1.0
			_done()
			_show()))
	handle("Click the flashlight", Vector3(0.1, 0.07, 0.24), Vector3(-0.15, TOP + 0.03, 0.09), _flash)


func _make_dray() -> void:
	handle("Look in the notebook", Vector3(0.18, 0.08, 0.2), Vector3(0.09, TOP + 0.03, 0.08), func(_player: Player) -> void:
		var dreams: Array = _facts.get("dreams", [""])
		sound("page", Vector3(0, TOP, 0.1), -14.0, 1.1)
		Captions.say(self, dreams[steps % dreams.size()], 4.5)
		steps += 1)


func _make_lindgren() -> void:
	handle("Try the squeegee", Vector3(0.2, 0.14, 0.12), Vector3(-0.08, TOP + 0.06, 0.12), func(_player: Player) -> void:
		sound("aquarium_squeak", Vector3(0, TOP, 0.1), -16.0, 1.2)
		Captions.say(self, "One stroke, left to right, across the air. It looks cleaner."))


func _make_visitor() -> void:
	handle("Drink the water", Vector3(0.1, 0.16, 0.1), Vector3(0.12, TOP + 0.07, 0.08), func(player: Player) -> void:
		Sounds.play(player.camera, "slurp", Vector3(0, -0.1, -0.2), -16.0)
		Captions.say(self, "It was poured for you, some time ago, and it is still cold."))


func _flash(_player: Player) -> void:
	if _beam == null:
		_beam = cylinder(0.018, 0.002, Vector3(-0.15, TOP + 0.024, 0.186), "#fff0c8 g3")
		_beam.rotation.x = PI / 2.0
		_beam.hide()
	_beam.visible = not _beam.visible
	sound("click", Vector3(-0.15, TOP, 0.1), -14.0)
	if _beam.visible:
		Captions.say(self, "It lights exactly one thing at a time. That is the job.", 2.6)
