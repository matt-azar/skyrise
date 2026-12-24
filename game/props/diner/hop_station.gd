class_name DinerHopStation
extends Prop
## The carhops' little desk by the street door: June's tip jar, and the shift card,
## which is hers and counts whatever the player does.

const JAR := Vector3(-0.2, 0.93, 0.02)
const CARD := Vector3(0.12, 1.02, -0.03)
const KIND: Array[String] = [
	"June keeps the first line empty. It's yours.", "One down. You carried it like you'd done it before.", "Somebody out there is eating a hot supper because of you.",
	"Mel says you can stay as long as you like.", "June would trust you with the back row.", "Your feet will hurt tomorrow. It's worth it.",
	"Nobody waited. Nobody minded, either.", "Dot wrote “good” on the back, and underlined it.",
]

var _fill: Node3D
var _numbers: Label3D
var _jar: Interactable
var _card: Interactable


func _ready() -> void:
	var glass := BowlingAssembly.new()
	glass.lathe([Vector2(0.052, 0), Vector2(0.06, 0.006), Vector2(0.06, 0.13), Vector2(0.048, 0.152), Vector2(0.05, 0.172), Vector2(0.054, 0.176)], JAR, "glass", Vector3.ZERO, 20)
	glass.box(Vector3(0.078, 0.05, 0.001), JAR + Vector3(0, 0.07, 0.0615), "#f1e7d0 r0.9", Vector3(0, 0, -3))
	part(glass.build(), Vector3.ZERO)
	var name_on := words("June’s", 0.036, JAR + Vector3(0, 0.07, 0.0635), Color("b81f2b"), "hand")
	name_on.rotation.z = deg_to_rad(-3)
	name_on.visibility_range_end = 6.0
	_fill = pivot(JAR + Vector3.UP * 0.004)
	var tilt := Vector3(-14, 0, 0)
	var card := BowlingAssembly.new()
	card.box(Vector3(0.24, 0.3, 0.004), CARD, "#ead9a8 r0.9", tilt)
	card.box(Vector3(0.24, 0.045, 0.005), CARD + Vector3(0, 0.124, -0.031 + 0.001), "#c4202b r0.8", tilt)
	part(card.build(), Vector3.ZERO)
	var page := pivot(CARD)
	page.rotation.x = deg_to_rad(tilt.x)
	words("SHIFT CARD", 0.028, Vector3(0, 0.126, 0.004), Color("f1e7d0"), "sign", page).visibility_range_end = 5.0
	words("June Pell-Ortega", 0.032, Vector3(0, 0.08, 0.004), Color("25356b"), "hand", page).visibility_range_end = 5.0
	_numbers = words("", 0.024, Vector3(0, -0.035, 0.004), Color("26241f"), "typed", page)
	_numbers.visibility_range_end = 5.0
	_numbers.line_spacing = 14.0
	_jar = handle("", Vector3(0.16, 0.22, 0.16), JAR + Vector3.UP * 0.1, _use_jar)
	_card = handle("Punch the shift card", Vector3(0.26, 0.32, 0.12), CARD, _punch)
	FloorManager.when_complete(func() -> void:
		var diner := Diner.of(self)
		if diner != null:
			diner.changed.connect(_show)
			diner.restored.connect(_show)
		_show())
	_show()


func _use_jar(_player: Player) -> void:
	var pocket := DinerHop.count(self, "pocket")
	if pocket > 0:
		DinerHop.add(self, "jar", pocket)
		DinerHop.add(self, "pocket", -pocket)
		sound("diner_hop_jar", JAR, -4.0)
		Captions.say(self, "%s for June. That makes %s." % [Diner.money(pocket), Diner.money(DinerHop.count(self, "jar"))], 3.0)
	else:
		sound("diner_hop_jar", JAR, -14.0, 1.2)
		var saved := DinerHop.count(self, "jar")
		Captions.say(self, "%s so far. June is saving for a telescope." % Diner.money(saved) if saved > 0 else "Empty, but for a button. June is saving for a telescope.", 3.0)


func _punch(_player: Player) -> void:
	sound("diner_hop_punch", CARD, -5.0)
	var trays := DinerHop.count(self, "trays")
	DinerHop.add(self, "punched")
	Captions.say(self, KIND[mini(trays, KIND.size() - 1)], 4.0)


func _show() -> void:
	var dropped := DinerHop.count(self, "dropped")
	_numbers.text = "Trays ......... %d\nBest tip .... %s\nDropped ....... %d%s" % [
		DinerHop.count(self, "trays"), Diner.money(DinerHop.count(self, "best")), dropped, "\n(nobody saw)" if dropped > 0 else ""]
	var pocket := DinerHop.count(self, "pocket")
	_jar.prompt = "Put %s in June’s jar" % Diner.money(pocket) if pocket > 0 else "Shake June’s tip jar"
	for old: Node in _fill.get_children():
		old.queue_free()
	var coins := mini(DinerHop.count(self, "jar") / 8, 46)
	if coins == 0:
		return
	var heap := BowlingAssembly.new()
	for i: int in coins:
		var out := 0.045 * sqrt(fposmod(i * 0.7549, 1.0))
		heap.cylinder(0.0105, 0.002, Vector3(cos(i * 2.4) * out, 0.003 + 0.0021 * i, sin(i * 2.4) * out), "#c9ccd0 r0.3 m0.9" if i % 4 != 0 else "#a8643a r0.4 m0.8", Vector3(12.0 * sin(i * 1.7), 0, 12.0 * cos(i * 2.9)), 10)
	part(heap.build(), Vector3.ZERO, _fill)
	Blocks.light_from_probes(_fill)
