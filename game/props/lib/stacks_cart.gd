class_name LibStacksCart
extends Prop
## Ten books to put back by their marks. Each is off its shelf until the player
## gives it to its own case. The cart remembers which are left, and on another
## day there are ten more.

const LOAD := 10
const EACH_CASE := 2 ## No case lends the cart more than this.

var left: Array[String] = []
var day := "" ## When it was last filled.
var put_away := 0 ## Of this load.

var _slots: Dictionary[String, Dictionary] = {} # Book id: {"at": Transform3D, "hold": Interactable}
var _return: Interactable
var _is_set := false


func _ready() -> void:
	remember()
	_return = handle("Put it back on the cart", Vector3(0.96, 0.5, 0.52), Vector3(0, 0.95, 0), _put_back)
	_return.collision_layer = 0
	var watch := Timer.new()
	watch.wait_time = 0.3
	watch.autostart = true
	watch.timeout.connect(_look_at_hands)
	add_child(watch)
	FloorManager.when_complete(_begin)


func _begin() -> void:
	var library := Lanthorn.of(self)
	if library != null:
		library.news.connect(_on_news)
	if not _is_set or (left.is_empty() and day != today()):
		fill(today())


func today() -> String:
	return Time.get_date_string_from_system()


func capture() -> Variant:
	return {"left": left, "day": day, "done": put_away}


func restore(state: Variant) -> void:
	var saved := state as Dictionary
	_is_set = true
	day = String(saved.get("day", ""))
	put_away = int(saved.get("done", 0))
	left.clear()
	for id: Variant in saved.get("left", []) as Array:
		if not LibBooks.entry(String(id), self).is_empty():
			left.append(String(id))
	_lay_out()


## Chooses the day's books from the stacks' own cases and stands them on the cart.
func fill(which_day: String) -> void:
	_is_set = true
	day = which_day
	put_away = 0
	left.clear()
	var dice := RandomNumberGenerator.new()
	dice.seed = hash(which_day)
	var can: Array[Dictionary] = []
	for book: Dictionary in LibBooks.all().values():
		if String(book.case).begins_with("stacks_") and not LibVolume.is_out(String(book.id), self):
			can.append(book)
	for i: int in range(can.size() - 1, 0, -1):
		var j := dice.randi() % (i + 1)
		var other := can[i]
		can[i] = can[j]
		can[j] = other
	var lent: Dictionary[String, int] = {}
	for book: Dictionary in can:
		var case := String(book.case)
		if left.size() < LOAD and lent.get(case, 0) < EACH_CASE:
			lent[case] = lent.get(case, 0) + 1
			left.append(String(book.id))
	_lay_out()


func _lay_out() -> void:
	for id: String in _slots:
		var old := _slots[id]
		(old.hold as Interactable).queue_free()
		if is_instance_valid(old.book) and (old.book as Node).get_parent() == self:
			(old.book as Node).queue_free()
	_slots.clear()
	for i: int in left.size():
		var side := 1.0 if i % 2 == 0 else -1.0
		var facing := Basis(Vector3.UP, 0.0 if side > 0.0 else PI) * Basis(Vector3.RIGHT, deg_to_rad(-14))
		var size := LibBooks.size(LibBooks.entry(left[i], self))
		var at := Transform3D(facing, Vector3(side * (-0.34 + 0.165 * (i / 2)), 0.752, side * 0.205))
		_slots[left[i]] = {"at": at * LibVolume.on_shelf(size), "size": size, "book": null}
		_stand(left[i], LibVolume.make(left[i], self))
		var hold := handle("Take %s" % LibBooks.entry(left[i], self).get("title", ""), Vector3(maxf(size.z + 0.03, 0.09), size.y, 0.1), at * Vector3(0, size.y / 2.0, -0.04), _take.bind(left[i]))
		_slots[left[i]]["hold"] = hold
	get_tree().call_group(&"lib_cases", &"refresh")


func _stand(id: String, book: LibVolume) -> void:
	add_child(book)
	book.transform = _slots[id].at
	_slots[id].book = book
	Blocks.light_from_probes(book)


func _take(player: Player, id: String) -> void:
	var book := _slots[id].book as LibVolume
	if book == null or book.get_parent() != self:
		return
	Hands.of(player).take(book)
	sound("moby_library_shelve", (_slots[id].at as Transform3D).origin, -9.0, 1.1)
	Captions.say(self, "%s. %s." % [book.entry.get("mark", ""), book.title], 3.0)
	_look_at_hands()


func _put_back(player: Player) -> void:
	var book := Hands.of(player).item as LibVolume
	if book == null or not book.book_id in left:
		return
	Hands.of(player).give()
	_stand(book.book_id, book)
	sound("moby_library_shelve", Vector3(0, 0.8, 0), -9.0, 0.9)
	_look_at_hands()


func _look_at_hands() -> void:
	var held := Hands.carried(self) as LibVolume
	_return.collision_layer = Interactable.LAYER if held != null and held.book_id in left else 0
	for id: String in _slots:
		var book: Variant = _slots[id].book
		var here := is_instance_valid(book) and (book as Node).get_parent() == self
		(_slots[id].hold as Interactable).collision_layer = Interactable.LAYER if here and _return.collision_layer == 0 else 0


func hold_of(id: String) -> Interactable:
	return _slots[id].hold as Interactable if _slots.has(id) else null


func _on_news(what: StringName, about: Dictionary) -> void:
	var id := String(about.get("id", ""))
	if id in left and what == &"slip" and _slots.has(id): # The desk wants it, so it has gone home.
		var book: Variant = _slots[id].book
		if is_instance_valid(book) and (book as Node).get_parent() == self:
			(book as Node).queue_free()
			_slots[id].book = null
			left.erase(id)
			_look_at_hands()
		return
	if not id in left or not what in ([&"shelved", &"borrowed", &"sent"] as Array[StringName]):
		return
	left.erase(id)
	put_away += 1
	if left.is_empty():
		Lanthorn.stamp(self, "shelving")
		await get_tree().create_timer(3.0, false).timeout
		Captions.say(self, "The cart is empty.")
	elif what == &"shelved":
		Captions.say(self, "%d %s left on the cart." % [left.size(), "book is" if left.size() == 1 else "books are"], 2.0)
