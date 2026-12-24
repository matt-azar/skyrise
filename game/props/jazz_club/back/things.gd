class_name LullBackThings
extends LullBackProp
## Small things on shelves and tables in the band room and the dressing room.

const BRASS := "#c79a4a r0.25 m0.95"
const NICKEL := "#c9c8c4 r0.25 m1"

@export_enum("mutes", "hot_plate", "dominoes", "lost", "throat", "flowers", "hats", "shoes", "tuesday", "gloves") var kind := "mutes"
@export var paint := "#b3303a r0.7" ## For flowers.
@export var card := ""

var on := false
var played := 0

var _use: Interactable
var _parts: Array[Node3D] = []
var _glow: MeshInstance3D
var _lamp: OmniLight3D
var _noise: AudioStreamPlayer3D
var _busy := false


func _ready() -> void:
	remember()
	call("_" + kind)


# --- Band room

func _mutes() -> void:
	var made := BowlingAssembly.new()
	made.box(Vector3(1.0, 0.022, 0.17), Vector3(0, 0, 0.085), "#6b4629 r0.55")
	for x: float in [-0.42, 0.42]:
		made.prism(PackedVector2Array([Vector2(0, 0), Vector2(0.13, 0), Vector2(0, -0.12)]), 0.018, Vector3(x, -0.011, 0), "#6b4629 r0.55", Vector3(0, -90, 0))
	made.lathe([Vector2(0.052, 0), Vector2(0.05, 0.03), Vector2(0.026, 0.12), Vector2(0.018, 0.15), Vector2(0, 0.15)], Vector3(-0.42, 0.011, 0.09), "#c9c8c4 r0.3 m0.9", Vector3.ZERO, 22)
	made.lathe([Vector2(0.03, 0), Vector2(0.062, 0.012), Vector2(0.068, 0.045), Vector2(0.03, 0.055), Vector2(0.024, 0.12), Vector2(0.018, 0.14), Vector2(0, 0.14)], Vector3(-0.25, 0.011, 0.09), "#7a2430 r0.45", Vector3.ZERO, 22)
	made.lathe([Vector2(0.03, 0), Vector2(0.046, 0.02), Vector2(0.05, 0.055), Vector2(0.03, 0.09), Vector2(0.022, 0.12), Vector2(0, 0.12)], Vector3(-0.09, 0.011, 0.09), "#d6d0c0 r0.2 m1", Vector3.ZERO, 22)
	made.lathe([Vector2(0.066, 0), Vector2(0.068, 0.008), Vector2(0.056, 0.05), Vector2(0.02, 0.066), Vector2(0, 0.067)], Vector3(0.08, 0.011, 0.09), "#3a201c r0.8", Vector3.ZERO, 22)
	made.lathe([Vector2(0.11, 0), Vector2(0.113, 0.006), Vector2(0.075, 0.01), Vector2(0.074, 0.07), Vector2(0.05, 0.1), Vector2(0, 0.105)], Vector3(0.3, 0.011, 0.1), "#17151a r0.9", Vector3.ZERO, 26)
	put(made)
	var each: Array = [["Look at the straight mute", -0.42, 0.15, "The straight mute. Sounds like bad news over a good telephone."], ["Look at the cup mute", -0.25, 0.14, "The cup mute. For talking about someone who’s in the room."], ["Look at the stem mute", -0.09, 0.12, "The stem’s gone. Teddy says it’s better without. Vane says nothing, loudly."],
		["Look at the plunger", 0.08, 0.07, "A sink plunger, without the stick. Mrs. Tibbs has been told it’s an instrument."], ["Look at the derby", 0.3, 0.11, "A derby with a hole worn in the crown by eighteen years of trumpet."]]
	for one: Array in each:
		look(one[0], Vector3(0.14, float(one[2]) + 0.03, 0.16), Vector3(float(one[1]), 0.011 + float(one[2]) / 2.0, 0.09), [one[3]], self, "jazz_back_box", -10.0)


