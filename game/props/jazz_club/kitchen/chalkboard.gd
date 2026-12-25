class_name LullKitchenChalkboard
extends Prop
## Tonight's menu in chalk. While the club hides from a raid it is a tea room's.

const TONIGHT: Array[String] = ["Chicken and waffles   .75", "Hash and eggs   .35", "Grits   .10", "Biscuit   .05", "Sweet potato pie   .20", "Coffee   .05"]
const HIDING: Array[String] = ["Pot of tea   .10", "Cucumber sandwich   .15", "Watercress on toast   .15", "Boiled egg   .10", "Biscuit and jam   .05", "Seed cake   .10"]

var _title: Label3D
var _lines: Array[Label3D] = []
var _special: Label3D


func _ready() -> void:
	_title = words("", 0.085, Vector3(0, 0.41, 0.022), Color("f2e8d0"), "script")
	for i: int in 6:
		_lines.append(words("", 0.054, Vector3(0, 0.27 - i * 0.092, 0.022), Color("ece6d8"), "hand"))
	_special = words("", 0.045, Vector3(0, -0.33, 0.022), Color("f0a088"), "hand")
	handle("Read the board", Vector3(0.9, 1.0, 0.08), Vector3(0, 0, 0.02), func(_player: Player) -> void:
		sound("jazz_kitchen_chalk", Vector3.ZERO, -14.0)
		if _is_hiding():
			Captions.say(self, "The board has a tea room’s menu on it.")
		else:
			Captions.say(self, "The kitchen serves after the bar closes."))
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
	_special.text = "Open until five o’clock" if hiding else "Please order at the bar."
