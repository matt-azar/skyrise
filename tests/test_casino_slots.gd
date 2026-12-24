extends CasinoSuite
## The slot hall: every one-armed bandit, the Comet, the big wheel, and the booth's cups and coins.


## Stands somewhere, with the eyes back from wherever a station had them.
func _walk(prop: Node3D, at: Vector3) -> void:
	await stand(prop, at)
	await wait_until(func() -> bool: return game.player._station_blend <= 0.0, 3.0, "the eyes to come back")


func _sit(bank: CasinoSlotsBank, machine: int) -> PropStation:
	var station := bank.station_of(machine)
	await _walk(bank, CasinoSlotsBank.place_of(machine) * Vector3(0.3, 0, 1.45))
	await use(station, "machine %d" % machine)
	check(station.in_use(), "machine %d can't be played" % machine)
	return station


func test_casino_slots_pay_what_the_glass_says() -> void:
	var bank := await enter("SlotsMule") as CasinoSlotsBank
	if bank == null:
		check(false, "bank has lost its script")
		return
	var station := await _sit(bank, 1)
	var data := CasinoSlots.read("mule")
	# Three coins on three bells.
	await press(&"right")
	await press(&"right")
	equal(bank.coins, 3, "coins after two presses")
	bank.next_stops = []
	for reel: int in 3:
		bank.next_stops.append((data.strips[reel] as Array).find(1.0))
	var had := Casino.chips(bank)
	var left := bank.left[1]
	await press(&"fire")
	check(bank.turning, "Space didn't pull the lever")
	await wait_until(func() -> bool: return not bank.turning, 5.0, "the reels to stop")
	equal(Casino.chips(bank), had - 3 + 25 * 3, "chips after three bells for three coins")
	equal(bank.left[1], left - 1, "the counter after a pull")
	check(not Casino.has_star(bank, "slots"), "bells are no jackpot")
	# Getting up halfway costs nothing.
	had = Casino.chips(bank)
	await press(&"fire")
	await physics_frames(20)
	station.leave()
	check(not bank.turning, "the reels turn with nobody there")
	equal(Casino.chips(bank), had, "chips after leaving halfway")
	await physics_frames(200)
	check(not bank.is_processing(), "an idle island is doing work")


func test_casino_slots_counter_keeps_its_promise() -> void:
	var bank := await enter("SlotsOwl") as CasinoSlotsBank
	if bank == null:
		check(false, "bank has lost its script")
		return
	var due := bank.left.find(bank.left.min())
	check(bank.left[due] <= 11, "no machine here is nearly due")
	await _sit(bank, due)
	bank.left[due] = 2
	Casino.pay(bank, 500)
	await press(&"fire")
	await wait_until(func() -> bool: return not bank.turning, 5.0, "the pull before the last")
	if bank.left[due] == 1: # Unless luck came first.
		await press(&"fire")
		await wait_until(func() -> bool: return not bank.turning, 5.0, "the last pull")
	check(Casino.has_star(bank, "slots"), "no star for a jackpot")
	equal(bank.left[due], int(CasinoSlots.read("owl").within), "the counter after a jackpot")
	var board := game.floors.floor_root.get_node(^"Generated/Props/SlotsBoard") as CasinoSlotsBoard
	equal(board.last, "Night Owl", "the board's last jackpot")
	var kept: Dictionary = JSON.parse_string(JSON.stringify(bank.capture()))
	var stops := bank.stops.duplicate(true)
	var left := bank.left.duplicate()
	bank.left.fill(5)
	bank.stops = bank.stops.map(func(_line: Array) -> Array: return [0, 0, 0])
	bank.restore(kept)
	equal(bank.left, left, "counters after loading")
	equal(str(bank.stops), str(stops), "reels after loading")


func test_casino_slots_every_machine_plays() -> void:
	var count := 0
	for name_: String in ["Mule", "Rabbit", "Pete", "Atom", "Moon", "Mermaid", "Owl"]:
		var bank := await enter("Slots" + name_) as CasinoSlotsBank
		if bank == null:
			check(false, name_ + " has lost its script")
			return
		for machine: int in 8:
			var station := await _sit(bank, machine)
			bank.pull()
			check(bank.turning, "%s %d doesn't pull" % [name_, machine])
			station.leave()
			count += 1
	equal(count, 56, "machines")


