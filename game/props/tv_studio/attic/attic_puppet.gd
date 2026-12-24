class_name AtticPuppet
extends Node3D
## One of the hand puppets of "The Attic Window". The origin is the hem of its
## sleeve, and it faces +Z. It has a head, a jaw and two arms to move.

const KINDS: Array[StringName] = [&"owl", &"moth", &"pigeon", &"moon"]
const NAMES: Dictionary[StringName, String] = {
	&"owl": "Miss Overdue", &"moth": "Mr. Dimly", &"pigeon": "Cooper", &"moon": "Little Late",
}
const NOISES: Dictionary[StringName, Array] = {
	&"owl": ["hoo", "whoom", "shuff", "hoo-ip", "tuh", "whit", "shhh"],
	&"moth": ["fmm", "flim", "wuv", "thrum", "piff", "oom", "flup"],
	&"pigeon": ["prroo", "coo", "brup", "roo-coo", "tok", "prrt", "ah-coo"],
	&"moon": ["wee", "oh", "lala", "yumm", "eep", "ooloo", "mim"],
}

var kind: StringName = &"owl"
var head: Node3D
var jaw: Node3D
var arms: Array[Node3D] = []
## Where the mouth, head and arms are heading. The stage changes these.
var open := 0.0
var look := Vector2.ZERO # Yaw and pitch of the head, in radians.
var wave := 0.0

var _open_now := 0.0


static func make(new_kind: StringName) -> AtticPuppet:
	var puppet := AtticPuppet.new()
	puppet.kind = new_kind
	puppet.name = String(new_kind).capitalize()
	puppet.head = _pivot(puppet, Vector3(0, 0.235, 0))
	puppet.jaw = _pivot(puppet.head, Vector3.ZERO)
	puppet.call(&"_build_" + String(new_kind))
	for node: Node3D in [puppet, puppet.head, puppet.jaw] + puppet.arms:
		AtticKit.fuse(node)
	puppet.settle(1.0)
	return puppet


static func _pivot(parent: Node3D, at: Vector3) -> Node3D:
	var node := Node3D.new()
	node.position = at
	parent.add_child(node)
	return node


## Eases every part toward where it should be. `part` is 0 to 1.
func settle(part: float) -> void:
	_open_now = lerpf(_open_now, open, minf(part * 2.0, 1.0))
	jaw.rotation.x = _open_now * 0.6
	head.rotation = head.rotation.lerp(Vector3(look.y - _open_now * 0.14, look.x, 0), part)
	for i: int in arms.size():
		var side := -1.0 if i == 0 else 1.0
		arms[i].rotation.z = lerpf(arms[i].rotation.z, side * (0.25 + wave * 1.5), part)


## A few words of its own language.
func babble(words := 4) -> String:
	var said := PackedStringArray()
	for i: int in words:
		said.append(String(NOISES[kind].pick_random()))
	var text := ", ".join(said)
	return text[0].to_upper() + text.substr(1) + "."


func _arm(at: Vector3) -> Node3D:
	var arm := _pivot(self, at)
	arms.append(arm)
	return arm


func _sleeve(paint: String, wide := 0.085) -> void:
	AtticKit.lathe(self, [Vector2(wide, 0), Vector2(wide * 1.06, 0.03), Vector2(wide * 0.98, 0.1), Vector2(wide * 0.72, 0.17), Vector2(0.045, 0.225), Vector2(0.0, 0.235)], Vector3.ZERO, paint, Vector3.ZERO, 20, Vector2(1.0, 0.8))


func _eye(at: Vector3, wide: float, white: String, pupil := 0.5) -> void:
	AtticKit.ball(head, Vector3(wide, wide, wide * 0.6), at, white)
	AtticKit.ball(head, Vector3(wide * pupil, wide * pupil, wide * 0.3), at + Vector3(0, 0, wide * 0.21), "#0c0a0c r0.1")
	AtticKit.ball(head, Vector3.ONE * wide * 0.13, at + Vector3(wide * 0.1, wide * 0.12, wide * 0.34), "#fffaf0 r0.2 g1", Vector3.ZERO, 8)