func _hot_plate() -> void:
	var made := BowlingAssembly.new()
	made.rounded(Vector3(0.3, 0.05, 0.28), 0.012, Vector3(0, 0.04, 0), "#e3ddcb r0.35")
	for x: float in [-0.12, 0.12]:
		for z: float in [-0.1, 0.1]:
			made.cylinder(0.012, 0.018, Vector3(x, 0.009, z), "#1b1a1c r0.8", Vector3.ZERO, 10)
	made.cylinder(0.095, 0.008, Vector3(0, 0.068, -0.01), "#2b2a2b r0.5 m0.6", Vector3.ZERO, 28)
	made.lathe([Vector2(0.08, 0), Vector2(0.088, 0.008), Vector2(0.09, 0.085), Vector2(0.093, 0.09), Vector2(0.086, 0.088), Vector2(0.084, 0.01), Vector2(0, 0.008)], Vector3(0, 0.08, -0.01), "#2f5a6e r0.3", Vector3.ZERO, 26)
	made.cylinder(0.084, 0.002, Vector3(0, 0.145, -0.01), "#8a4a24 r0.25", Vector3.ZERO, 24)
	made.tube([Vector3(0.09, 0.155, -0.01), Vector3(0.16, 0.165, 0.02), Vector3(0.25, 0.165, 0.05)], 0.009, "#17151a r0.5", 8)
	made.tube([Vector3(0.03, 0.142, 0.01), Vector3(-0.07, 0.2, 0.03), Vector3(-0.12, 0.225, 0.04)], 0.005, "#b88c52 r0.7", 8)
	put(made)
	_glow = part(Shapes.tube(PackedVector3Array(range(60).map(func(i: int) -> Vector3: return Vector3(cos(i * 0.42) * (0.088 - i * 0.0011), 0, sin(i * 0.42) * (0.088 - i * 0.0011)))), 0.0035, Blocks.material("#ff5a24 g2.2"), 5), Vector3(0, 0.074, -0.01))
	var knob := pivot(Vector3(0.09, 0.04, 0.142))
	_parts.append(knob)
	cylinder(0.014, 0.014, Vector3.ZERO, "#17151a r0.4", knob).rotation.x = PI / 2.0
	_noise = loop("loop_hotel_simmer", Vector3(0, 0.15, 0), -12.0, 6.0)
	_use = handle("", Vector3(0.34, 0.12, 0.14), Vector3(0, 0.05, 0.12), func(_player: Player) -> void:
		on = not on
		sound("switch", Vector3(0.09, 0.04, 0.14), -10.0)
		_heat())
	handle("Stir the pot", Vector3(0.26, 0.16, 0.2), Vector3(0, 0.18, -0.03), func(_player: Player) -> void:
		sound("hotel_wipe", Vector3(0, 0.15, 0), -22.0, 0.7)
		say("Red beans. Mrs. Tibbs’s note on the lid: “STIR, DON’T TASTE.” You taste. Oh, that’s good." if on else "Red beans, still warm. They want the plate on."))
	_heat()


func _heat() -> void:
	_use.prompt = "Turn off the hot plate" if on else "Turn on the hot plate"
	_glow.visible = on
	_parts[0].rotation.z = -1.9 if on else 0.0
	if on:
		_noise.play()
	else:
		_noise.stop()


