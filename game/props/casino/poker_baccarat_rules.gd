class_name CasinoPokerBaccarat
## The rules of baccarat as the house deals it: two hands, and nobody has a choice.


## Tens and faces count nothing, and only the last digit of the sum counts.
static func points(codes: Array[int]) -> int:
	var sum := 0
	for code: int in codes:
		var rank := HotelPlayingCard.rank_of(code)
		sum += rank if rank < 10 else 0
	return sum % 10


## True if either hand has 8 or 9 in two cards, which ends the coup.
static func is_natural(player: Array[int], banker: Array[int]) -> bool:
	return points(player.slice(0, 2)) >= 8 or points(banker.slice(0, 2)) >= 8


static func player_draws(player: Array[int], banker: Array[int]) -> bool:
	return not is_natural(player, banker) and points(player.slice(0, 2)) <= 5


## `player` has a third card by now, if they drew one.
static func banker_draws(player: Array[int], banker: Array[int]) -> bool:
	if is_natural(player, banker):
		return false
	var mine := points(banker.slice(0, 2))
	if player.size() < 3:
		return mine <= 5
	var third := points([player[2]] as Array[int])
	match mine:
		0, 1, 2:
			return true
		3:
			return third != 8
		4:
			return third >= 2 and third <= 7
		5:
			return third >= 4 and third <= 7
		6:
			return third == 6 or third == 7
	return false


## Deals a whole coup from the end of the shoe: "player", "banker" and "winner".
static func coup(shoe: Array[int]) -> Dictionary:
	var player: Array[int] = []
	var banker: Array[int] = []
	for i: int in 2:
		player.append(shoe.pop_back())
		banker.append(shoe.pop_back())
	if player_draws(player, banker):
		player.append(shoe.pop_back())
	if banker_draws(player, banker):
		banker.append(shoe.pop_back())
	var by := points(player) - points(banker)
	return {"player": player, "banker": banker, "winner": "player" if by > 0 else "banker" if by < 0 else "tie"}
