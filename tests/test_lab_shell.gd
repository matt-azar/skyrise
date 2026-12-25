extends LabSuite
## The secret lab's clearance card and the news its areas share.


func test_lab_card_is_stamped_once_and_remembered() -> void:
	await start_game()
	await game.floors.load_floor(LEVEL)
	var annex := lab()
	check(annex != null, "no SecretLab on the floor")
	check(annex.is_restored, "the lab is not ready")
	SecretLab.stamp(annex, "weights")
	SecretLab.stamp(annex, "weights")
	equal(annex.stamps(), ["weights"], "stamps after one twice")
	var state: Variant = JSON.parse_string(JSON.stringify(annex.capture()))
	for id: String in SecretLab.STAMPS:
		SecretLab.stamp(annex, id)
	check(annex.is_cleared(), "all stamps do not clear the visitor")
	annex.restore(state)
	equal(annex.stamps(), ["weights"], "stamps from a save")
	check(not annex.is_cleared(), "cleared with one stamp")