## Half of a round head: the upper part, or the jaw that hinges at the back.
func _half(parent: Node3D, size: Vector3, upper: bool, paint: String, at := Vector3.ZERO) -> void:
	var outline: Array[Vector2] = []
	for i: int in 9:
		var angle := (PI / 2.0) * i / 8.0
		outline.append(Vector2(cos(angle) * 0.5, sin(angle) * size.y / 2.0) if upper else Vector2(sin(angle) * 0.5, -cos(angle) * size.y / 2.0))
	AtticKit.lathe(parent, outline, at, paint, Vector3.ZERO, 24, Vector2(size.x, size.z))
	var inside: Array[Vector2] = [Vector2(0.47, 0), Vector2(0, 0.001)]
	if upper:
		inside = [Vector2(0, -0.001), Vector2(0.47, 0)]
	AtticKit.lathe(parent, inside, at, "#6a1c22 r0.8", Vector3.ZERO, 24, Vector2(size.x, size.z))


func _build_owl() -> void:
	const BROWN := "#7a4a2a r0.95"
	const PALE := "#e0c89c r0.95"
	_sleeve("#6a3c22 r0.95")
	AtticKit.ball(self, Vector3(0.115, 0.19, 0.06), Vector3(0, 0.1, 0.045), PALE)
	for row: int in 4:
		for i: int in 3:
			AtticKit.cut(self, [Vector2(-0.011, 0.006), Vector2(0, -0.012), Vector2(0.011, 0.006), Vector2(0, 0)], 0.004,
					Vector3((i - 1) * 0.028 + (row % 2) * 0.012, 0.06 + row * 0.03, 0.076 - absf(i - 1.0) * 0.008 - absf(row - 1.4) * 0.003), "#8a5a34 r0.9")
	# A teal cardigan, open at the front.
	for side: float in [-1.0, 1.0]:
		AtticKit.ball(self, Vector3(0.085, 0.2, 0.15), Vector3(side * 0.055, 0.1, -0.004), "#2f6f73 r0.95", Vector3(0, 0, side * 0.1))
		AtticKit.ball(self, Vector3.ONE * 0.012, Vector3(side * 0.042, 0.075, 0.074), "#c79a3a r0.4", Vector3.ZERO, 8)
		var wing := _arm(Vector3(side * 0.082, 0.165, 0.0))
		AtticKit.ball(wing, Vector3(0.045, 0.15, 0.09), Vector3(side * 0.012, -0.065, 0), "#2f6f73 r0.95")
		for i: int in 3:
			AtticKit.ball(wing, Vector3(0.022, 0.06, 0.03), Vector3(side * 0.012, -0.135, (i - 1) * 0.026), BROWN, Vector3((i - 1) * -0.25, 0, 0), 10)
	AtticKit.ball(head, Vector3(0.215, 0.19, 0.18), Vector3(0, 0.075, 0), BROWN)
	AtticKit.ball(head, Vector3(0.18, 0.09, 0.15), Vector3(0, 0.02, 0.012), "#8a5a34 r0.95")
	for side: float in [-1.0, 1.0]:
		AtticKit.ball(head, Vector3(0.108, 0.12, 0.05), Vector3(side * 0.047, 0.075, 0.067), PALE, Vector3(0, side * 0.22, 0))
		_eye(Vector3(side * 0.045, 0.08, 0.088), 0.05, "#e8a02c r0.15", 0.56)
		AtticKit.ring(head, 0.036, 0.0032, Vector3(side * 0.045, 0.08, 0.108), "#d0a850 r0.25 m1", Vector3(0, side * 0.12, 0))
		AtticKit.tube(head, [Vector3(side * 0.08, 0.085, 0.104), Vector3(side * 0.104, 0.09, 0.05), Vector3(side * 0.108, 0.09, 0.0)], 0.0024, "#d0a850 r0.25 m1", 6)
		# Ear tufts, a little uneven.
		AtticKit.lathe(head, [Vector2(0.0, 0.0), Vector2(0.026, 0.012), Vector2(0.014, 0.05), Vector2(0.0, 0.085)], Vector3(side * 0.068, 0.135, 0.0), BROWN, Vector3(-0.1, 0, side * -0.42), 10)
		AtticKit.ball(head, Vector3(0.062, 0.014, 0.02), Vector3(side * 0.045, 0.121, 0.09), "#54301c r0.95", Vector3(0, 0, side * 0.25), 10)
	AtticKit.tube(head, [Vector3(-0.012, 0.084, 0.11), Vector3(0, 0.09, 0.115), Vector3(0.012, 0.084, 0.11)], 0.0026, "#d0a850 r0.25 m1", 6)
	# The beak: a hooked top, and a lower half that opens.
	AtticKit.lathe(head, [Vector2(0, 0), Vector2(0.006, 0.012), Vector2(0.018, 0.04), Vector2(0.012, 0.052), Vector2(0, 0.056)], Vector3(0, 0.018, 0.116), "#d08a2a r0.4", Vector3(-0.3, 0, 0), 12)
	jaw.position = Vector3(0, 0.028, 0.075)
	AtticKit.lathe(jaw, [Vector2(0, 0), Vector2(0.013, 0.02), Vector2(0.014, 0.034), Vector2(0, 0.036)], Vector3(0, -0.016, 0.052), "#b8741f r0.4", Vector3(1.9, 0, 0), 12)
	AtticKit.ball(jaw, Vector3(0.07, 0.035, 0.05), Vector3(0, -0.018, 0.02), "#8a5a34 r0.95")
	# A pencil behind one tuft.
	AtticKit.tube(head, [Vector3(0.112, 0.1, -0.06), Vector3(0.1, 0.13, 0.07)], 0.005, "#c79a3a r0.5", 6)
	AtticKit.ball(head, Vector3.ONE * 0.011, Vector3(0.112, 0.099, -0.062), "#c06a6a r0.8", Vector3.ZERO, 8)