func test_casino_slots_comet_stops_where_it_is_stopped() -> void:
	var comet := await enter("SlotsComet") as CasinoSlotsGiant
	if comet == null:
		check(false, "comet has lost its script")
		return
	await _walk(comet, Vector3(0.2, 0, 1.5))
	await use(comet._station, "the Comet")
	var meter := CasinoSlots.meter(comet)
	var had := Casino.chips(comet)
	await press(&"fire")
	await wait_until(func() -> bool: return comet.phase == CasinoSlotsGiant.Phase.TURNING, 4.0, "the reels to turn")
	for reel: int in 3:
		var comet_at := (comet._data.strips[reel] as Array).find(0.0)
		await wait_until(func() -> bool: return posmod(roundi(comet._reels.spots[reel]), 20) == comet_at, 6.0, "the comet to come by")
		comet.stop_reel()
	await wait_until(func() -> bool: return comet.phase == CasinoSlotsGiant.Phase.READY, 3.0, "the result")
	equal(Casino.chips(comet), had + meter - 5, "chips after three comets")
	equal(CasinoSlots.meter(comet), CasinoSlots.METER_AGAIN, "the meter after it was won")
	check(Casino.has_star(comet, "slots"), "no star for three comets")
	# A key press stops a reel too, and a coin elsewhere feeds the meter.
	await press(&"fire")
	await wait_until(func() -> bool: return comet.phase == CasinoSlotsGiant.Phase.TURNING, 4.0, "the second pull")
	for reel: int in 3:
		await press(&"fire")
		await physics_frames(4)
	await wait_until(func() -> bool: return comet.phase == CasinoSlotsGiant.Phase.READY, 3.0, "the second result")
	equal(CasinoSlots.meter(comet), CasinoSlots.METER_AGAIN + 5, "the meter after a pull")
	casino().tell(&"slots_pull", {"coins": 3})
	equal(CasinoSlots.meter(comet), CasinoSlots.METER_AGAIN + 8, "the meter after three coins elsewhere")
	comet._station.leave()
	var stops := comet.stops.duplicate()
	var kept: Dictionary = JSON.parse_string(JSON.stringify(comet.capture()))
	comet.stops = [0, 0, 0]
	comet.restore(kept)
	equal(comet.stops, stops, "the Comet's reels after loading")


func test_casino_slots_wheel_spins_true() -> void:
	var wheel := await enter("SlotsWheel") as CasinoSlotsWheel
	if wheel == null:
		check(false, "wheel has lost its script")
		return
	await _walk(wheel, Vector3(0.3, 0, 1.1))
	await use(wheel._station, "the big wheel")
	Casino.pay(wheel, 300)
	var seen: Array[int] = []
	for turn: int in 14:
		var had := Casino.chips(wheel)
		wheel.chosen = 0
		await press(&"forward")
		await press(&"forward")
		equal(wheel.bets[0], 10, "chips on the moon")
		Input.action_press(&"fire")
		var event := InputEventAction.new()
		event.action = &"fire"
		event.pressed = true
		wheel._on_pressed(event)
		await physics_frames(10 + turn * 3)
		Input.action_release(&"fire")
		await wait_until(func() -> bool: return wheel.phase == CasinoSlotsWheel.Phase.SPINNING, 1.0, "the wheel to go")
		var start := wheel.turned
		await wait_until(func() -> bool: return wheel.phase == CasinoSlotsWheel.Phase.BET, 25.0, "the wheel to stop")
		check(wheel.turned != start, "the wheel never moved")
		check(absf(wheel.turned - roundf(wheel.turned)) < 0.3, "the flapper rests on a peg: %.2f" % wheel.turned)
		seen.append(wheel.result())
		equal(Casino.chips(wheel), had + (10 if wheel.result() == 0 else -10), "chips after a spin")
		if Casino.has_star(wheel, "wheel"):
			break
	check(Casino.has_star(wheel, "wheel"), "no star after %s" % str(seen))
	# Chips come back when the player walks off.
	wheel.put(3, 25)
	var before := Casino.chips(wheel)
	wheel._station.leave()
	equal(wheel.total(), 0, "bets left lying")
	equal(Casino.chips(wheel), before, "chips after walking off")
	var kept: Dictionary = JSON.parse_string(JSON.stringify(wheel.capture()))
	var was := wheel.result()
	wheel.turned += 7.0
	wheel.restore(kept)
	equal(wheel.result(), was, "the wheel after loading")
	equal((wheel._data.stops as Array).size(), 54, "stops on the wheel")


