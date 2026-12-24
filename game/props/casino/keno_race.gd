class_name CasinoKenoRace
## The arithmetic of the race book, for the mechanical derby and for the races on the wire.
##
## Every horse has a weight. The chance to win is its share of all the weights, second place
## is drawn the same way from those left, and so on, so the chances can be worked out exactly.
## The odds on the board know a horse's class and the distance. They don't know how it feels
## today: that is only in the notes, and it is worth reading.

const TAKE := 0.84 ## The part of the money that goes back to the bettors.
const TODAY := 0.7 ## How much a good or a bad day matters.
const WIN := 0
const PLACE := 1
const SHOW := 2
const KINDS: Array[String] = ["win", "place", "show"]
## The odds a bookmaker chalks: how much, to how much.
const LADDER: Array[Vector2i] = [Vector2i(1, 5), Vector2i(2, 5), Vector2i(1, 2), Vector2i(3, 5), Vector2i(4, 5), Vector2i(1, 1), Vector2i(6, 5), Vector2i(7, 5), Vector2i(8, 5), Vector2i(9, 5), Vector2i(2, 1), Vector2i(5, 2), Vector2i(3, 1), Vector2i(7, 2), Vector2i(4, 1), Vector2i(9, 2), Vector2i(5, 1), Vector2i(6, 1), Vector2i(7, 1), Vector2i(8, 1), Vector2i(9, 1), Vector2i(10, 1), Vector2i(12, 1), Vector2i(15, 1), Vector2i(20, 1), Vector2i(25, 1), Vector2i(30, 1), Vector2i(40, 1), Vector2i(50, 1)]
const GOOD: Array[String] = ["Worked like a dream this morning.", "Ate everything, then looked for more.", "Pulling at the chain. Wants to go.", "Never ran sweeter.", "Bright eye, loose stride. Fit."]
const FAIR: Array[String] = ["Same as ever.", "No news.", "Slept well enough.", "Nothing to report.", "Seen worse, seen better."]
const POOR: Array[String] = ["Squeaks on the turn.", "Left half the oats.", "Stiff behind. Needs oil.", "Sulking.", "Coughed twice, then once more."]


## The chance of each horse to win, to come in the first two and in the first three.
static func chances(weights: Array[float]) -> Array[Array]:
	var total := 0.0
	for weight: float in weights:
		total += weight
	var win: Array[float] = []
	var place: Array[float] = []
	var show: Array[float] = []
	for i: int in weights.size():
		win.append(weights[i] / total)
		place.append(win[i])
		show.append(0.0)
	for a: int in weights.size():
		for b: int in weights.size():
			if a == b:
				continue
			var both := win[a] * weights[b] / (total - weights[a])
			place[b] += both
			for c: int in weights.size():
				if c != a and c != b:
					show[c] += both * weights[c] / (total - weights[a] - weights[b])
	for i: int in weights.size():
		show[i] += place[i]
	return [win, place, show]


## The best odds on the ladder that leave the house its share.
static func odds(chance: float) -> Vector2i:
	var best := LADDER[0]
	for step: Vector2i in LADDER:
		if chance * (1.0 + float(step.x) / step.y) <= TAKE:
			best = step
	return best


static func written(price: Vector2i) -> String:
	return "EVEN" if price.x == price.y else "%d-%d" % [price.x, price.y]


## What a bet wins, besides the bet itself.
static func winnings(bet: int, price: Vector2i) -> int:
	return bet * price.x / price.y


## How far behind the winner each horse finishes, in strides: 0 for the winner.
static func run(weights: Array[float]) -> Array[float]:
	var late: Array[float] = []
	for weight: float in weights:
		late.append(-(log(weight) - log(-log(clampf(randf(), 1e-6, 1.0 - 1e-6)))))
	var first: float = late.min()
	for i: int in late.size():
		late[i] -= first
	return late


## The horses' indexes, first to last.
static func order(late: Array[float]) -> Array[int]:
	var result: Array[int] = []
	result.assign(range(late.size()))
	result.sort_custom(func(a: int, b: int) -> bool: return late[a] < late[b])
	return result


static func feeling() -> int:
	return [-1, -1, 0, 0, 0, 1, 1].pick_random()


static func remark(today: int, pick: int) -> String:
	var lines: Array[String] = POOR if today < 0 else GOOD if today > 0 else FAIR
	return lines[pick % lines.size()]