func _build_moth() -> void:
	const FUR := "#cdbfa8 r1"
	const COAT := "#d8a52c r0.35"
	AtticKit.lathe(self, [Vector2(0.108, 0), Vector2(0.11, 0.008), Vector2(0.092, 0.08), Vector2(0.07, 0.16), Vector2(0.046, 0.215), Vector2(0, 0.225)], Vector3.ZERO, COAT, Vector3.ZERO, 20, Vector2(1.0, 0.8))
	AtticKit.box(self, Vector3(0.014, 0.2, 0.006), Vector3(0.012, 0.105, 0.077), "#b88a20 r0.4", Vector3(-0.17, 0, 0))
	for i: int in 3:
		AtticKit.ball(self, Vector3(0.016, 0.016, 0.01), Vector3(-0.012, 0.05 + i * 0.055, 0.086 - i * 0.0125), "#14213d r0.3", Vector3.ZERO, 10)
	AtticKit.lathe(self, [Vector2(0.05, 0), Vector2(0.074, -0.014), Vector2(0.066, 0.012), Vector2(0.045, 0.024)], Vector3(0, 0.205, 0), "#c79222 r0.35", Vector3.ZERO, 20, Vector2(1.0, 0.85))
	# Wings folded behind, too long for the coat.
	for side: float in [-1.0, 1.0]:
		var wing: Array[Vector2] = [Vector2(0, 0.06), Vector2(side * 0.07, 0.1), Vector2(side * 0.14, 0.09), Vector2(side * 0.165, 0.02), Vector2(side * 0.13, -0.07), Vector2(side * 0.07, -0.12), Vector2(side * 0.02, -0.08)]
		AtticKit.cut(self, wing, 0.006, Vector3(side * 0.01, 0.13, -0.075), "#a8957a r1", Vector3(0, side * 0.3, 0))
		for spot: Array in [[0.045, 0.028, "#6a4a3c r1"], [0.03, 0.03, "#d9a05a r1"], [0.014, 0.032, "#2a1c20 r1"]]:
			for face: float in [-1.0, 1.0]:
				AtticKit.cut(self, AtticKit.disc(spot[0]), 0.002, Vector3(side * 0.095, 0.145, -0.075 - side * 0.0) + Vector3(0, 0, -0.022 + face * (float(spot[1]) - 0.022)), spot[2], Vector3(0, side * 0.3, 0))
		var arm := _arm(Vector3(side * 0.066, 0.17, 0.01))
		AtticKit.lathe(arm, [Vector2(0.03, -0.1), Vector2(0.024, -0.04), Vector2(0.02, 0.01), Vector2(0, 0.02)], Vector3.ZERO, COAT, Vector3.ZERO, 14)
		AtticKit.ball(arm, Vector3(0.036, 0.04, 0.036), Vector3(0, -0.108, 0), FUR, Vector3.ZERO, 12)
	# A lantern for a moth who would rather not go near lamps.
	AtticKit.tube(arms[1], [Vector3(0, -0.12, 0.01), Vector3(0, -0.14, 0.02)], 0.002, "#b08a45 r0.3 m1", 5)
	AtticKit.lathe(arms[1], [Vector2(0.012, 0), Vector2(0.014, 0.004), Vector2(0.014, 0.03), Vector2(0.004, 0.04)], Vector3(0, -0.18, 0.02), "#ffcf7a g2.2", Vector3.ZERO, 10)
	_half(head, Vector3(0.17, 0.17, 0.15), true, FUR, Vector3(0, 0.05, 0))
	AtticKit.ball(head, Vector3(0.15, 0.12, 0.11), Vector3(0, 0.055, -0.022), FUR)
	for side: float in [-1.0, 1.0]:
		_eye(Vector3(side * 0.043, 0.082, 0.05), 0.056, "#281a1c r0.08", 0.4)
		AtticKit.ball(head, Vector3(0.03, 0.02, 0.012), Vector3(side * 0.058, 0.056, 0.06), "#d89a80 r1", Vector3.ZERO, 10)
		# Feathery antennae, poked through the hat.
		var stem: Array[Vector3] = []
		for i: int in 7:
			var part := i / 6.0
			stem.append(Vector3(side * (0.035 + part * 0.075), 0.14 + sin(part * 1.9) * 0.085, 0.03 + part * 0.03))
		AtticKit.tube(head, stem, 0.0035, "#8a6a4c r1", 6)
		for i: int in range(1, 7):
			for way: float in [-1.0, 1.0]:
				AtticKit.tube(head, [stem[i], stem[i] + Vector3(side * 0.012 + way * 0.006, way * 0.02, 0.0)], 0.0018, "#8a6a4c r1", 4)
	AtticKit.lathe(head, [Vector2(0, 0.0), Vector2(0.07, -0.002), Vector2(0.128, -0.018), Vector2(0.125, -0.012), Vector2(0.076, 0.012), Vector2(0.07, 0.04), Vector2(0.04, 0.07), Vector2(0.0, 0.075)], Vector3(0, 0.112, -0.01), COAT, Vector3(-0.14, 0, 0))
	AtticKit.lathe(head, [Vector2(0.074, 0), Vector2(0.079, 0.005), Vector2(0.074, 0.018)], Vector3(0, 0.122, -0.012), "#14213d r0.6", Vector3(-0.14, 0, 0))
	jaw.position = Vector3(0, 0.05, -0.03)
	_half(jaw, Vector3(0.16, 0.1, 0.14), false, "#c0b098 r1", Vector3(0, 0, 0.03))


