extends PierSuite
## Tickets, the rider's card and seats that go for a ride.


func test_tickets_and_card() -> void:
	var sign := await enter("ArrivalSign") as Prop
	Pier.pay(sign, "ring_toss", 4)
	equal(pier().tickets(), 4, "tickets after a game")
	check(not pier().spend(5), "bought something too dear")
	check(pier().spend(3), "could not spend tickets")
	Pier.punch(sign, "wheel")
	await game.floors.load_floor(1)
	await game.floors.load_floor(36)
	equal(pier().tickets(), 1, "tickets after coming back")
	check(pier().has_ridden("wheel"), "the card was forgotten")


func test_a_seat_goes_along_and_lets_go() -> void:
	var sign := await enter("ArrivalSign") as Prop
	var car := sign.pivot(Vector3(0, 0, 2))
	var seat := PierSeat.add(sign, "Ride", "", Vector3.ONE * 0.4, Vector3(0, -1, 0.3), car, Vector3(0, 1, 0))
	await stand(sign, Vector3(0, -2.45, 1.6))
	seat.use(game.player)
	car.position = Vector3(0, 6, 8)
	await get_tree().create_timer(0.8).timeout
	await settle()
	check(game.player.camera.global_position.distance_to(seat.view.global_position) < 0.05, "the camera stayed behind")
	seat.leave()
	await settle()
	check(game.player.station == null, "still on the ride")
	check(game.player.global_position.distance_to(sign.to_global(Vector3(0, -2.45, 1.6))) < 0.3, "the player was moved")
