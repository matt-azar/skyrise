class_name LabLifeFood
## What is in the pantry, what a dish of it is like, and what Specimen 9 thinks of
## it. It likes a dish to be yellow, to make a noise, to be warm, and not to smell
## like an argument.

## Title, color, and what it is: y(ellow), c(risp), s(trong). The order is that of
## the labels in art/textures/lab_life/labels.webp.
const FOODS: Dictionary[String, Array] = {
	"peaches": ["Peaches", "f0a83a", "y"], "custard": ["Custard", "f3d567", "y"],
	"mustard": ["Mustard", "d6a012", "ys"], "saltines": ["Saltines", "e6cf9e", "c"],
	"walnuts": ["Walnuts", "a8774a", "c"], "bran_flakes": ["Bran flakes", "b77c3c", "c"],
	"beets": ["Beets", "8a1f3e", ""], "spinach": ["Spinach", "3f6b32", ""],
	"marshmallows": ["Marshmallows", "f4f0ee", ""], "coffee": ["Coffee", "3a2417", "s"],
	"pickles": ["Pickles", "7f9440", "cs"], "chalk": ["Chalk", "f0f2ee", "c"],
}
const WARM := 32.0
const HOT := 58.0
const COLUMNS := 4


static func title(id: String) -> String:
	return FOODS[id][0]


static func color(id: String) -> Color:
	return Color(String(FOODS[id][1]))


## The label's place on the sheet, which has four rows.
static func cell(id: String) -> Rect2:
	var i := FOODS.keys().find(id)
	return Rect2(i % COLUMNS / 4.0, floori(float(i) / COLUMNS) / 4.0, 0.25, 0.25)


static func _any(foods: Array, trait_: String) -> bool:
	return foods.any(func(id: String) -> bool: return String(FOODS[id][2]).contains(trait_))


## What it makes of a dish: color, noise, warmth and smell, each true if it approves.
static func verdict(foods: Array, heat: float) -> Dictionary:
	return {"color": _any(foods, "y"), "noise": _any(foods, "c"), "warmth": heat >= WARM, "smell": not _any(foods, "s")}


static func is_liked(judged: Dictionary) -> bool:
	return not judged.values().has(false)


static func names(foods: Array) -> String:
	var all := PackedStringArray()
	for id: String in foods:
		all.append(title(id))
	return ", ".join(all)