func _build_pigeon() -> void:
	const GREY := "#8a93a4 r0.9"
	const COAT := "#1c2c52 r0.8"
	_sleeve(COAT, 0.095)
	AtticKit.ball(self, Vector3(0.16, 0.15, 0.14), Vector3(0, 0.105, 0.022), COAT)
	AtticKit.box(self, Vector3(0.006, 0.12, 0.004), Vector3(0, 0.1, 0.092), "#101a34 r0.8", Vector3(-0.1, 0, 0))
	for side: float in [-1.0, 1.0]:
		for i: int in 3:
			AtticKit.ball(self, Vector3.ONE * 0.015, Vector3(side * 0.028, 0.065 + i * 0.036, 0.088 - absf(i - 1.0) * 0.007), "#d0a850 r0.25 m1", Vector3.ZERO, 10)
		AtticKit.ball(self, Vector3(0.062, 0.022, 0.062), Vector3(side * 0.078, 0.18, 0), "#c9652a r0.7")
		for i: int in 5:
			AtticKit.tube(self, [Vector3(side * 0.106, 0.178, (i - 2) * 0.011), Vector3(side * 0.112, 0.158, (i - 2) * 0.012)], 0.0025, "#d0a850 r0.4 m1", 5)
		var wing := _arm(Vector3(side * 0.09, 0.165, 0))
		AtticKit.ball(wing, Vector3(0.042, 0.14, 0.085), Vector3(side * 0.01, -0.06, 0), COAT)
		AtticKit.lathe(wing, [Vector2(0.026, 0), Vector2(0.027, 0.012)], Vector3(side * 0.01, -0.115, 0), "#c9652a r0.7", Vector3.ZERO, 14, Vector2(0.9, 1.4))
		AtticKit.ball(wing, Vector3(0.036, 0.055, 0.05), Vector3(side * 0.01, -0.138, 0), "#f0ece0 r0.8")
	# A neck with the shine pigeons have.
	AtticKit.lathe(self, [Vector2(0.062, 0.0), Vector2(0.054, 0.03)], Vector3(0, 0.195, 0.004), "#3c7a70 r0.25 m0.6", Vector3.ZERO, 20)
	AtticKit.lathe(self, [Vector2(0.054, 0.0), Vector2(0.047, 0.032)], Vector3(0, 0.222, 0.004), "#6a4a82 r0.25 m0.6", Vector3.ZERO, 20)
	AtticKit.ball(head, Vector3(0.145, 0.14, 0.15), Vector3(0, 0.07, 0.006), GREY)
	for side: float in [-1.0, 1.0]:
		_eye(Vector3(side * 0.05, 0.084, 0.05), 0.04, "#f08a2c r0.15", 0.5)
		AtticKit.ball(head, Vector3(0.022, 0.014, 0.026), Vector3(side * 0.009, 0.066, 0.086), "#ece6dc r0.9", Vector3.ZERO, 10)
	AtticKit.lathe(head, [Vector2(0.0, 0.0), Vector2(0.008, 0.012), Vector2(0.015, 0.045), Vector2(0, 0.05)], Vector3(0, 0.044, 0.13), "#3a3634 r0.4", Vector3(-1.35, 0, 0), 12)
	jaw.position = Vector3(0, 0.044, 0.05)
	AtticKit.lathe(jaw, [Vector2(0.0, 0.0), Vector2(0.007, 0.01), Vector2(0.012, 0.04), Vector2(0, 0.044)], Vector3(0, -0.008, 0.068), "#4c4644 r0.4", Vector3(-1.62, 0, 0), 12)
	AtticKit.ball(jaw, Vector3(0.08, 0.05, 0.07), Vector3(0, -0.006, 0.0), GREY)
	# The cap.
	AtticKit.lathe(head, [Vector2(0.066, 0), Vector2(0.067, 0.028), Vector2(0.088, 0.05), Vector2(0.084, 0.06), Vector2(0, 0.066)], Vector3(0, 0.112, -0.004), COAT, Vector3(0.1, 0, 0.04))
	AtticKit.lathe(head, [Vector2(0.067, 0), Vector2(0.069, 0.003), Vector2(0.069, 0.017), Vector2(0.067, 0.02)], Vector3(0, 0.114, -0.004), "#c9652a r0.6", Vector3(0.1, 0, 0.04))
	AtticKit.ball(head, Vector3(0.12, 0.012, 0.075), Vector3(0, 0.108, 0.062), "#0c0e16 r0.12", Vector3(0.28, 0, 0.04))
	AtticKit.cut(head, AtticKit.star(0.017), 0.006, Vector3(0, 0.147, 0.08), "#e0b85a r0.25 m1", Vector3(-0.25, 0, 0))


