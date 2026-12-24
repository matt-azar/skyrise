class_name LullKitchenChalkboard
extends Prop
## Tonight's menu in chalk. While the club hides from a raid it is a tea room's.

const TONIGHT: Array[String] = ["Chicken & waffles   .75", "Eggs, hash or both   .35", "Grits   .10   (free if sad)", "Biscuits, till they’re gone", "Sweet potato pie   .20", "Coffee   the first is free"]
const HIDING: Array[String] = ["Cucumber sandwiches", "Watercress, on toast", "Weak tea", "Weaker tea", "A biscuit (one)", "Silence is requested"]

var _title: Label3D
var _lines: Array[Label3D] = []
var _special: Label3D
var _rubbed := 0


func _ready() -> void:
	_title = words("", 0.085, Vector3(0, 0.41, 0.022), Color("f2e8d0"), "script")
	for i: int in 6:
		_lines.append(words("", 0.054, Vector3(0, 0.27 - i * 0.092, 0.022), Color("ece6d8"), "hand"))
	_special = words("", 0.045, Vector3(0, -0.33, 0.022), Color("f0a088"), "hand")
	handle("Read the board", Vector3(0.9, 1.0, 0.08), Vector3(0, 0, 0.02), func(_player: Player) -> void:
		sound("jazz_kitchen_chalk", Vector3.ZERO, -14.0)
		_rubbed += 1
		if _is_hiding():
			Captions.say(self, "A tea room. It says so right there.")
		else:
			Captions.say(self, ["Kitchen opens when the bar closes. It never says when that is.", "In a corner: “Tues: the usual, on the shelf over the range.”", "Somebody has drawn a very small drum kit."][_rubbed % 3]))
	Blocks.light_from_probes(self)
	_write()
	FloorManager.when_complete(func() -> void:
		var club := Lull.of(self)
		if club != null:
			club.raided.connect(func(_hiding: bool) -> void: _write()))


func _is_hiding() -> bool:
	var club := Lull.of(self)
	return club != null and club.hiding


func _write() -> void:
	var hiding := _is_hiding()
	_title.text = "Miss Tibbs’s Tea Room" if hiding else "After Hours"
	for i: int in 6:
		_lines[i].text = (HIDING if hiding else TONIGHT)[i]
	_special.text = "Please wipe your feet, officer." if hiding else "No substitutions. No solos."
