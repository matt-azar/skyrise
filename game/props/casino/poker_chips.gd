class_name CasinoPokerChips
extends HotelChipStack
## Chips as a card player keeps them: mostly small ones, in neat stacks, so that a hundred
## looks like something to lose.


func show_amount(total: int) -> void:
	amount = total
	var counts: Array[int] = [0, 0, 0, 0] # Of 100, 25, 5 and 1.
	var left := total
	counts[3] = total % 5 + (5 if total >= 15 else 0)
	left -= counts[3]
	var fives := mini(left, 70) # The rest in larger chips.
	fives += (left - fives) % 25
	counts[2] = fives / 5
	left -= fives
	var quarters := mini(left, 200) + (left - mini(left, 200)) % 100
	counts[1] = quarters / 25
	counts[0] = mini((left - quarters) / 100, 60)
	var places: Array[Transform3D] = []
	var paints: Array[Color] = []
	var stack := 0
	for kind: int in counts.size():
		for i: int in counts[kind]:
			if i > 0 and i % 12 == 0:
				stack += 1
			var wobble := Vector2(sin(i * 5.1 + kind), cos(i * 3.7 + kind)) * 0.0009
			places.append(Transform3D(Basis(Vector3.UP, i * 1.7), Vector3((stack % 4) * 0.046 + wobble.x, (i % 12) * HIGH, (stack / 4) * 0.046 + wobble.y)))
			paints.append(COLORS[kind])
		if counts[kind] > 0:
			stack += 1
	multimesh.instance_count = places.size()
	for i: int in places.size():
		multimesh.set_instance_transform(i, places[i])
		multimesh.set_instance_color(i, paints[i])
