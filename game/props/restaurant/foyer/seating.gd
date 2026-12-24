class_name RestFoyerSeating
## Who may sit where. The parties, tables and wishes are in
## data/restaurant/foyer_seating.json. A seating is {party id: table number}.
##
## Table 7 is M. Personne's, so nobody sits there. Whoever wants nobody beside them is
## happy next to it.

const PATH := "res://data/restaurant/foyer_seating.json"
const NOBODY := 7

static var _data: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty():
		_data = Building.read_json(PATH)
	return _data


static func parties() -> Array:
	return data().parties


static func party(id: String) -> Dictionary:
	for one: Dictionary in parties():
		if one.id == id:
			return one
	return {}


static func table(number: int) -> Dictionary:
	return data().tables[str(number)]


static func beside(number: int) -> Array[int]:
	var found: Array[int] = []
	for pair: Array in data().beside:
		if int(pair[0]) == number:
			found.append(int(pair[1]))
		elif int(pair[1]) == number:
			found.append(int(pair[0]))
	return found


## Who sits at a table, or "".
static func who(seating: Dictionary, number: int) -> String:
	for id: String in seating:
		if int(seating[id]) == number:
			return id
	return ""


## What is wrong with a party's place, or "" if they are happy. They may change their
## minds when others are seated.
static func trouble(id: String, seating: Dictionary) -> String:
	var about := party(id)
	var at := int(seating[id])
	var place := table(at)
	if int(place.seats) < int(about.guests) and not (about.wishes[0] as Dictionary).has("seats"):
		return "Table %d is too small for this party." % at
	for wish: Dictionary in about.wishes:
		var kept := true
		if wish.has("seats"):
			kept = int(place.seats) == int(wish.seats) if wish.get("exactly", false) else int(place.seats) >= int(wish.seats)
		elif wish.has("is"):
			kept = place["is"].has(wish["is"])
		elif wish.has("not"):
			kept = not place["is"].has(wish["not"])
		elif wish.has("apart"):
			kept = not seating.has(wish.apart) or not beside(at).has(int(seating[wish.apart]))
		else:
			var free := beside(at).any(func(near: int) -> bool: return who(seating, near).is_empty())
			var company := beside(at).any(func(near: int) -> bool: return not who(seating, near).is_empty())
			kept = free if wish.beside == "nobody" else company
		if not kept:
			return wish["or"]
	return ""


static func is_done(seating: Dictionary) -> bool:
	return seating.size() == parties().size() and seating.keys().all(func(id: String) -> bool: return trouble(id, seating).is_empty())
