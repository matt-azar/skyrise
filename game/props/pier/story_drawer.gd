class_name PierStoryDrawer
extends Node3D
## A drawer that slides toward its own +Z. The origin is the middle of its front, at the foot.

signal moved(is_open: bool)

const TRAVEL := 0.3

var is_open := false
var handle: Interactable

var _home: Vector3
var _prop: Prop


## Puts a drawer in a prop. What lies in it goes in the drawer as a child.
static func add(to: Prop, at: Vector3, size: Vector3, turn := 0.0) -> PierStoryDrawer:
	var made := new()
	made._prop = to
	made._home = at
	made.position = at
	made.rotation.y = turn
	to.add_child(made)
	var art := BowlingAssembly.new()
	art.rounded(Vector3(size.x, size.y, 0.018), 0.006, Vector3(0, size.y / 2.0, 0), "#6d5031 r0.7")
	art.box(Vector3(size.x - 0.03, 0.008, size.z), Vector3(0, 0.012, -size.z / 2.0), "#8a6a42 r0.9")
	art.box(Vector3(size.x - 0.03, size.y * 0.7, 0.008), Vector3(0, size.y * 0.35 + 0.01, -size.z), "#8a6a42 r0.9")
	for side: float in [-1.0, 1.0]:
		art.box(Vector3(0.008, size.y * 0.7, size.z), Vector3(side * (size.x / 2.0 - 0.015), size.y * 0.35 + 0.01, -size.z / 2.0), "#8a6a42 r0.9")
	art.ball(Vector3(0.09, 0.022, 0.024), Vector3(0, size.y / 2.0, 0.014), "#a8874a r0.35 m0.85")
	to.part(art.build(), Vector3.ZERO, made)
	made.handle = to.handle("Open the drawer", Vector3(size.x, size.y, 0.05), Vector3(0, size.y / 2.0, 0.015), func(_player: Player) -> void: made.slide(), made)
	return made


func slide() -> void:
	set_open(not is_open)
	_prop.sound("pier_story_drawer", _home, -8.0, 1.0 if is_open else 1.1)


func set_open(on: bool, quickly := false) -> void:
	is_open = on
	handle.prompt = "Close the drawer" if on else "Open the drawer"
	var to := _home + basis.z * TRAVEL if on else _home
	if quickly:
		position = to
	else:
		create_tween().tween_property(self, "position", to, 0.4).set_trans(Tween.TRANS_SINE)
	moved.emit(on)
