extends Prop
## One thing that somebody left. It can be picked up and thought about.

@export var thing := "umbrella"

const THINGS: Dictionary[String, Array] = {
	"umbrella": ["Umbrella", ["(Dry. It hasn't been rained on in years.)", "(The tag says: ELEVATOR. That isn't a name.)"]],
	"glove_left": ["Glove", ["(A left glove.)", "(There's a ticket inside. Number 12.)"]],
	"glove_other": ["Other glove", ["(Also a left one. A different person.)", "(They might have gotten along.)"]],
	"key": ["Key", ["(The tag says HOME. No address.)", "(It's warm from your hand now.)"]],
	"violin": ["Violin case", ["(Light. There's nothing in it but the shape of one.)", "(Somebody comes to visit it. The dust says so.)"]],
	"hat": ["Hat", ["(It was found on another hat.)", "(It almost fits. Everyone says that.)"]],
	"shell": ["Shell", ["(You hold it to your ear. It's a waiting room.)", "(A number is called, very far out.)"]],
	"page": ["Page", ["(It starts in the middle: \"...and that was when I knew.\")", "(Page one of two.)"]],
	"lunchbox": ["Lunchbox", ["(An apple, a sandwich, and a note: \"Back by six.\")", "(The apple is still good.)"]],
	"shoe": ["Shoe", ["(One. Found in the corridor, pointing out.)", "(Size nine. It wasn't in a hurry.)"]],
	"clock": ["Alarm clock", ["(It's set for a quarter to seven. It hasn't gone off. It's being tactful.)", "(It ticks twice when you shake it.)"]],
	"envelope": ["Envelope", ["(It says: OPEN LATER.)", "(It's later than it was. Not by enough.)"]],
}

var _here: Node3D
var _tries := 0


func _ready() -> void:
	_here = pivot(Vector3.ZERO)
	part(_mesh(), Vector3.ZERO, _here)
	var size := _size()
	var tag := box(Vector3(0.05, 0.03, 0.001), Vector3(size.x * 0.3, 0.018, size.z / 2.0 + 0.03), "#e9cf9c r0.9", _here)
	tag.rotation.x = -0.9
	handle("Pick up the " + String(THINGS[thing][0]).to_lower(), size.max(Vector3(0.16, 0.12, 0.16)), Vector3(0, size.y / 2.0, 0), _take, _here)


func _size() -> Vector3:
	return _mesh().get_aabb().size


func _take(player: Player) -> void:
	var held := Held.new(StringName("waiting_lost:" + thing), THINGS[thing][0], _size())
	Blocks.add_mesh(held, "Thing", _mesh(), Vector3.ZERO)
	held.verb = "Look at it"
	held.on_use = func(_player: Player) -> void:
		var lines: Array = THINGS[thing][1]
		Captions.say(player, lines[_tries % lines.size()])
		if thing == "clock" and _tries % 2 == 1:
			Sounds.play(player.camera, "clock_tick", Vector3(0, -0.2, -0.3), -8.0)
		_tries += 1
	held.pose = Transform3D(Basis.from_euler(Vector3(0.35, 0.5, 0)), Vector3(0.2, -0.3, -0.62 if held.size.length() > 0.5 else -0.48))
	sound("rustle", Vector3.ZERO, -12.0)
	Hands.of(player).take(held)
	_here.hide()
	for node: Node in _here.find_children("*", "Interactable", true, false):
		(node as Interactable).enabled = false
		(node as Interactable).collision_layer = 0
	Captions.say(self, THINGS[thing][1][0])
	_tries = 1


