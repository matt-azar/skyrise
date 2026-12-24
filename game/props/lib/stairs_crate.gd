class_name LibStairsCrate
extends Prop
## The crate beside the posters of 1917 to 1919. A book from the library put in it
## goes to the camps, and some time after nobody is looking it is back on its shelf
## with a stamp in it. Giving a book is what earns the ticket's stamp `posters`:
## looking at the posters is only looking.

const AWAY := 45.0 ## Seconds before a book has been and come back.
const CAMPS: Array[String] = ["Camp Devens", "Camp Dix", "Camp Upton", "Camp Funston", "Camp Lewis", "Camp Sherman"]

var _handle: Interactable
var _volume: LibVolume
var _left := 0.0
var _slow := 0.0


func _ready() -> void:
	var front := words("BOOKS\nFOR SOLDIERS", 0.07, Vector3(0, 0.25, 0.2515), Color("2a2018"), "typed")
	front.line_spacing = -8.0
	words("DROP IN ANY TIME", 0.024, Vector3(0, 0.085, 0.2515), Color("2a2018"), "typed").visibility_range_end = 6.0
	_handle = handle("Look in the crate", Vector3(0.7, 0.4, 0.5), Vector3(0, 0.36, 0), _use)
	get_tree().node_added.connect(_noticed)


func _process(delta: float) -> void:
	_slow -= delta
	if _slow > 0.0:
		return
	_slow = 0.4
	_handle.prompt = "Give this book" if Hands.carried(self) is LibVolume and _volume == null else "Look in the crate"
	if _volume == null:
		return
	_left -= 0.4
	var library := Lanthorn.of(self)
	if _left <= 0.0 and (library == null or not library.is_watched(to_global(Vector3(0, 0.4, 0)))):
		_volume.queue_free() # Which puts it back on its shelf.
		_volume = null


func _use(player: Player) -> void:
	var held := Hands.carried(self) as LibVolume
	if held == null:
		Captions.say(self, "One book, addressed to nobody in particular." if _volume != null else "Straw. The last lot has gone.")
		return
	if _volume != null:
		Captions.say(self, "It goes one at a time. The army was particular.")
		return
	_volume = Hands.of(player).give() as LibVolume
	add_child(_volume)
	_volume.transform = Transform3D(Basis(Vector3.UP, 0.35) * Basis(Vector3.BACK, 0.09), Vector3(0.02, 0.3, 0.01))
	_left = AWAY
	sound("lib_stairs_crate", Vector3(0, 0.3, 0), -6.0)
	var library := Lanthorn.of(self)
	if library != null and not _volume.book_id in sent():
		(library.memory.get_or_add("stairs_sent", []) as Array).append(_volume.book_id)
	Captions.say(self, "It will go out with the next train.")
	Lanthorn.stamp(self, "posters")


## The ids of the books that have been to a camp.
func sent() -> Array:
	var library := Lanthorn.of(self)
	return library.memory.get("stairs_sent", []) if library != null else []


## Skips the wait, for tests.
func hurry() -> void:
	_left = 0.0


## A book that has been away shows its stamp when it is taken up again.
func _noticed(node: Node) -> void:
	if node is LibVolume and node != _volume and (node as LibVolume).book_id in sent():
		_mark.call_deferred(node)


func _mark(volume: LibVolume) -> void:
	if not is_instance_valid(volume) or volume == _volume or not volume.is_inside_tree() or volume.has_node("CampStamp"):
		return
	var measure := LibBooks.size(volume.entry)
	var camp := CAMPS[absi(hash(volume.book_id)) % CAMPS.size()]
	var ink := words("WAR LIBRARY SERVICE\n%s\nREAD AND RETURNED" % camp.to_upper(), 0.0085, Vector3(measure.x * 0.02, measure.z + 0.001, measure.y * 0.27), Color("7a3a6a", 0.85), "typed", volume)
	ink.name = "CampStamp"
	ink.rotation = Vector3(-PI / 2.0, 0.14, 0)
	ink.pixel_size = minf(ink.pixel_size, measure.x * 0.8 / ink.font.get_string_size("WAR LIBRARY SERVICE", HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x)
	if volume.get_parent() is Hands:
		Captions.say(self, "It has a stamp in it: %s. Somebody has turned down a page." % camp)