## A game left half played. Lay a tile, and an answer is there when you look again.
func _dominoes() -> void:
	for i: int in 12:
		var tile := pivot(Vector3.ZERO)
		var made := BowlingAssembly.new()
		made.rounded(Vector3(0.05, 0.008, 0.025), 0.0025, Vector3(0, 0.005, 0), "#efe7d2 r0.3")
		made.box(Vector3(0.001, 0.0004, 0.021), Vector3(0, 0.0091, 0), "#17151a r0.6")
		var ends := [(i * 5 + 3) % 7, (i * 5 + 8) % 7] # Each tile matches the next.
		for side: int in 2:
			for dot: Vector2 in ([[], [Vector2.ZERO], [Vector2(-1, -1), Vector2(1, 1)], [Vector2(-1, -1), Vector2.ZERO, Vector2(1, 1)], [Vector2(-1, -1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, 1)], [Vector2(-1, -1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, 1), Vector2.ZERO], [Vector2(-1, -1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, 1), Vector2(-1, 0), Vector2(1, 0)]] as Array)[ends[side]]:
				made.cylinder(0.0018, 0.0004, Vector3((side * 2 - 1) * 0.0125 + dot.x * 0.0058, 0.0091, dot.y * 0.0066), "#17151a r0.6", Vector3.ZERO, 7)
		put(made, tile)
		_parts.append(tile)
	handle("Lay a domino", Vector3(0.6, 0.06, 0.36), Vector3(0, 0.03, 0), func(_player: Player) -> void:
		if _busy:
			return
		_busy = true
		played += 1
		sound("click", Vector3.ZERO, -8.0, 0.8)
		_lay()
		if played + 4 >= _parts.size():
			say("Blocked, both ends. Nobody wins. Nobody ever has.")
		elif played == 1:
			say("Your tile. Somebody will want a minute to think.")
		var home := club()
		if home == null:
			_busy = false
			return
		await after(1.5)
		home.when_unseen(self, Vector3(0, 0.02, 0), func() -> void:
			played = 0 if played + 4 >= _parts.size() else played + 1
			sound("click", Vector3.ZERO, -14.0, 0.75)
			_lay()
			_busy = false))
	_lay()


func _lay() -> void:
	var at := Vector3(-0.22, 0, -0.08)
	var turn := 0.0
	for i: int in _parts.size():
		_parts[i].visible = i < played + 4
		_parts[i].position = at
		_parts[i].rotation.y = turn
		if i == 5: # The line turns a corner, and comes back.
			at += Vector3(0.0385, 0, 0.0125)
			turn = -PI / 2.0
		elif i == 6:
			at += Vector3(-0.0125, 0, 0.0385)
			turn = PI
		else:
			at += Vector3(0.052, 0, 0) if i < 5 else Vector3(-0.052, 0, 0)


## Things people left, each on its own pin.
func _lost() -> void:
	var made := BowlingAssembly.new()
	made.box(Vector3(0.92, 0.62, 0.012), Vector3(0, 0, 0.008), "#b08a5a r1")
	for side: float in [-1.0, 1.0]:
		made.box(Vector3(0.96, 0.03, 0.024), Vector3(0, side * 0.31, 0.012), "#5a3a22 r0.5")
		made.box(Vector3(0.03, 0.65, 0.024), Vector3(side * 0.465, 0, 0.012), "#5a3a22 r0.5")
	made.box(Vector3(0.36, 0.07, 0.002), Vector3(0, 0.25, 0.016), "#e9dfc4 r0.9")
	# A glove, an earring, a key, a harmonica, a feather and a ticket.
	made.rounded(Vector3(0.075, 0.1, 0.012), 0.005, Vector3(-0.33, 0.02, 0.022), "#e6dabd r0.8")
	for n: int in 4:
		made.rounded(Vector3(0.016, 0.07, 0.012), 0.005, Vector3(-0.36 + n * 0.0195, 0.1 - 0.008 * absf(n - 1.5), 0.022), "#e6dabd r0.8")
	made.rounded(Vector3(0.016, 0.055, 0.012), 0.005, Vector3(-0.283, 0.05, 0.022), "#e6dabd r0.8", Vector3(0, 0, -28))
	made.ball(Vector3(0.014, 0.014, 0.008), Vector3(-0.13, 0.1, 0.02), BRASS, Vector3.ZERO, 10)
	made.ball(Vector3(0.016, 0.026, 0.012), Vector3(-0.13, 0.075, 0.022), "#7fc4b0 r0.05 m0.2", Vector3.ZERO, 10)
	made.tube([Vector3(0.05, 0.1, 0.02), Vector3(0.05, 0.035, 0.02)], 0.004, BRASS, 8)
	made.cylinder(0.014, 0.004, Vector3(0.05, 0.108, 0.02), BRASS, Vector3(90, 0, 0), 14)
	made.box(Vector3(0.014, 0.012, 0.004), Vector3(0.058, 0.044, 0.02), BRASS)
	made.rounded(Vector3(0.12, 0.028, 0.022), 0.006, Vector3(0.25, 0.09, 0.026), NICKEL)
	made.box(Vector3(0.11, 0.01, 0.006), Vector3(0.25, 0.09, 0.036), "#7a2430 r0.5")
	for n: int in 9:
		made.box(Vector3(0.03 - absf(n - 4) * 0.004, 0.017, 0.001), Vector3(-0.14 + n * 0.012, -0.1 - n * 0.013, 0.02), "#2f5a6e r0.8", Vector3(0, 0, 40))
	made.box(Vector3(0.1, 0.055, 0.0015), Vector3(0.12, -0.13, 0.017), "#d9694f r0.9", Vector3(0, 0, 6))
	made.lathe([Vector2(0.09, 0), Vector2(0.092, 0.004), Vector2(0.055, 0.01), Vector2(0.05, 0.05), Vector2(0.03, 0.06), Vector2(0, 0.055)], Vector3(0.32, -0.12, 0.02), "#3f5a48 r0.95", Vector3(90, 0, 0), 22)
	put(made)
	words("LEFT BEHIND", 0.036, Vector3(0, 0.25, 0.0175), Color("2a2620"), "typed")
	words("ADMIT ONE\nTUESDAY", 0.013, Vector3(0.12, -0.13, 0.0183), Color("2a1a14"), "deco").rotation.z = deg_to_rad(6)
	for one: Array in [["Look at the glove", Vector3(-0.32, 0.05, 0.03), "One ivory glove, left hand. “Back stairs, March.” It still holds its fingers up."], ["Look at the earring", Vector3(-0.13, 0.085, 0.03), "One earring. “Piano, inside.”"], ["Look at the key", Vector3(0.05, 0.07, 0.03), "A room key, no number. “Owner knows which.”"],
			["Look at the harmonica", Vector3(0.25, 0.09, 0.03), "A harmonica. “Key of A. Don’t tell Vane.”"], ["Look at the feather", Vector3(-0.09, -0.15, 0.03), "A blue feather. “From the ceiling. How?”"], ["Look at the ticket", Vector3(0.12, -0.13, 0.03), "Admit one, Tuesday. It hasn’t been torn."], ["Look at the hat", Vector3(0.32, -0.12, 0.05), "A green felt hat. “Hers. She’ll be back for it.” The pin is newer than the note."]]:
		look(one[0], Vector3(0.13, 0.13, 0.06), one[1], [one[2]])


