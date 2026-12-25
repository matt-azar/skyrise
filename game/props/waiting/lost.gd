extends Prop
## One thing that somebody left. It can be picked up and looked at.

@export var thing := "umbrella"

const SHELL := "res://art/models/lambis_shell/lambis_shell.gltf"

const THINGS: Dictionary[String, Array] = {
	"umbrella": ["Umbrella", ["(A green umbrella. The tag says: Elevator, March 3.)", "(It is dry.)"]],
	"glove_left": ["Glove", ["(A red wool glove, for the left hand.)", "(There is a ticket inside, number 12.)"]],
	"glove_other": ["Other glove", ["(A blue wool glove, also for the left hand.)", "(The tag says: Room A.)"]],
	"key": ["Key", ["(A brass door key. The tag says HOME.)", "(There is no address on the tag.)"]],
	"violin": ["Violin case", ["(A violin case. It is empty.)", "(The tag says: Owner has been written to twice.)"]],
	"hat": ["Hat", ["(A brown felt hat, size 7 1/4.)", "(The tag says: Coat stand.)"]],
	"shell": ["Shell", ["(A seashell.)", "(The tag says: Found with a child's sandal. Sandal collected.)"]],
	"page": ["Page", ["(One typed page, numbered 2.)", "(It is part of a letter about a lease. The name is on another page.)"]],
	"lunchbox": ["Lunchbox", ["(An apple, a sandwich and a note: \"Back by six.\")", "(The tag has today's date.)"]],
	"shoe": ["Shoe", ["(A brown leather shoe, size 9.)", "(The tag says: Corridor.)"]],
	"clock": ["Alarm clock", ["(An alarm clock, set for a quarter to seven.)", "(It ticks when you shake it, then stops.)"]],
	"envelope": ["Envelope", ["(A sealed envelope, with a stamp and no address.)", "(The tag says: Window 6, on the counter.)"]],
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


func _mesh() -> Mesh:
	if thing != "shell":
		return WaitingKit.model("lost/" + thing, thing)
	var scan := (load(SHELL) as PackedScene).instantiate()
	var found := scan.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var mesh := found.mesh
	scan.free()
	return mesh
