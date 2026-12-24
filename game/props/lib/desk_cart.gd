class_name LibDeskCart
extends LibDeskProp
## The return cart. A book on loan that was dropped on another floor, or lost with a reload,
## turns up here, so no loan can ever be lost. A book the player leaves here goes home to
## its shelf while nobody looks.

const SLOTS := 6
const DECK := 0.852
const WAIT := 25.0 ## Seconds before a book left here is shelved.

var _slots: Array[LibVolume] = [null, null, null, null, null, null]
var _handles: Array[Interactable] = []
var _missing: Dictionary[String, int] = {} # Book id: checks in a row without a copy anywhere.
var _waited: Dictionary[String, float] = {} # Books the player left here.


func _ready() -> void:
	add_to_group(&"lib_desk_cart")
	for i: int in SLOTS:
		var take := handle("", Vector3(0.075, 0.26, 0.2), slot(i) + Vector3(0, 0.13, 0), _take.bind(i))
		take.collision_layer = 0
		_handles.append(take)
	live(func() -> String: return "Leave %s on the cart" % carried_book().title if carried_book() != null and _slots.has(null) else "", Vector3(0.86, 0.12, 0.4), Vector3(0, 0.86, 0), _leave)
	var clock := Timer.new()
	clock.wait_time = 1.5
	clock.autostart = true
	clock.timeout.connect(check)
	add_child(clock)
	FloorManager.when_complete(_start)


func _start() -> void:
	var library := Lanthorn.of(self)
	if library != null and not library.news.is_connected(_hear):
		library.news.connect(_hear)
	check()
	check()


func slot(i: int) -> Vector3:
	return Vector3(-0.32 + i * 0.128, DECK, 0.03)


## A book put back on its own shelf is returned, stamp or no stamp.
func _hear(what: StringName, about: Dictionary) -> void:
	if what == &"shelved" and LibDeskLoans.has(self, String(about.get("id", ""))):
		LibDeskLoans.end(self, String(about.id))


## Looks for loans that no longer exist anywhere, and brings them back here.
func check() -> void:
	if not is_inside_tree() or FloorManager.is_coming(self) or Lanthorn.of(self) == null:
		return
	for i: int in SLOTS:
		if _slots[i] != null and (not is_instance_valid(_slots[i]) or _slots[i].get_parent() != self or _slots[i].is_queued_for_deletion()):
			_slots[i] = null
			_name_slots()
	for id: String in LibDeskLoans.all(self).keys():
		if LibDeskLoans.copy_of(self, id) != null:
			_missing.erase(id)
			continue
		_missing[id] = _missing.get(id, 0) + 1
		if _missing[id] >= 2 and LibBooks.entry(id, self).is_empty(): # No longer in the catalog.
			LibDeskLoans.all(self).erase(id)
			_missing.erase(id)
		elif _missing[id] >= 2:
			_missing.erase(id)
			put(LibVolume.make(id, self))
	_shelve()


func put(volume: LibVolume) -> bool:
	var free := _slots.find(null)
	if free < 0:
		volume.queue_free()
		return false
	_slots[free] = volume
	if volume.get_parent() != null:
		volume.get_parent().remove_child(volume)
	add_child(volume)
	# Standing with its back to the reader.
	var stand := LibVolume.on_shelf(LibBooks.size(volume.entry))
	volume.transform = Transform3D(Basis.IDENTITY, slot(free) + Vector3(0, 0, LibBooks.size(volume.entry).x / 2.0)) * stand
	Blocks.light_from_probes(volume)
	_name_slots()
	return true


func _name_slots() -> void:
	for i: int in SLOTS:
		_handles[i].collision_layer = Interactable.LAYER if _slots[i] != null else 0
		if _slots[i] != null:
			_handles[i].prompt = "Take %s" % _slots[i].title


func _take(player: Player, i: int) -> void:
	var volume := _slots[i]
	if volume == null:
		return
	_slots[i] = null
	var was_left := _waited.erase(volume.book_id)
	_name_slots()
	Hands.of(player).take(volume)
	sound("lib_desk_book_up", slot(i), -6.0)
	if not was_left and LibDeskLoans.has(self, volume.book_id):
		Captions.say(self, LibDeskWords.next_of("found", absi(hash(volume.book_id))) % volume.title, 4.5)


func _leave(player: Player) -> void:
	var volume := carried_book()
	if volume == null or not _slots.has(null):
		return
	Hands.of(player).give()
	_waited[volume.book_id] = 0.0
	put(volume)
	sound("lib_desk_book_down", Vector3(0, DECK, 0), -7.0)


## Whatever the player left goes home, once they have looked away.
func _shelve() -> void:
	var library := Lanthorn.of(self)
	for i: int in SLOTS:
		var volume := _slots[i]
		if volume == null or not _waited.has(volume.book_id):
			continue
		_waited[volume.book_id] += 1.5
		if _waited[volume.book_id] < WAIT or library.is_watched(to_global(slot(i) + Vector3.UP * 0.1)):
			continue
		var id := volume.book_id
		_waited.erase(id)
		_slots[i] = null
		volume.queue_free()
		LibDeskLoans.end(self, id)
		_name_slots()