# --- Dressing room

func _throat() -> void:
	var made := BowlingAssembly.new()
	made.lathe([Vector2(0.06, 0), Vector2(0.062, 0.01), Vector2(0.016, 0.02), Vector2(0.01, 0.03), Vector2(0.01, 0.2), Vector2(0, 0.2)], Vector3(-0.08, 0, -0.03), BRASS, Vector3.ZERO, 20)
	made.lathe([Vector2(0.018, -0.02), Vector2(0.02, 0.0), Vector2(0.05, 0.05), Vector2(0.058, 0.09), Vector2(0.054, 0.09), Vector2(0.046, 0.05), Vector2(0.0, 0.01)], Vector3(-0.08, 0.22, -0.03), "#d9694f r0.4", Vector3(70, 25, 0), 22)
	made.lathe([Vector2(0.02, 0), Vector2(0.026, 0.006), Vector2(0.026, 0.05), Vector2(0.01, 0.066), Vector2(0.008, 0.08), Vector2(0, 0.08)], Vector3(0.09, 0, 0.02), "#8a5a24 r0.1", Vector3.ZERO, 18)
	made.tube([Vector3(0.09, 0.078, 0.02), Vector3(0.03, 0.09, 0.05)], 0.003, NICKEL, 6)
	made.tube([Vector3(0.09, 0.078, 0.02), Vector3(0.13, 0.07, 0.0), Vector3(0.14, 0.03, -0.02)], 0.0025, "#17151a r0.8", 6)
	made.ball(Vector3(0.036, 0.036, 0.036), Vector3(0.14, 0.018, -0.025), "#7a2430 r0.8", Vector3.ZERO, 12)
	made.lathe([Vector2(0.034, 0), Vector2(0.03, 0.012), Vector2(0.036, 0.06), Vector2(0.033, 0.06), Vector2(0.028, 0.014), Vector2(0, 0.014)], Vector3(0.0, 0, 0.09), "#e6dabd r0.25", Vector3.ZERO, 18)
	made.cylinder(0.032, 0.002, Vector3(0.0, 0.045, 0.09), "#c98a3a r0.1", Vector3.ZERO, 16)
	put(made)
	_glow = part(Shapes.sphere(Vector3.ONE * 0.05, Blocks.material("#ff9a5a g2.5"), 12), Vector3(-0.05, 0.235, 0.03))
	_use = handle("", Vector3(0.14, 0.32, 0.16), Vector3(-0.08, 0.16, -0.02), func(_player: Player) -> void:
		on = not on
		sound("switch", Vector3(-0.08, 0.05, 0), -10.0)
		_warm()
		if on:
			say("You hold your throat up to it. Warm as a hand. Mee, may, mah, mo, moo."))
	look("Spray your throat", Vector3(0.12, 0.13, 0.12), Vector3(0.1, 0.05, 0.02), ["Menthol, glycerin, and something that isn’t on the label.", "Your next word comes out an octave lower."], self, "tv_makeup_spray")
	look("Sip the tea", Vector3(0.09, 0.09, 0.08), Vector3(0.0, 0.04, 0.095), ["Honey and lemon, still hot.", "The cup is as full as it was."], self, "hotel_pour", -24.0)
	_lamp = lamp(Vector3(-0.03, 0.26, 0.09), Color("#ff9a5a"), 0.5, 1.5)
	_warm()


