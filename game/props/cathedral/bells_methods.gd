class_name CathedralBellsMethods
## The orders in which eight bells can be rung. A row lists the bells by their
## places, treble 1 to tenor 8. A bell moves at most one place from row to row.

const ROUNDS: Array[int] = [1, 2, 3, 4, 5, 6, 7, 8]
## Places that stand still at each change. Everyone else swaps with a neighbor.
const HUNT: Array[String] = ["", "18"]
const LEAD: Array[String] = ["78", "18", "78", "18", "78", "18", "78", "18", "78", "18", "78", "18", "78"] # Plain Bob Triples, the tenor behind
const PLAIN := "1278"
const BOB := "1478"
## Each call moves two bells: the first now follows the second. To Queens and home again.
const CALLS: Array[Array] = [[2, 3], [4, 5], [6, 7], [2, 5], [4, 7], [2, 7], [7, 2], [5, 2], [7, 4], [3, 2], [5, 4], [7, 6]]
const NAMES: Dictionary[String, String] = {
	"rounds": "Rounds", "calls": "Call changes", "hunt": "Plain Hunt", "bob": "Plain Bob Triples, with bobs", "course": "Plain Bob Triples, plain course",
}


## The next row, with the bells in the places named by `still` staying where they are.
static func change(row: Array[int], still: String) -> Array[int]:
	var next: Array[int] = row.duplicate()
	var place := 0
	while place < next.size() - 1:
		if still.contains(str(place + 1)):
			place += 1
			continue
		next[place] = row[place + 1]
		next[place + 1] = row[place]
		place += 2
	return next


## The rows of a touch and what is called: {"rows", "calls": {row: line}, "from": the row the method starts at}.
static func touch(id: String) -> Dictionary:
	var rows: Array[Array] = []
	var calls: Dictionary[int, String] = {}
	var from := 2
	match id:
		"rounds":
			for i: int in 12:
				rows.append(ROUNDS)
		"calls":
			_rounds(rows)
			var now: Array[int] = ROUNDS.duplicate()
			for pair: Array in CALLS:
				calls[rows.size() - 1] = "%d_to_%d" % pair
				var place := now.find(int(pair[0]))
				now = now.duplicate()
				now[place] = pair[1]
				now[place + 1] = pair[0]
				for i: int in 6 if pair == [2, 7] else 2: # Queens is worth hearing for longer.
					rows.append(now)
			_rounds(rows)
		"hunt":
			_rounds(rows)
			calls[0] = "go_hunt"
			for i: int in 16:
				rows.append(change(_last(rows), HUNT[i % 2]))
			_rounds(rows)
		"bob":
			_rounds(rows)
			calls[0] = "go_bob"
			for lead: int in 4: # A bob at each of four leads brings them home in 56.
				for i: int in LEAD.size():
					if i == LEAD.size() - 2:
						calls[rows.size() - 1] = "bob"
					rows.append(change(_last(rows), LEAD[i]))
				rows.append(change(_last(rows), BOB))
			_rounds(rows)
		"course": # Six leads without a call come home in 84 changes.
			_rounds(rows)
			calls[0] = "go_bob"
			for lead: int in 6:
				for still: String in LEAD:
					rows.append(change(_last(rows), still))
				rows.append(change(_last(rows), PLAIN))
			_rounds(rows)
	calls[rows.size() - 1] = "thats_all"
	return {"rows": rows, "calls": calls, "from": from}


static func _rounds(rows: Array[Array]) -> void:
	rows.append(ROUNDS)
	rows.append(ROUNDS)


static func _last(rows: Array[Array]) -> Array[int]:
	var row: Array[int] = []
	row.assign(rows[-1])
	return row
