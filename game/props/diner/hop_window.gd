class_name DinerHopWindow
extends DinerHopStand
## The tray that hangs on a car's window. DinerHopLot hangs one on every car.
##
## Behind the player's back what was ordered gets eaten, a bite here and there. Then
## there are coins on the tray, and now and then a note.

const HUNGRY := 3.0 # Seconds between bites
const OUT := 0.2 # How far from the glass the middle of the tray is

var space := 0
var lot: DinerHopLot
var tip := 0
var note := ""
## True from being served until the last bite.
var eating := false

var _appetite: Timer
var _coins: Node3D
var _hooks: MeshInstance3D


func _init() -> void:
	height = 0.05
	rotation.y = PI / 2.0 # Long side along the door
	position = Vector3(OUT, 0, 0)
	set_meta(&"kept_by_parent", true)


func _ready() -> void:
	_set_up()
	_coins = pivot(Vector3(0, height + 0.014, 0))
	var hooks := BowlingAssembly.new()
	for side: float in [-0.17, 0.17]: # Over the glass, and a brace against the door
		hooks.tube([Vector3(side, 0.03, -0.17), Vector3(side, 0.09, -0.19), Vector3(side, 0.09, -0.215), Vector3(side, 0.03, -0.22)], 0.005, "#c3c8cb r0.28 m0.9", 6)
		hooks.tube([Vector3(side, 0.046, 0.12), Vector3(side, -0.12, -0.12), Vector3(side, -0.13, -0.12)], 0.006, "#c3c8cb r0.28 m0.9", 6)
	hooks.rounded(Vector3(0.4, 0.022, 0.018), 0.008, Vector3(0, -0.13, -0.115), "#17191d r0.8")
	_hooks = part(hooks.build(), Vector3.ZERO)
	_appetite = Timer.new()
	_appetite.wait_time = HUNGRY
	_appetite.timeout.connect(_bite)
	add_child(_appetite)
	tray_changed.connect(_on_tray)
	_show()


func place() -> String:
	return "car:%d" % space


func _offer(held: Held) -> String:
	if lot != null and lot.calling == space and held == null:
		return "Take the order"
	if tray != null and tip > 0:
		return "Take the tip: " + Diner.money(tip)
	if held is DinerTray and tray == null:
		return "Hang the tray on the window"
	return super(held)


func _may_take() -> bool:
	return not eating and tip == 0


func _use(player: Player) -> void:
	if lot != null and lot.calling == space and Hands.of(player).item == null:
		lot.answer(self, Vector3(-OUT, 0.15, 0))
		_describe(player)
	elif tray != null and tip > 0:
		_take_tip(player)
	else:
		super(player)


func _take_tip(player: Player) -> void:
	sound("diner_hop_coins", Vector3.UP * height, -6.0)
	DinerHop.earn(self, tip)
	tip = 0
	if not note.is_empty():
		Captions.say(self, "“%s”" % note, 6.0)
		var notes: Array = DinerHop.shift(self).get_or_add("notes", [])
		if note not in notes:
			notes.append(note)
		note = ""
	_show()
	_describe(player)


func _on_tray() -> void:
	_show()
	var diner := Diner.of(self)
	if tray == null or eating or diner == null:
		return
	var order := diner.order_at(place())
	if order.is_empty() or tray.dishes().is_empty():
		return
	var result := diner.serve(place(), tray.dishes(), false)
	if not result.get("right", false):
		var left: Array[String] = []
		for id: String in result.get("missing", []):
			left.append(_title({"item": id}))
		Captions.say(self, "Still to come: " + ", ".join(left) + ".")
		return
	DinerHop.add(self, "trays")
	set_meta(&"tip", int(result.tip))
	set_meta(&"note", lot.thanks(space) if lot != null else "")
	eating = true
	_appetite.start()
	if lot != null:
		lot.served(space)


func _bite() -> void:
	var diner := Diner.of(self)
	if tray == null or (diner != null and diner.is_watched(tray.global_position + Vector3.UP * 0.06)):
		return
	for dish: Dictionary in tray.dishes():
		if dish.get("eaten", false):
			continue
		dish["bites"] = int(dish.get("bites", 0)) + 2
		dish["eaten"] = int(dish.bites) >= DinerDish.BITES
		tray.show_it()
		return
	_appetite.stop()
	eating = false
	tip = int(get_meta(&"tip", 5))
	note = String(get_meta(&"note", ""))
	_show()
	if lot != null:
		lot.finished(space)


## The coins, and the corner of a folded note.
func _show() -> void:
	_hooks.visible = tray != null
	for old: Node in _coins.get_children():
		old.free()
	if tray == null or tip <= 0:
		return
	_coins.add_child(coins(tip))
	if not note.is_empty():
		var paper := BowlingAssembly.new()
		paper.box(Vector3(0.075, 0.0015, 0.05), Vector3(0.19, 0.002, 0.02), "#f1e9a8 r0.9", Vector3(0, 18, 0))
		paper.box(Vector3(0.075, 0.0015, 0.046), Vector3(0.19, 0.008, 0.018), "#f7f0bc r0.9", Vector3(12, 18, 0))
		part(paper.build(), Vector3.ZERO, _coins)
	Blocks.light_from_probes(_coins)


## A little heap of change.
static func coins(cents: int) -> MeshInstance3D:
	var made := BowlingAssembly.new()
	var left := cents
	var i := 0
	for value: int in [25, 10, 5, 1]:
		while left >= value and i < 9:
			left -= value
			var radius: float = {25: 0.0122, 10: 0.009, 5: 0.0106, 1: 0.0095}[value]
			var at := Vector3(0.1 + 0.022 * cos(i * 2.4) * sqrt(i), 0.001 + 0.0018 * (i % 3), 0.05 + 0.02 * sin(i * 2.4) * sqrt(i))
			made.cylinder(radius, 0.0019, at, "#a8643a r0.4 m0.8" if value == 1 else "#c9ccd0 r0.3 m0.9", Vector3(6.0 * (i % 3), i * 40.0, 0), 14)
			i += 1
	var node := MeshInstance3D.new()
	node.mesh = made.build()
	return node


func capture() -> Variant:
	var state: Dictionary = super()
	state.merge({"eating": eating, "tip": tip, "note": note, "tip_later": get_meta(&"tip", 0), "note_later": get_meta(&"note", "")})
	return state


func restore(state: Variant) -> void:
	var kept: Dictionary = state
	eating = true # So that putting the tray back orders nothing.
	super(kept)
	eating = bool(kept.get("eating", false)) and tray != null
	tip = int(kept.get("tip", 0)) if tray != null else 0
	note = String(kept.get("note", ""))
	set_meta(&"tip", int(kept.get("tip_later", 0)))
	set_meta(&"note", String(kept.get("note_later", "")))
	if eating:
		_appetite.start()
	else:
		_appetite.stop()
	_show()
	_describe(null)