func _warm() -> void:
	_use.prompt = "Switch off the warming lamp" if on else "Switch on the warming lamp"
	_glow.visible = on
	_lamp.visible = on


func _flowers() -> void:
	var made := BowlingAssembly.new()
	made.lathe([Vector2(0.045, 0), Vector2(0.05, 0.01), Vector2(0.036, 0.08), Vector2(0.05, 0.19), Vector2(0.062, 0.21), Vector2(0.056, 0.21), Vector2(0.045, 0.19), Vector2(0, 0.18)], Vector3.ZERO, "#cfdfe0 r0.05 m0.1", Vector3.ZERO, 22)
	var dark := Color(paint.get_slice(" ", 0)).darkened(0.35)
	for i: int in 15:
		var a := i * 2.4
		var out := 0.03 * sqrt(float(i))
		var tip := Vector3(cos(a) * out * 1.15, 0.37 - out * 0.75 + 0.012 * sin(i * 2.0), sin(a) * out * 1.15)
		made.tube([Vector3(cos(a) * 0.012, 0.16, sin(a) * 0.012), tip], 0.0028, "#4a6a3a r0.8", 5)
		var lean := Vector3(sin(a) * out * 260.0, 0, -cos(a) * out * 260.0)
		made.ball(Vector3(0.052, 0.046, 0.052), tip + Vector3(0, 0.012, 0), paint, lean, 10) # A rose: a bud in two cups of petals.
		made.lathe([Vector2(0.008, -0.012), Vector2(0.026, 0.004), Vector2(0.03, 0.03), Vector2(0.026, 0.028), Vector2(0.02, 0.012)], tip + Vector3(0, 0.006, 0), paint, lean, 9)
		made.ball(Vector3(0.022, 0.012, 0.022), tip + Vector3(0, 0.036, 0), "#" + dark.to_html(false) + " r0.8", lean, 8)
		if i % 2 == 0:
			made.ball(Vector3(0.028, 0.004, 0.06), tip * Vector3(1.3, 0.78, 1.3), "#3f5f38 r0.7", Vector3(25, -rad_to_deg(a) + 90.0, 0), 8)
	made.box(Vector3(0.09, 0.055, 0.0012), Vector3(0.05, 0.24, 0.085), "#efe7d0 r0.9", Vector3(-14, 18, 5))
	put(made)
	look("Read the card", Vector3(0.14, 0.09, 0.08), Vector3(0.05, 0.24, 0.09), [card])
	look("Smell the flowers", Vector3(0.28, 0.2, 0.2), Vector3(0, 0.39, 0), ["Cut this evening. There’s still water on them.", "Roses, and under them the smell of rain somewhere it’s raining."])