func test_casino_slots_booth_cup_and_counter() -> void:
	var booth := await enter("SlotsBooth") as CasinoSlotsBooth
	if booth == null:
		check(false, "booth has lost its script")
		return
	var handles := booth.find_children("*", "Interactable", true, false)
	await _walk(booth, Vector3(0.7, 0, 1.4))
	await use(handles[0] as Interactable, "the cups")
	var cup := Hands.carried(booth) as CasinoSlotsCup
	check(cup != null, "no cup in hand")
	await _walk(booth, Vector3(-0.55, 0, 1.4))
	await use(handles[1] as Interactable, "the bell")
	equal(booth.rung, 1, "rings")
	# What a machine pays falls in the cup.
	var bank := await enter("SlotsPete") as CasinoSlotsBank
	await _sit(bank, 0)
	bank.left[0] = 1
	await press(&"fire")
	await wait_until(func() -> bool: return not bank.turning, 5.0, "the jackpot")
	equal(cup.coins, 40, "coins in the cup")
	bank.station_of(0).leave()
	cup.add(30)
	var counter := await enter("SlotsCounting") as CasinoSlotsCounter
	await _walk(counter, Vector3(0, 0, 1.0))
	var had := Casino.chips(counter)
	await use(counter.find_children("*", "Interactable", true, false)[0] as Interactable, "the counting machine")
	check(counter.counting, "nothing is counted")
	await wait_until(func() -> bool: return not counter.counting, 8.0, "the count")
	equal(counter.counted, 70, "coins counted")
	equal(cup.coins, 0, "coins left in the cup")
	equal(Casino.chips(counter), had + CasinoSlotsCounter.BONUS, "the bonus for a full cup")
	Hands.of(game.player).discard()
	# Prizes come once each.
	var prizes := await enter("SlotsPrizes") as CasinoSlotsVendor
	await _walk(prizes, Vector3(0, 0, 0.9))
	for i: int in 6:
		await use(prizes.find_children("*", "Interactable", true, false)[0] as Interactable, "the prize machine")
		await wait_until(func() -> bool: return prizes.got.size() == i + 1 and not prizes._busy, 3.0, "prize %d" % i)
		check(Hands.has(prizes, "trinket"), "no prize in hand")
		Hands.of(game.player).item.on_use.call(game.player)
		Hands.of(game.player).discard()
	var kept: Dictionary = JSON.parse_string(JSON.stringify(prizes.capture()))
	prizes.got.clear()
	prizes.restore(kept)
	equal(prizes.got.size(), 6, "prizes after loading")
	var gum := await enter("SlotsGum") as CasinoSlotsVendor
	await _walk(gum, Vector3(0, 0, 0.9))
	await use(gum.find_children("*", "Interactable", true, false)[0] as Interactable, "the gumballs")
	await wait_until(func() -> bool: return Hands.has(gum, "gumball"), 3.0, "a gumball")
	# With full hands the next one waits in the tray.
	await use(gum.find_children("*", "Interactable", true, false)[0] as Interactable, "the gumballs again")
	await wait_until(func() -> bool: return gum._waiting != null, 3.0, "a gumball in the tray")
	Hands.of(game.player).item.on_use.call(game.player)
	check(Hands.carried(gum) == null, "the gumball is still there")
	await use(gum._outlet, "the gumball in the tray")
	check(Hands.has(gum, "gumball"), "the tray's gumball can't be taken")
	Hands.of(game.player).discard()
	var ash := await enter("SlotsAsh1") as CasinoSlotsAsh
	await _walk(ash, Vector3(0.8, 0, 0))
	await use(ash.find_children("*", "Interactable", true, false)[0] as Interactable, "the ash stand")
	check(ash.is_processing(), "the ash stand doesn't spin")
	await wait_until(func() -> bool: return not ash.is_processing(), 8.0, "the ash stand to stop")


func test_casino_slots_kept_seat_plays_along() -> void:
	var rabbit := await enter("SlotsRabbit") as CasinoSlotsBank
	if rabbit == null:
		check(false, "rabbit has lost its script")
		return
	var mule := await enter("SlotsMule") as CasinoSlotsBank
	var left := rabbit.left[7]
	rabbit._show_chip(false)
	await _sit(mule, 4) # On the far side of the mules, with a wall in front of them.
	await press(&"fire")
	await wait_until(func() -> bool: return not mule.turning, 5.0, "a pull")
	await wait_until(func() -> bool: return rabbit.left[7] != left, 6.0, "the other player's pull")
	mule.station_of(4).leave()
	var had := Casino.chips(rabbit)
	await _walk(rabbit, CasinoSlotsBank.place_of(7) * Vector3(0.3, 0, 1.4))
	await use(rabbit._chip_handle, "the chip in the tray")
	equal(Casino.chips(rabbit), had + 1, "chips after taking the one in the tray")


func test_casino_slots_prize_car_turns_once_around() -> void:
	var prize := await enter("SlotsPrize") as CasinoSlotsPrize
	var car := await enter("SlotsCar") as GarageCar
	if prize == null or car == null:
		check(false, "the platform or the car has lost its script")
		return
	var before := car.global_transform
	await _walk(prize, Vector3(3.1, 0, 3.1))
	await use(prize.find_children("*", "Interactable", true, false)[0] as Interactable, "the platform's button")
	await physics_frames(60 * 12)
	check(not car.global_transform.is_equal_approx(before), "the car stands still")
	await wait_until(func() -> bool: return not prize.is_physics_processing(), 20.0, "the platform to stop")
	check(car.global_position.distance_to(before.origin) < 0.02, "the car wandered off")
	check(car.global_basis.z.dot(before.basis.z) > 0.999, "the car didn't come all the way around")
	casino().tell(&"slots_jackpot", {"name": "The Comet", "chips": 500})
	check(prize.won, "three comets don't win the car")
	(car.find_child("DriverDoor", true, false) as Interactable).use(game.player)
	await physics_frames(5)
	check(car.occupied(), "nobody can sit in the prize car")
	game.player.stand()
	await physics_frames(5)
