class_name DinerGrillBoard
extends Node3D
## The plate on the board, where a dish is put together. Its origin is under the plate.

signal changed

const MOST := 16
## Remarks, by what a dish did worst at. Nothing is ever refused.
const BURNT: Array[String] = ["Charcoal. Some people ask for it.", "Black on both sides. It has character.", "That one could heat a house.", "Skip calls that Pittsburgh."]
const RAW: Array[String] = ["It's still mooing.", "Rare. Very rare.", "The middle is thinking about it."]
const ODD: Array[String] = ["Nobody ordered that. Somebody will.", "That isn't on the menu yet.", "Bold.", "It has everything in it but a reason."]
const GOOD: Array[String] = ["Order up.", "That's how it goes.", "Skip would nod.", "Looks like the picture."]
const GREAT: Array[String] = ["Order up. That one's a beauty.", "Perfect. Don't tell Skip.", "That is a plate of food.", "You could hang that in a window."]
## Kinds with no doneness of their own.
const COLD: Array[String] = ["cheese", "lettuce", "tomato", "onion", "pickle", "ketchup", "mustard", "mayo", "butter", "roll"]

var layers: Array[Dictionary] = []
## Seconds since the first layer, for how warm it still is.
var age := 0.0

var _plate: MeshInstance3D


func _init() -> void:
	name = "Board"
	_plate = MeshInstance3D.new()
	_plate.name = "Plate"
	_plate.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	_plate.set_instance_shader_parameter(&"done", Vector2(-1, -1))
	add_child(_plate)


## Puts one more thing on. "bun" is whichever half comes next. False if it is full.
func add(food: Dictionary) -> bool:
	if layers.size() >= MOST:
		return false
	if layers.is_empty():
		age = 0.0
	var kind := String(food.kind)
	if kind == "bun":
		kind = "bun_bottom" if layers.is_empty() else "bun_top"
	layers.append({"kind": kind, "top": snappedf(float(food.get("top", 0.0 if kind.begins_with("bun") or kind == "bread" else 1.0)), 0.01), "bottom": snappedf(float(food.get("bottom", 0.0 if kind.begins_with("bun") or kind == "bread" else 1.0)), 0.01)})
	if kind == "egg":
		layers[-1]["flips"] = int(food.get("flips", 0))
	if float(food.get("melt", -1.0)) >= 0.0:
		layers.append({"kind": "cheese", "top": 1.0, "bottom": 1.0, "melt": float(food.melt)})
	show_all()
	_plate.scale = Vector3(1.03, 0.9, 1.03)
	create_tween().tween_property(_plate, "scale", Vector3.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	changed.emit()
	return true


func take_off() -> Dictionary:
	if layers.is_empty():
		return {}
	var gone: Dictionary = layers.pop_back()
	show_all()
	changed.emit()
	return gone


## How high the next layer goes.
func height() -> float:
	var y := 0.008
	for layer: Dictionary in layers:
		y += DinerGrillFood.height_of(layer.kind)
	return y


## The finished dish. The board is empty after it.
func finish() -> Dictionary:
	var made := judge(layers, age)
	layers.clear()
	show_all()
	changed.emit()
	return made


func show_all() -> void:
	_plate.mesh = DinerGrillFood.dish({"item": "hamburger", "layers": layers}) if not layers.is_empty() else DinerGrillFood.plate_mesh()


func capture() -> Array:
	return layers.duplicate(true)


func restore(state: Array) -> void:
	layers.clear()
	for layer: Dictionary in state:
		if DinerGrillFood.HIGH.has(String(layer.get("kind", ""))):
			layers.append(layer.duplicate())
	show_all()


# --- What is it, and is it any good


static func kinds_of(stack: Array) -> Array[String]:
	var made: Array[String] = []
	for layer: Dictionary in stack:
		made.append("onion" if layer.kind == "onions" else String(layer.kind))
	return made


## How alike two lists are, from 0 to 1: steps to turn one into the other.
static func alike(a: Array[String], b: Array[String]) -> float:
	var row: Array[int] = []
	for j: int in b.size() + 1:
		row.append(j)
	for i: int in a.size():
		var corner := row[0]
		row[0] = i + 1
		for j: int in b.size():
			var step := mini(mini(row[j + 1], row[j]) + 1, corner + int(a[i] != b[j]))
			corner = row[j + 1]
			row[j + 1] = step
	return 1.0 - float(row[b.size()]) / maxf(maxi(a.size(), b.size()), 1.0)


## The thing on the menu that a stack is most like.
static func name_it(stack: Array) -> String:
	var kinds := kinds_of(stack)
	# Sauce is a kindness. It never makes something else of a burger.
	var plain: Array[String] = kinds.filter(func(kind: String) -> bool: return kind not in ["ketchup", "mustard", "mayo"])
	var best := "hamburger"
	var most := -1.0
	for id: String in Diner.menu():
		var about := Diner.item(id)
		if about.from != "grill":
			continue
		var wanted: Array[String] = []
		wanted.assign(about.steps)
		var near := alike(kinds if "mustard" in wanted else plain, wanted)
		if not kinds.is_empty() and wanted[0] == kinds[0]:
			near += 0.5
		if near > most:
			most = near
			best = id
	return best


static func doneness(done: float) -> float:
	if done < 0.8:
		return lerpf(0.35, 1.0, done / 0.8)
	return 1.0 - clampf((done - 1.5) / 1.3, 0.0, 1.0) * 0.75


## A DinerDish's data for a stack, with what the cook would say about it under "remark".
static func judge(stack: Array, seconds: float) -> Dictionary:
	var item := name_it(stack)
	var wanted: Array[String] = []
	wanted.assign(Diner.item(item).get("steps", []))
	var cooked := 0.0
	var count := 0
	var worst := 1.0
	var is_burnt := false
	for layer: Dictionary in stack:
		if layer.kind in COLD:
			continue
		var top := float(layer.top)
		var bottom := float(layer.bottom)
		var good := (doneness(top) + doneness(bottom)) / 2.0
		if String(layer.kind).begins_with("bun"): # Only the cut side meets the steel, and it need not.
			good = maxf(doneness(top if layer.kind == "bun_bottom" else bottom), 0.85 if maxf(top, bottom) < 0.8 else 0.0)
		elif layer.kind == "bread":
			good = maxf(good, 0.7 if maxf(top, bottom) < 0.8 else doneness(maxf(top, bottom)))
		elif layer.kind == "egg":
			good = doneness(maxf(bottom, top) if int(layer.get("flips", 0)) == 0 else bottom)
		cooked += good
		count += 1
		if good < worst:
			worst = good
			is_burnt = maxf(top, bottom) > 1.5
	var done := cooked / count if count > 0 else 0.6
	var found := kinds_of(stack)
	if "mustard" not in wanted:
		found = found.filter(func(kind: String) -> bool: return kind not in ["ketchup", "mustard", "mayo"])
	var order := alike(found, wanted)
	var warm := 1.0 - clampf((seconds - 40.0) / 120.0, 0.0, 1.0)
	var quality := clampf(done * 0.55 + order * 0.37 + warm * 0.08, 0.2, 1.0)
	if worst < 0.5:
		quality = minf(quality, 0.6)
	var remark: String
	if order < 0.55:
		remark = ODD.pick_random()
	elif worst < 0.62:
		remark = BURNT.pick_random() if is_burnt else RAW.pick_random()
	else:
		remark = GREAT.pick_random() if quality > 0.93 else GOOD.pick_random()
	return {"item": item, "quality": snappedf(quality, 0.01), "layers": stack.duplicate(true), "remark": remark}