func _hats() -> void:
	var made := BowlingAssembly.new()
	made.cylinder(0.19, 0.16, Vector3(0, 0.08, 0), "#d9a08c r0.8", Vector3.ZERO, 32)
	for i: int in 16: # Stripes round the box.
		var a := TAU * i / 16.0
		made.box(Vector3(0.022, 0.155, 0.002), Vector3(sin(a) * 0.19, 0.08, cos(a) * 0.19), "#e9dfc4 r0.85", Vector3(0, rad_to_deg(a), 0))
	put(made)
	var hat := pivot(Vector3(0, 0.02, 0))
	var felt := BowlingAssembly.new()
	felt.lathe([Vector2(0.15, 0.06), Vector2(0.152, 0.066), Vector2(0.085, 0.075), Vector2(0.08, 0.12), Vector2(0.05, 0.145), Vector2(0, 0.14)], Vector3.ZERO, "#18203f r0.95", Vector3.ZERO, 26)
	felt.lathe([Vector2(0.086, 0.076), Vector2(0.084, 0.095)], Vector3.ZERO, "#d9694f r0.6", Vector3.ZERO, 26)
	felt.tube([Vector3(0.08, 0.09, 0), Vector3(0.12, 0.15, -0.03), Vector3(0.1, 0.21, -0.09)], 0.004, "#e9dfc4 r0.9", 6)
	put(felt, hat)
	var lid := pivot(Vector3(0, 0.16, 0))
	var top := BowlingAssembly.new()
	top.cylinder(0.197, 0.045, Vector3(0, 0.022, 0), "#d9694f r0.75", Vector3.ZERO, 32)
	top.tube([Vector3(-0.1, 0.045, 0), Vector3(-0.05, 0.09, 0), Vector3(0.05, 0.09, 0), Vector3(0.1, 0.045, 0)], 0.004, "#e9dfc4 r0.9", 6)
	put(top, lid)
	var box_ := opener("Open the hatbox", "Close the hatbox", Vector3(0.4, 0.1, 0.4), Vector3(0, 0.03, 0), lid, func(t: float) -> void:
		lid.position = Vector3(0.12 * t, 0.16 + 0.03 * t, 0.17 * t)
		lid.rotation.x = 1.15 * t
		hat.position.y = 0.02 + 0.06 * t, ["hotel_coat", "hotel_coat"])
	box_.used.connect(func(_player: Player) -> void:
		if box_.is_open:
			say("A blue hat with one feather. Inside the crown, a paper: “Not yet.”"))


func _shoes() -> void:
	var paints: Array[String] = ["#c79a4a r0.3 m0.7", "#7a2430 r0.3", "#e6dabd r0.35"]
	for i: int in paints.size():
		for side: float in [-1.0, 1.0]:
			var made := BowlingAssembly.new() # Evening shoes, with a heel and a strap.
			var p := paints[i]
			made.tube([Vector3(0, 0.062, 0.075), Vector3(0, 0.05, 0.03), Vector3(0, 0.02, -0.03), Vector3(0, 0.009, -0.1)], 0.022, p, 10)
			made.ball(Vector3(0.062, 0.034, 0.1), Vector3(0, 0.02, -0.085), p, Vector3(4, 0, 0), 14)
			made.lathe([Vector2(0.006, 0), Vector2(0.008, 0.02), Vector2(0.018, 0.06)], Vector3(0, 0, 0.08), p, Vector3.ZERO, 10)
			made.lathe([Vector2(0.024, 0), Vector2(0.027, 0.03), Vector2(0.024, 0.032)], Vector3(0, 0.06, 0.075), p, Vector3.ZERO, 12)
			made.ball(Vector3(0.036, 0.01, 0.07), Vector3(0, 0.062, 0.05), "#e6c9c0 r0.9", Vector3(18, 0, 0), 10)
			made.tube([Vector3(-0.026, 0.05, 0.04), Vector3(0, 0.085, 0.025), Vector3(0.026, 0.05, 0.04)], 0.003, p, 6)
			var shoe := put(made, self, Vector3(-0.26 + i * 0.26 + side * 0.045, 0, 0))
			shoe.rotation.y = PI + side * 0.1
	look("Look at the stage shoes", Vector3(0.78, 0.16, 0.26), Vector3(0, 0.08, 0), ["Gold, for up-tempo. Red, for trouble. Ivory, for the last number.", "Scuffed underneath, spotless on top. Like everything here."])