func _build_moon() -> void:
	const FACE := "#f0dfae r0.85"
	_sleeve("#1f3064 r0.9", 0.075)
	for i: int in 9:
		var angle := i * 2.4
		var high := 0.03 + i * 0.016
		AtticKit.cut(self, AtticKit.star(0.0095), 0.003, Vector3(sin(angle) * (0.079 - i * 0.0024), high, cos(angle) * (0.066 - i * 0.002)), "#f0cf7a r0.5", Vector3(0, angle, 0))
	AtticKit.lathe(self, [Vector2(0.05, 0), Vector2(0.066, -0.006), Vector2(0.068, 0.004), Vector2(0.044, 0.016)], Vector3(0, 0.208, 0), "#e8e0cc r0.9")
	for side: float in [-1.0, 1.0]:
		var arm := _arm(Vector3(side * 0.06, 0.165, 0.01))
		AtticKit.lathe(arm, [Vector2(0.024, -0.075), Vector2(0.017, 0.0), Vector2(0, 0.012)], Vector3.ZERO, "#1f3064 r0.9", Vector3.ZERO, 14)
		AtticKit.ball(arm, Vector3(0.038, 0.04, 0.03), Vector3(0, -0.09, 0), FACE, Vector3.ZERO, 12)
		AtticKit.ball(arm, Vector3(0.014, 0.024, 0.014), Vector3(-side * 0.018, -0.08, 0.006), FACE, Vector3(0, 0, side * 0.6), 8)
	const SIZE := Vector3(0.25, 0.25, 0.19)
	_half(head, SIZE, true, FACE, Vector3(0, 0.082, 0))
	AtticKit.ball(head, Vector3(0.21, 0.2, 0.09), Vector3(0, 0.082, -0.04), FACE)
	jaw.position = Vector3(0, 0.082, -0.07)
	_half(jaw, SIZE, false, FACE, Vector3(0, 0, 0.07))
	# The mouth is only a seam when shut, so a painted smile sits below it.
	var smile: Array[Vector3] = []
	for i: int in 9:
		var part := i / 4.0 - 1.0
		smile.append(Vector3(part * 0.05, -0.03 + part * part * 0.022, 0.07 + sqrt(maxf(0.0, 1.0 - pow(part * 0.4, 2) - pow((-0.03 + part * part * 0.022) / 0.125, 2))) * 0.0955))
	AtticKit.tube(jaw, smile, 0.0035, "#9a4a3a r0.8", 5)
	AtticKit.ball(jaw, Vector3(0.1, 0.02, 0.08), Vector3(0, -0.002, 0.1), "#c86a60 r0.7", Vector3.ZERO, 12)
	for side: float in [-1.0, 1.0]:
		_eye(Vector3(side * 0.045, 0.116, 0.073), 0.042, "#f8f2e2 r0.2", 0.6)
		# Lids at half mast: it is always nearly asleep.
		AtticKit.ball(head, Vector3(0.05, 0.03, 0.036), Vector3(side * 0.045, 0.131, 0.074), "#d8c48c r0.85", Vector3(0, 0, side * -0.05), 12)
		AtticKit.ball(head, Vector3(0.042, 0.024, 0.012), Vector3(side * 0.078, 0.094, 0.066), "#e0986a r0.9", Vector3(0, side * 0.7, 0), 12)
	AtticKit.ball(head, Vector3(0.026, 0.024, 0.026), Vector3(0, 0.098, 0.096), "#e4cc90 r0.85", Vector3.ZERO, 12)
	for spot: Vector3 in [Vector3(-0.06, 0.16, 0.055), Vector3(0.085, 0.14, 0.04), Vector3(0.1, 0.108, 0.02)]:
		AtticKit.ball(head, Vector3(0.026, 0.024, 0.01), spot, "#d8c48c r0.9", Vector3(-0.4, spot.x * 6.0, 0), 10)
	# A striped nightcap that falls to one side.
	var at := Vector3(0, 0.168, -0.012)
	for i: int in 7:
		var part := i / 7.0
		var turn := part * part * 1.9
		AtticKit.lathe(head, [Vector2(0.088 * (1.0 - part) + 0.012, 0), Vector2(0.088 * (1.0 - part - 0.143) + 0.012, 0.034), Vector2(0, 0.036)], at, ["#c9652a r0.95", "#e8e0cc r0.95"][i % 2], Vector3(-0.2, 0, -turn))
		at += Vector3(sin(turn), cos(turn), -0.06) * 0.03
	AtticKit.ball(head, Vector3.ONE * 0.04, at + Vector3(0.008, -0.01, 0), "#2f6f73 r1", Vector3.ZERO, 12)
	AtticKit.lathe(head, [Vector2(0.092, 0), Vector2(0.104, 0.008), Vector2(0.102, 0.02), Vector2(0.09, 0.026)], Vector3(0, 0.158, -0.012), "#e8e0cc r1", Vector3(-0.2, 0, 0))
