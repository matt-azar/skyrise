class_name DinerHop
## What the carhop's things share: the count of a shift, and coins.
##
## Coins picked up go in the pocket. The machines in the forecourt take one, and the
## rest is for June's jar. Nobody is ever stuck for a dime: see `coin`.

const STREET := Rect2(-2.6, 1.3, 7.6, 13.7) # The forecourt
const LOT := Rect2(-20, -15, 17.4, 30)


## Kept in the diner's memory: trays, best, dropped, pocket, jar, notes and calls.
static func shift(node: Node) -> Dictionary:
	var diner := Diner.of(node)
	return diner.memory.get_or_add("hop", {}) if diner != null else {}


static func count(node: Node, what: String) -> int:
	return int(shift(node).get(what, 0))


static func add(node: Node, what: String, more := 1) -> void:
	var now := shift(node)
	now[what] = maxi(int(now.get(what, 0)) + more, 0)
	var diner := Diner.of(node)
	if diner != null:
		diner.changed.emit()


## Puts a tip in the pocket, and in the diner's own count of tips.
static func earn(node: Node, cents: int) -> void:
	add(node, "pocket", cents)
	if cents > count(node, "best"):
		add(node, "best", cents - count(node, "best"))
	var diner := Diner.of(node)
	if diner != null:
		diner.add_tip(cents)


## Pays a machine. With nothing in the pocket, somebody left a coin in the slot.
static func coin(prop: Prop, cents: int, slot := Vector3(0, 1, 0.2)) -> void:
	prop.sound("diner_hop_slot", slot, -8.0)
	if count(prop, "pocket") >= cents:
		add(prop, "pocket", -cents)
	else:
		Captions.say(prop, "There is a coin in the slot already.", 2.5)