func _gloves() -> void:
	var made := BowlingAssembly.new()
	for side: float in [-1.0, 1.0]: # On a stand of two wooden hands.
		var x := side * 0.075
		made.cylinder(0.034, 0.012, Vector3(x, 0.006, 0), "#5a3a22 r0.4", Vector3.ZERO, 18)
		made.lathe([Vector2(0.03, 0), Vector2(0.034, 0.05), Vector2(0.026, 0.2), Vector2(0.03, 0.24), Vector2(0.024, 0.27), Vector2(0, 0.27)], Vector3(x, 0.01, 0), "#e6dabd r0.35", Vector3.ZERO, 16)
		for n: int in 4:
			made.tube([Vector3(x - 0.02 + n * 0.0135, 0.262, 0), Vector3(x - 0.025 + n * 0.017, 0.335 - 0.006 * absf(n - 1.5) * 2.0, 0.006)], 0.0068, "#e6dabd r0.35", 8)
		made.tube([Vector3(x + side * -0.024, 0.225, 0.006), Vector3(x + side * -0.044, 0.265, 0.02)], 0.0072, "#e6dabd r0.35", 8)
	put(made)
	look("Try on the gloves", Vector3(0.24, 0.36, 0.12), Vector3(0, 0.18, 0), ["Satin, to the elbow. Your hands look like somebody else’s, telling a story.", "You put them back on the wooden hands, which seem relieved."], self, "hotel_coat", -14.0)


## Tuesday's. All of it clean, and set out in a row.
func _tuesday() -> void:
	var made := BowlingAssembly.new()
	made.rounded(Vector3(0.46, 0.006, 0.28), 0.002, Vector3(0, 0.003, 0), "#f2eee4 r1")
	for i: int in 3:
		made.rounded(Vector3(0.15, 0.018, 0.11), 0.007, Vector3(-0.13, 0.016 + i * 0.017, 0.02), "#dfe6ea r1")
	made.rounded(Vector3(0.055, 0.014, 0.2), 0.006, Vector3(0.02, 0.018, 0.0), "#c9c8c4 r0.25 m1")
	made.box(Vector3(0.045, 0.02, 0.1), Vector3(0.02, 0.032, -0.045), "#e6d6b0 r0.9")
	made.lathe([Vector2(0.026, 0), Vector2(0.031, 0.1), Vector2(0.029, 0.1), Vector2(0.024, 0.005), Vector2(0, 0.005)], Vector3(0.12, 0.006, -0.05), "#dfeaea r0.05 a0.35", Vector3.ZERO, 20)
	made.cylinder(0.027, 0.07, Vector3(0.12, 0.046, -0.05), "#cfe4ea r0.02 a0.4", Vector3.ZERO, 18)
	made.tube([Vector3(0.11, 0.012, 0.08), Vector3(0.18, 0.012, 0.075)], 0.003, "#2a2f4a r0.5", 6)
	made.box(Vector3(0.1, 0.06, 0.001), Vector3(0.155, 0.032, 0.12), "#efe7d0 r0.9", Vector3(-20, 0, 0))
	put(made)
	words("Tuesday", 0.026, Vector3(0.155, 0.033, 0.1212), Color("2a2f4a"), "serif_italic").rotation.x = deg_to_rad(-20)
	look("Look at what’s set out", Vector3(0.48, 0.14, 0.3), Vector3(0, 0.07, 0), ["A folded towel, a hairbrush with no hair in it, a pencil, a glass of water. The card says “Tuesday.”", "There’s ice in the water.", "You straighten the pencil. It was already straight."])


func capture() -> Dictionary:
	return {"on": on, "played": played}


func restore(state: Dictionary) -> void:
	on = bool(state.get("on", false))
	played = clampi(int(state.get("played", 0)), 0, 7)
	match kind:
		"hot_plate":
			_heat()
		"throat":
			_warm()
		"dominoes":
			_lay()