func _mesh() -> ArrayMesh:
	var parts: Array = []
	var at := WaitingKit.at
	match thing:
		"umbrella":
			parts = [[Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.006, 0.03), Vector2(0.032, 0.5), Vector2(0.012, 0.56), Vector2(0.007, 0.6), Vector2(0.007, 0.68), Vector2(0, 0.68)]), Blocks.material("#2c4a48 r0.8"), 10), at.call(0, 0.034, 0.34, Vector3(-PI / 2, 0, 0))],
				[Shapes.tube(PackedVector3Array([Vector3(0, 0.034, -0.34), Vector3(0, 0.034, -0.4), Vector3(0.03, 0.034, -0.43), Vector3(0.06, 0.034, -0.41)]), 0.009, Blocks.material("#6a4326 r0.4"), 8), Transform3D.IDENTITY]]
		"glove_left", "glove_other":
			var wool := "#7a3a2c r0.95" if thing == "glove_left" else "#33517a r0.95"
			parts = [[Blocks.rounded_mesh(Vector3(0.085, 0.022, 0.11), 0.01, wool), at.call(0, 0.011, 0.02)]]
			for i: int in 4:
				parts.append([Blocks.rounded_mesh(Vector3(0.019, 0.019, 0.075), 0.008, wool), at.call(-0.031 + i * 0.021, 0.0105, -0.06, Vector3(0, (1.5 - i) * 0.07, 0))])
			parts.append([Blocks.rounded_mesh(Vector3(0.021, 0.02, 0.065), 0.008, wool), at.call(0.054, 0.01, 0.0, Vector3(0, -0.7, 0))])
		"key":
			var brass := "#b08a3c r0.3 m0.9"
			parts = [[Blocks.cylinder_mesh(Vector3(0.028, 0.004, 0.028), brass), at.call(0, 0.003, 0.025)], [Blocks.box_mesh(Vector3(0.007, 0.004, 0.05), brass), at.call(0, 0.003, -0.01)],
				[Blocks.box_mesh(Vector3(0.012, 0.004, 0.006), brass), at.call(0.007, 0.003, -0.03)], [Blocks.box_mesh(Vector3(0.05, 0.002, 0.03), "#efe7d0 r0.8"), at.call(0.045, 0.002, 0.045, Vector3(0, 0.5, 0))]]
		"violin":
			var case_paint := "#1f1b18 r0.55"
			parts = [[Blocks.rounded_mesh(Vector3(0.23, 0.11, 0.42), 0.045, case_paint), at.call(0, 0.056, 0.17)], [Blocks.rounded_mesh(Vector3(0.12, 0.1, 0.42), 0.04, case_paint), at.call(0, 0.056, -0.17)],
				[Blocks.box_mesh(Vector3(0.02, 0.022, 0.12), "#6a4326 r0.5"), at.call(0.12, 0.06, 0.1)], [Blocks.box_mesh(Vector3(0.012, 0.03, 0.03), "#b08a3c r0.3 m0.9"), at.call(0.115, 0.06, 0.26)]]
		"hat":
			parts = [[Shapes.lathe(PackedVector2Array([Vector2(0, 0.0), Vector2(0.15, 0.004), Vector2(0.152, 0.01), Vector2(0.095, 0.014), Vector2(0.088, 0.1), Vector2(0.07, 0.115), Vector2(0, 0.105)]), Blocks.material("#6b5a48 r0.95"), 24), Transform3D.IDENTITY],
				[Shapes.lathe(PackedVector2Array([Vector2(0.097, 0.015), Vector2(0.096, 0.04)]), Blocks.material("#2a2520 r0.7"), 24), Transform3D.IDENTITY]]
		"shell":
			for i: int in 9:
				var size := 0.085 * pow(0.78, i)
				parts.append([Shapes.sphere(Vector3(size, size * 0.85, size * 0.9), Blocks.material("#e3c9ae r0.35" if i % 2 == 0 else "#cfa98c r0.35"), 12), at.call(cos(i * 1.1) * size * 0.25, 0.036, -0.05 + i * 0.017)])
		"page":
			parts = [[Blocks.box_mesh(Vector3(0.2, 0.0015, 0.28), WaitingKit.PAPER), at.call(0, 0.001, 0)]]
			for i: int in 13:
				parts.append([Blocks.box_mesh(Vector3(0.15 - 0.03 * float(i % 4 == 3), 0.0006, 0.003), "#4a443c r0.9"), at.call(-0.015 * float(i % 4 == 3), 0.002, -0.105 + i * 0.016)])
		"lunchbox":
			parts = [[Blocks.rounded_mesh(Vector3(0.24, 0.16, 0.1), 0.012, "#a8362b r0.4 m0.2"), at.call(0, 0.08, 0)], [Blocks.box_mesh(Vector3(0.242, 0.012, 0.102), "#d9a441 r0.4"), at.call(0, 0.1, 0)],
				[Shapes.tube(PackedVector3Array([Vector3(-0.05, 0.158, 0), Vector3(-0.045, 0.19, 0), Vector3(0.045, 0.19, 0), Vector3(0.05, 0.158, 0)]), 0.006, Blocks.material("#2a2520 r0.4"), 7), Transform3D.IDENTITY]]
		"shoe":
			parts = [[Blocks.rounded_mesh(Vector3(0.095, 0.022, 0.29), 0.01, "#1f1b18 r0.5"), at.call(0, 0.011, 0)], [Blocks.rounded_mesh(Vector3(0.088, 0.055, 0.14), 0.026, "#5a3420 r0.35"), at.call(0, 0.046, 0.065)],
				[Blocks.rounded_mesh(Vector3(0.082, 0.085, 0.15), 0.03, "#5a3420 r0.35"), at.call(0, 0.06, -0.06)], [Blocks.box_mesh(Vector3(0.045, 0.004, 0.05), "#2a2520 r0.8"), at.call(0, 0.1, -0.005, Vector3(0.5, 0, 0))]]
		"clock":
			parts = [[Blocks.cylinder_mesh(Vector3(0.11, 0.05, 0.11), "#3c8482 r0.35"), at.call(0, 0.068, 0, Vector3(PI / 2, 0, 0))], [Blocks.cylinder_mesh(Vector3(0.095, 0.004, 0.095), "#efe7d0 r0.5"), at.call(0, 0.068, 0.026, Vector3(PI / 2, 0, 0))],
				[Blocks.box_mesh(Vector3(0.004, 0.034, 0.002), "#2a2520 r0.5"), at.call(-0.011, 0.058, 0.029, Vector3(0, 0, 2.3))], [Blocks.box_mesh(Vector3(0.004, 0.026, 0.002), "#2a2520 r0.5"), at.call(0.008, 0.061, 0.029, Vector3(0, 0, -2.4))],
				[Shapes.sphere(Vector3(0.04, 0.03, 0.04), Blocks.material("#b08a3c r0.3 m0.9"), 12), at.call(-0.03, 0.128, 0)], [Shapes.sphere(Vector3(0.04, 0.03, 0.04), Blocks.material("#b08a3c r0.3 m0.9"), 12), at.call(0.03, 0.128, 0)],
				[Blocks.box_mesh(Vector3(0.012, 0.03, 0.012), "#2a2520 r0.5"), at.call(-0.035, 0.012, 0, Vector3(0, 0, -0.3))], [Blocks.box_mesh(Vector3(0.012, 0.03, 0.012), "#2a2520 r0.5"), at.call(0.035, 0.012, 0, Vector3(0, 0, 0.3))]]
		_:
			parts = [[Blocks.box_mesh(Vector3(0.22, 0.004, 0.11), "#e6dcc0 r0.85"), at.call(0, 0.002, 0)], [Blocks.box_mesh(Vector3(0.06, 0.001, 0.008), "#2a2622 r0.9"), at.call(0, 0.0045, 0)], [Blocks.box_mesh(Vector3(0.09, 0.001, 0.006), "#2a2622 r0.9"), at.call(0, 0.0045, 0.02)]]
	return WaitingKit.join(parts)
