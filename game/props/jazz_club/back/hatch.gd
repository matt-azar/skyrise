class_name LullBackHatch
## What Little Hatch plays when he trades fours, and what he makes of the answer.
## A phrase is a list of hits, each [beat from 0 to 16, force from 0 to 1, stroke].

const FOUR := 16.0
const T := 1.0 / 3.0
const S := 2.0 / 3.0 # The second half of a swung beat.
## Bars for each level, from easy to daring. Each hit is [beat, force].
const BARS: Array[Array] = [
	[[[0, 1], [1, 0.6], [2, 1], [3, 0.6]], [[0, 1], [1, 0.6], [2, 1], [2 + S, 0.5], [3, 0.9]], [[0, 1], [2, 0.8], [3, 0.9]]],
	[[[0, 1], [S, 0.5], [1, 0.8], [2, 1], [3, 0.7]], [[0, 0.9], [1, 0.5], [1 + S, 0.9], [2 + S, 0.6], [3, 0.8]], [[0, 1], [1 + S, 1], [3, 0.6]]],
	[[[S, 0.9], [1 + S, 0.9], [2 + S, 0.9], [3, 0.6]], [[0, 1], [1 + S, 1], [2 + S, 0.5], [3, 0.5], [3 + S, 0.9]], [[0, 0.7], [S, 0.4], [1, 0.9], [1 + S, 0.4], [2, 0.5], [2 + S, 1]]],
	[[[0, 1], [T, 0.4], [S, 0.6], [1, 0.9], [2, 1], [2 + T, 0.4], [2 + S, 0.6], [3, 0.9]], [[0, 0.5], [T, 0.5], [S, 1], [1 + T, 0.5], [1 + S, 0.5], [2, 1], [2 + S, 0.5], [3, 0.5], [3 + T, 1]], [[1, 1], [1 + T, 0.6], [1 + S, 0.6], [2, 1], [3 + S, 0.9]]],
	[[[0, 1], [T, 0.3], [S, 0.3], [1, 0.3], [1 + T, 1], [1 + S, 0.3], [2, 0.3], [2 + T, 0.3], [2 + S, 1], [3, 0.3], [3 + T, 0.3], [3 + S, 0.3]], [[0, 1], [S, 0.9], [1 + T, 0.9], [2, 0.9], [2 + S, 0.9], [3 + T, 0.9]], [[S, 1], [1, 0.5], [2 + S, 1], [3, 0.5]]],
	[[[0, 1], [0.25, 0.4], [0.5, 0.5], [0.75, 0.4], [1, 0.9], [1.5, 0.5], [1.75, 0.8], [2.25, 0.5], [2.5, 1], [3, 0.5], [3.25, 0.4], [3.5, 0.9]], [[0, 1, "buzz"], [1 + S, 1], [2 + S, 0.9], [3, 0.4], [3 + T, 0.4], [3 + S, 1]], [[3 + S, 1]], [[0, 0.4], [T, 0.4], [S, 1], [1, 0.4], [1 + T, 1], [1 + S, 0.4], [2, 1], [2 + S, 1, "rim"], [3, 0.6, "rim"], [3 + S, 1]]],
]


## His next four bars. With an answer to work from, he says it back first, then bends it.
static func phrase(level: int, answer: Array, dice: RandomNumberGenerator) -> Array:
	var bars: Array = BARS[clampi(level, 0, BARS.size() - 1)]
	var pick := dice.randi() % bars.size()
	var a: Array = bars[pick]
	var b: Array = bars[(pick + 1 + dice.randi() % (bars.size() - 1)) % bars.size()]
	var made: Array = []
	if answer.size() < 3:
		for bar: int in 4:
			_lay(made, a if bar != 2 else b, bar * 4.0)
	else:
		var from := busiest(answer)
		for hit: Array in answer:
			var at := float(hit[0]) - from
			if at >= 0.0 and at < 8.0:
				made.append([at, clampf(float(hit[1]), 0.45, 1.0), "pad"])
		var theme: Array = []
		for hit: Array in made:
			if float(hit[0]) < 4.0:
				theme.append(hit)
		var shift := 0.0 if level < 2 else S if level < 4 else 1.0 + S
		for hit: Array in theme: # The same words, said late.
			var at := 8.0 + fmod(float(hit[0]) + shift, 4.0)
			made.append([at, hit[1], "rim" if level % 2 == 1 else "pad"])
			if level >= 3 and dice.randf() < 0.6:
				made.append([at + T, 0.3, "soft"])
		_lay(made, b, 12.0)
	var clean: Array = []
	made.sort_custom(func(one: Array, two: Array) -> bool: return one[0] < two[0])
	for hit: Array in made: # Nothing twice at once, and room to come in after it.
		if float(hit[0]) > FOUR - 0.45 or (not clean.is_empty() and float(hit[0]) - float(clean.back()[0]) < 0.12):
			continue
		clean.append(hit)
	return clean


static func _lay(made: Array, bar: Array, at: float) -> void:
	for hit: Array in bar:
		var force := float(hit[1])
		made.append([at + float(hit[0]), force, String(hit[2]) if hit.size() > 2 else ("soft" if force < 0.45 else "pad")])


## What was danced, moved to the nearest place in the beat. `heard` is [beat, force].
static func tidy(heard: Array) -> Array:
	var found: Dictionary[int, Array] = {} # By twelfths of a beat.
	for hit: Array in heard:
		var at := float(hit[0])
		var whole := floorf(at)
		var best := 0.0
		for spot: float in [0.0, 0.25, T, 0.5, S, 0.75, 1.0]:
			if absf(at - whole - spot) < absf(at - whole - best):
				best = spot
		var place := roundi((whole + best) * 12.0)
		if place >= 0 and place < roundi(FOUR * 12.0) and (not found.has(place) or float(found[place][1]) < float(hit[1])):
			found[place] = [place / 12.0, float(hit[1])]
	var places := found.keys()
	places.sort()
	return places.map(func(place: int) -> Array: return found[place])


## Where the two busiest bars start.
static func busiest(answer: Array) -> float:
	var best := 0.0
	var most := -1
	for from: float in [0.0, 4.0, 8.0]:
		var count := answer.filter(func(hit: Array) -> bool: return float(hit[0]) >= from and float(hit[0]) < from + 8.0).size()
		if count > most:
			most = count
			best = from
	return best


## Which remark suits an answer. Nothing here is a mark out of ten.
static func remark(answer: Array, his: Array, broke: bool) -> String:
	if answer.is_empty():
		return "rest"
	if broke:
		return "break"
	if answer.size() <= 5:
		return "few"
	var off := answer.filter(func(hit: Array) -> bool: return absf(float(hit[0]) - roundf(float(hit[0]))) > 0.1).size()
	var same := 0
	for hit: Array in answer:
		if his.any(func(one: Array) -> bool: return absf(float(one[0]) - float(hit[0])) < 0.1):
			same += 1
	if same >= answer.size() * 0.8 and absi(answer.size() - his.size()) <= 4:
		return "same"
	if answer.size() >= 34:
		return "busy"
	if off == 0:
		return "steady"
	return "around" if off > answer.size() * 0.55 else "good"
