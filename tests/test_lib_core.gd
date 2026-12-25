extends LibSuite
## What the grand library's areas share.


func test_lib_core_a_book_leaves_its_shelf_and_comes_back() -> void:
	var id: String = LibBooks.all().keys()[0]
	var case_id: String = LibBooks.entry(id).case
	var shelf := await enter(case_id.to_pascal_case()) as LibCase
	check(shelf.is_home(id), "the book is not on its shelf")
	var hold := shelf.handle_of(id)
	hold.use(game.player)
	check(Hands.has(shelf, "book:" + id), "the book is not in the hand")
	check(not shelf.is_home(id), "the book is in two places")
	hold.use(game.player)
	await physics_frames(3)
	check(Hands.carried(shelf) == null, "the book is still in the hand")
	check(shelf.is_home(id), "the book did not go back")


func test_lib_core_ticket_is_stamped_once() -> void:
	await enter("HallWest1")
	Lanthorn.stamp(library(), "ladder")
	Lanthorn.stamp(library(), "ladder")
	equal(library().stamps(), ["ladder"], "stamps")


func test_lib_core_ladder_rolls() -> void:
	var ladder := await enter("HallLadderWest") as LibLadder
	await stand(ladder, Vector3(1.0, 0, 1.4))
	var climb := prompted(ladder, "Climb the ladder") as PropStation
	climb.use(game.player)
	Input.action_press(&"forward")
	await wait_until(func() -> bool: return library().has_stamp("ladder"), 5.0, "a climb to the top")
	Input.action_release(&"forward")
	await press(&"leave")
