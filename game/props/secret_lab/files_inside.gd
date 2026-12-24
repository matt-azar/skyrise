class_name LabFilesInside
extends Node3D
## What a crate holds. The origin is the middle of the crate's floor, and `space` is the
## room above it. Each files_in_<name>.gd fills its own.

const STRAW: Array[String] = ["#c9b06e r0.95", "#b89c58 r0.95", "#d8c489 r0.95"]

var crate: LabFilesCrate
var space := Vector3.ONE

var _uses: Array[Interactable] = []


## Makes the things. Called once, while it is still shut.
func fill() -> void:
	pass


func opened() -> void:
	pass


func shut() -> void:
	pass


func capture() -> Variant:
	return null


func restore(_state: Variant) -> void:
	pass


## Something to use, which only counts while the crate is open.
func use(prompt: String, size: Vector3, at: Vector3, action: Callable, parent: Node3D = self) -> Interactable:
	var made := crate.handle(prompt, size, at, action, parent)
	_uses.append(made)
	return made


func paper(text: String, at: Vector3, turn := 0.0, parent: Node3D = self) -> Document:
	var made := LabFilesKit.document(text, at, parent, turn)
	_uses.append(made)
	return made


func reach(on: bool) -> void:
	set_process(on)
	for thing: Interactable in _uses:
		LabFilesKit.allow(thing, on)


func hear(id: String, volume_db := 0.0, pitch := 1.0) -> void:
	crate.sound(id, position + Vector3(0, space.y / 2, space.z / 2), volume_db, pitch)


func tell(words: String) -> void:
	Captions.say(crate, words)


## True while somebody stands near enough to see in.
func is_seen(far := 5.0) -> bool:
	return crate.is_open and LabFilesKit.is_near(crate, far)


## Wood shavings along the floor.
func straw(count := 46, high := 0.05) -> void:
	var art := BowlingAssembly.new()
	art.box(Vector3(space.x - 0.02, high * 0.5, space.z - 0.03), Vector3(0, high * 0.25, 0), "#a88d50 r0.95")
	for i: int in count:
		var at := Vector3((fmod(i * 0.618, 1.0) - 0.5) * (space.x - 0.14), high * (0.45 + 0.4 * fmod(i * 0.37, 1.0)), (fmod(i * 0.414, 1.0) - 0.5) * (space.z - 0.14))
		art.box(Vector3(0.13, 0.007, 0.016), at, STRAW[i % 3], Vector3((i * 37) % 36 - 18, i * 53, (i * 71) % 30 - 15))
	crate.part(art.build(), Vector3.ZERO, self)
