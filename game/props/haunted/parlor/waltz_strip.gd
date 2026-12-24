class_name HauntedWaltzStrip
extends Node3D
## One of the six strips of Mademoiselle Odile's last page. Taking it gives it
## to her piano. The origin is its middle and it faces +Z.

const SIZE := Vector2(0.24, 0.048)

var index := 0
var open := true ## False while something shuts it in.

var _handle: Interactable
var _veil: HauntedVeil


static func add_to(parent: Node3D, which: int, at: Vector3, turned := Vector3.ZERO, veiled := false) -> HauntedWaltzStrip:
	var strip := HauntedWaltzStrip.new()
	strip.name = "Strip%d" % which
	strip.index = which
	strip.position = at
	strip.rotation = turned
	parent.add_child(strip)
	if veiled:
		strip._veil = HauntedVeil.over(strip)
	return strip


func _ready() -> void:
	Blocks.add_mesh(self, "Paper", HauntedParlorArt.picture(SIZE, "strips.webp", Rect2(0, index / 6.0, 1, 1 / 6.0), true), Vector3.ZERO)
	_handle = Interactable.new()
	_handle.prompt = "Take the torn strip of music"
	add_child(_handle)
	Blocks.add_shape(_handle, "Shape", Vector3(SIZE.x + 0.02, SIZE.y + 0.05, 0.07), Vector3(0, 0, 0.02))
	_handle.used.connect(func(_by: Player) -> void: take())
	Blocks.light_from_probes(self)
	FloorManager.when_complete(_look)


func take() -> void:
	var piano := HauntedWaltzPiano.nearest(self)
	if piano != null:
		piano.find(index)


## Lets it be taken, once whatever held it is open.
func set_open(now: bool) -> void:
	open = now
	_look()


func _look() -> void:
	var piano := HauntedWaltzPiano.nearest(self)
	if piano != null and not piano.changed.is_connected(_look):
		piano.changed.connect(_look)
	visible = piano == null or not piano.found.has(index)
	var usable := visible and open and (_veil == null or _veil.amount > 0.5)
	_handle.enabled = usable
	_handle.collision_layer = Interactable.LAYER if usable else 0
	if _veil != null: # The veil turns the handle on when it lifts.
		_veil.process_mode = Node.PROCESS_MODE_INHERIT if visible else Node.PROCESS_MODE_DISABLED
