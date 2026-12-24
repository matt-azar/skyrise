class_name MobyLibraryWhite
extends Prop
## A book with nothing on its back, in one of the spaces on the shelves. It is in
## another space when nobody has been looking. It is never announced.

const SHELVES := preload("res://game/props/penthouse/library_shelves.gd")
const SIZE := Vector3(0.05, 0.29, 0.2)
const KEPT := "library_white"
## Rows of the stacks by their middles, from this prop's origin at x -15, z -9.
const ROWS: Array[float] = [-3.9, -1.5, 1.5, 3.9, 6.3]
const RARE := 5

var space := 1

var _book: Node3D
var _opened: Node3D
var _handle: Interactable
var _timer: Timer
var _times := 0


func _ready() -> void:
	remember()
	_book = pivot(Vector3.ZERO)
	var node := MeshInstance3D.new()
	node.mesh = SHELVES.mesh()
	node.scale = SIZE
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	for i: int in 3:
		node.set_surface_override_material(i, Blocks.material("#eeeae0 r0.6"))
	_book.add_child(node)
	_handle = handle("Take it down", Vector3(0.12, 0.3, 0.08), Vector3(0, 0.15, 0.02), _open, _book)
	_opened = pivot(Vector3.ZERO)
	part(Ironwork.join([
		[Ironwork.box(Vector3(0.21, 0.02, 0.28), 0.006, "#eeeae0 r0.8"), Transform3D(Basis(Vector3.BACK, 0.12), Vector3(-0.106, 0.012, 0))],
		[Ironwork.box(Vector3(0.21, 0.02, 0.28), 0.006, "#eeeae0 r0.8"), Transform3D(Basis(Vector3.BACK, -0.12), Vector3(0.106, 0.012, 0))],
	]), Vector3.ZERO, _opened)
	_opened.hide()
	_place()
	_timer = Timer.new()
	_timer.wait_time = 20.0
	_timer.autostart = true
	_timer.timeout.connect(wander)
	add_child(_timer)


func capture() -> Variant:
	return space


func restore(state: Variant) -> void:
	space = clampi(int(state), 0, ROWS.size() * 2 - 1)
	_place()


## Where a space is, and the way it faces.
static func place_of(i: int) -> Transform3D:
	var at := MobyLibraryShelf.space(i % 2) + Vector3(0, 0, ROWS[i / 2])
	return Transform3D(Basis(Vector3.UP, PI * (i % 2)), at)


func _place() -> void:
	_book.transform = place_of(space)


## Goes somewhere else, if neither place can be seen.
func wander() -> bool:
	var ship := Pequod.of(self)
	if ship == null or _opened.visible:
		return false
	var to := (space + 1 + randi() % (ROWS.size() * 2 - 1)) % (ROWS.size() * 2)
	var up := Vector3(0, 0.15, 0)
	if ship.is_any_watched([to_global(place_of(space).origin + up), to_global(place_of(to).origin + up)] as Array[Vector3]):
		return false
	space = to
	_place()
	return true


## It opens in the hands. The pages are blank. Now and then they are not quite.
func _open(player: Player) -> void:
	if _opened.visible:
		return
	_times += 1
	_book.hide()
	_handle.enabled = false
	_opened.show()
	_opened.global_transform = player.camera.global_transform * Transform3D(Basis(Vector3.RIGHT, 1.05), Vector3(0, -0.13, -0.42))
	sound("page", _opened.position, -10.0, 0.9)
	if _times % RARE == 3:
		Captions.say(self, "“%s”" % MobyLibraryShapes.words().unpainted, 4.5)
	await get_tree().create_timer(3.4).timeout
	if not is_inside_tree():
		return
	sound("moby_library_shelve", _book.position, -10.0)
	_opened.hide()
	_book.show()
	_handle.enabled = true
	_timer.start(6.0) # Soon after, once nobody looks.
