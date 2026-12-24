extends Prop
## A vending machine that has given up on coins. Point at something behind the
## glass and it comes down.

## Named in "machines" of data/security/break.json.
@export var machine := "snacks"

const FULL := 4
const TRAY := Vector3(0, 0.36, 0.3)
const PITCH := 0.075

var stock: Array[int] = []
var tray := -1

var _goods: Array = []
var _rows: Array[Array] = []
var _spots: Array[Vector3] = []
var _handles: Array[Interactable] = []
var _take: Interactable
var _in_tray: Node3D
var _busy := false


func _ready() -> void:
	remember()
	var about: Dictionary = SecurityThings.file("break").machines[machine]
	_goods = about.goods
	var across := int(about.across)
	for i: int in _goods.size():
		stock.append(FULL)
		var spot := Vector3((i % across - (across - 1) / 2.0) * 0.74 / across, 1.56 - i / across * 0.3, 0.2)
		_spots.append(spot)
		var row: Array[Node3D] = []
		for deep: int in FULL:
			var item := SecurityThings.model(_goods[i])
			item.position = spot - Vector3(0, 0, deep * PITCH)
			add_child(item)
			row.append(item)
		_rows.append(row)
		var title := String(SecurityThings.spec(_goods[i]).title)
		var use := handle("Have the " + title.to_lower(), Vector3(0.7 / across, 0.24, 0.05), spot + Vector3(0, 0.1, 0.16), func(_player: Player) -> void: vend(i))
		use.name = "Slot%d" % (i + 1)
		_handles.append(use)
	_in_tray = pivot(TRAY)
	_take = handle("", Vector3(0.6, 0.2, 0.12), TRAY + Vector3(0, 0.06, 0.08), _on_take)
	_take.name = "Take"
	words(about.name, 0.12, Vector3(0, 1.905, 0.356), Color(String(about.ink)), about.font)
	loop("loop_fridge", Vector3(0, 0.3, 0), -22.0, 7.0).autoplay = true
	_show()


func capture() -> Variant:
	return {"stock": stock, "tray": tray}


func restore(state: Variant) -> void:
	var saved: Array = state.get("stock", [])
	for i: int in mini(saved.size(), stock.size()):
		stock[i] = int(saved[i])
	if stock.max() == 0: # Somebody comes by and fills it.
		stock.fill(FULL)
	tray = clampi(int(state.get("tray", -1)), -1, _goods.size() - 1)
	_show()


func vend(which: int) -> void:
	if _busy:
		return
	if tray >= 0:
		Captions.say(self, "There is something in the tray already.")
		return
	if stock[which] == 0:
		sound("click", _spots[which], -6.0, 0.6)
		Captions.say(self, "Sold out. The light says so, sadly.")
		return
	_busy = true
	sound("security_break_vend", Vector3(0, 0.9, 0.2), -4.0)
	var falling := _rows[which][0] as Node3D
	for deep: int in range(1, stock[which]):
		create_tween().tween_property(_rows[which][deep], "position:z", _spots[which].z - (deep - 1) * PITCH, 1.1)
	var drop := create_tween()
	drop.tween_property(falling, "position:z", 0.275, 1.1)
	drop.tween_property(falling, "position:y", TRAY.y, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await drop.finished
	stock[which] -= 1
	tray = which
	_busy = false
	_show()


func _on_take(player: Player) -> void:
	if tray < 0:
		return
	var id: String = _goods[tray]
	tray = -1
	_show()
	Hands.of(player).take(SecurityThings.held(id))
	sound("security_break_flick", TRAY, -8.0)


func _show() -> void:
	for i: int in _rows.size():
		for deep: int in FULL:
			var item := _rows[i][deep] as Node3D
			item.position = _spots[i] - Vector3(0, 0, deep * PITCH)
			item.visible = deep < stock[i]
	for old: Node in _in_tray.get_children():
		old.queue_free()
	if tray >= 0:
		_in_tray.add_child(SecurityThings.model(_goods[tray]))
		_take.prompt = "Take the " + String(SecurityThings.spec(_goods[tray]).title).to_lower()
	_take.enabled = tray >= 0
	_take.collision_layer = Interactable.LAYER if tray >= 0 else 0
