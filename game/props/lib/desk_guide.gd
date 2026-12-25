class_name LibDeskGuide
extends LibDeskProp
## Points the way to a book after its card was found: a lapis flag and a small light at its
## place, and now and then a word about the direction. It also notices when a book is taken
## whose card the player has looked at.

const GROUP := &"lib_desk_guide"
const TOLD := 3 ## How often it speaks for one book.
const EVERY := 11.0
const FEET := 3.28084

var book_id := ""

var _flag: Node3D
var _light: OmniLight3D
var _spoken := 0
var _left := 0.0


func _ready() -> void:
	add_to_group(GROUP)
	_flag = Node3D.new()
	_flag.top_level = true
	add_child(_flag)
	part(Ironwork.join([[Ironwork.box(Vector3(0.022, 0.26, 0.0012), 0.0, "#2c4aa0 r0.6 g0.35"), Vector3(0, 0.13, 0)], [Ironwork.box(Vector3(0.026, 0.045, 0.0016), 0.0, "#d9b566 r0.4 g0.5"), Vector3(0, 0.02, 0)]]), Vector3.ZERO, _flag)
	_light = lamp(Vector3(0, 0.12, 0.35), Color("ffd9a0"), 0.8, 2.2, _flag)
	_flag.hide()
	var clock := Timer.new()
	clock.wait_time = 0.4
	clock.autostart = true
	clock.timeout.connect(_look)
	add_child(clock)


## Where a book stands, from whichever case has it, or null.
func place(id: String) -> Variant:
	for one: Node in get_tree().get_nodes_in_group(&"lib_cases"):
		var case := one as LibCase
		if case != null and case.handle_of(id) != null:
			return case.place_of(id)
	return null


func point(id: String) -> void:
	book_id = ""
	_flag.hide()
	if LibVolume.is_out(id, self) or place(id) == null:
		return
	book_id = id
	_spoken = 0
	_left = 0.8
	for one: Node in get_tree().get_nodes_in_group(&"lib_cases"):
		var case := one as LibCase
		if case != null and case.handle_of(id) != null:
			var spot := case.handle_of(id)
			_flag.global_transform = Transform3D(spot.global_basis.orthonormalized(), spot.global_position) * Transform3D(Basis.IDENTITY, Vector3(0, -0.05, 0.045))
	_flag.show()


func stop() -> void:
	book_id = ""
	_flag.hide()


func _look() -> void:
	var held := carried_book()
	if held != null:
		var library := Lanthorn.of(self)
		if library != null and held.book_id in (library.memory.get("cards", []) as Array):
			Lanthorn.stamp(self, "catalog")
	if book_id.is_empty():
		return
	if LibVolume.is_out(book_id, self):
		stop()
		return
	var player := the_player()
	if player == null or player.station != null:
		return
	_left -= 0.4
	if _left > 0.0 or _spoken >= TOLD:
		return
	_left = EVERY
	_spoken += 1
	var says := words_to(player, place(book_id))
	if not says.is_empty():
		Captions.say(self, says, 3.6)


## "C 14 is behind you to the left, about 60 feet." Nothing when the player is there.
func words_to(player: Player, at: Vector3) -> String:
	var entry := LibBooks.entry(book_id, self)
	var way := at - player.global_position
	var flat := Vector2(way.x, way.z)
	if way.y > 3.9:
		return "%s is on the floor above: %s." % [entry.mark, LibDeskWords.place_of(entry)]
	if way.y < -1.5:
		return "%s is on the floor below: %s." % [entry.mark, LibDeskWords.place_of(entry)]
	if flat.length() < 2.2:
		return ""
	var ahead := -player.camera.global_basis.z
	var turn := rad_to_deg(Vector2(ahead.x, ahead.z).angle_to(flat))
	var side := "to the right" if turn > 0.0 else "to the left"
	var where := "straight ahead" if absf(turn) < 20.0 else "ahead, " + side if absf(turn) < 62.0 else side if absf(turn) < 118.0 else "behind you, " + side if absf(turn) < 160.0 else "behind you"
	return "%s is %s, about %d feet." % [entry.mark, where, maxi(5, roundi(flat.length() * FEET / 5.0) * 5)]
