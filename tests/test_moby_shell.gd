extends MobySuite
## What the areas of the Moby Dick floor share.


func test_moby_log_is_kept() -> void:
	await start_game()
	await game.floors.load_floor(55)
	await physics_frames(3)
	Pequod.enter(ship(), "chowder")
	Pequod.enter(ship(), "chowder")
	equal(ship().entries(), ["chowder"], "entries after two bowls")
	await game.floors.load_floor(1)
	await game.floors.load_floor(54)
	check(ship().has_logged("chowder"), "the log was forgotten")


func test_moby_storeys_are_where_the_plan_says() -> void:
	for storey: int in 4:
		check(absf(Building.lift("moby_dick", storey) - HEIGHTS[storey]) < 0.001, "storey %d moved" % storey)
