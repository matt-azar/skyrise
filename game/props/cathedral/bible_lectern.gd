class_name CathedralBibleLectern
extends LibOpenBook
## The great Bible as it lies open on the eagle's wings, at the place where the player stopped.

const READING := 0.6 ## Seconds the camera takes to lean over the page.


## Runs on the thread that reads the floor.
func prepare() -> void:
	CathedralBible.warm()


func _ready() -> void:
	CathedralBible.register()
	book = CathedralBible.ID
	super()
	_station.prompt = "Read the Bible"
	var here := Cathedral.of(self)
	if here != null:
		here.restored.connect(refresh)
	# Three ribbons hang over the lower edge.
	var foot := page * PIXELS.y / float(PIXELS.x)
	var hung := pivot(_body.position)
	hung.rotation = _body.rotation
	var order := 0
	for id: String in CathedralBible.RIBBONS:
		var paint := "#%s r0.75" % CathedralBible.RIBBONS[id].darkened(0.15).to_html(false)
		var x := 0.022 + 0.017 * order
		var long := 0.085 + 0.022 * order
		box(Vector3(0.010, 0.0012, 0.030), Vector3(x, 0.026, foot + 0.013), paint, hung)
		var end := box(Vector3(0.010, long, 0.0012), Vector3.ZERO, paint, hung)
		end.position = Vector3(x, 0.026, foot + 0.028) + Basis(Vector3.RIGHT, -hung.rotation.x) * Vector3(0, -long / 2.0, 0)
		end.rotation = Vector3(-hung.rotation.x, 0, 0.05 * (order - 1))
		order += 1


func refresh() -> void:
	if is_inside_tree():
		CathedralBible.lay_place(self)
	super()
	if _station != null:
		_station.prompt = "Read the Bible"


func _begin() -> void:
	await get_tree().create_timer(READING).timeout
	if is_inside_tree() and _station.in_use() and reader == null:
		_read_on(CathedralBibleReader.open_bible(_station.player))


func _read_on(opened: CathedralBibleReader) -> void:
	reader = opened
	reader.closed.connect(_end)


## Opens it at a passage, for the card of lessons.
func read_at(player: Player, chapter: int, verse: int) -> void:
	if reader == null and player.station == null:
		CathedralBible.register()
		CathedralBibleReader.open_bible(player, chapter, verse)


## Turns to a passage in the open Bible, or with `find` to the pages to find one on, as the player
## would. For fixed views.
func look_up(reference: String, find := false) -> void:
	var bible := reader as CathedralBibleReader
	var goal := CathedralBible.parse(reference)
	if not find:
		bible.go_to_passage(goal.chapter, goal.verse)
		return
	bible.contents()
	bible.index.typed = reference


## Shows the chapters of a book to choose from. For fixed views.
func show_chapters(of: String) -> void:
	var bible := reader as CathedralBibleReader
	bible.use_ribbon("ruby", true)
	bible.contents()
	bible.index._show_chapters(CathedralBible.find_book(of))
