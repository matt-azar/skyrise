class_name HospitalPharmacyDelivery
extends Prop
## Five crates of new stock on the big table, and the docket that came with them.
## What is not on the wall or on somebody's tray is still in its crate.

const EACH := 6
const CRATES := 5

var _handles: Array[Interactable] = []
var _load: Array[Node3D] = []
var _docket: Interactable
var _wall: HospitalPharmacyWall


func _ready() -> void:
	for crate: int in CRATES:
		_handles.append(handle("Fill a tray from this crate", Vector3(0.38, 0.36, 0.36), Vector3(crate_x(crate), 0.17, 0), _take.bind(crate)))
		_load.append(pivot(Vector3(crate_x(crate), 0.05, 0)))
	_docket = handle("Read the docket", Vector3(0.2, 0.12, 0.28), Vector3(1.22, 0.05, 0.16), _read)
	FloorManager.when_complete(func() -> void:
		_wall = HospitalPharmacyWall.of(self)
		if _wall != null:
			_wall.changed.connect(refresh)
			refresh())


static func crate_x(crate: int) -> float:
	return -1.02 + crate * 0.43


## What is left in a crate.
func inside(crate: int) -> Array[String]:
	var left: Array[String] = []
	var away := _on_trays()
	for id: String in _wall.order().slice(crate * EACH, crate * EACH + EACH):
		if not id in _wall.stands and not id in away:
			left.append(id)
	return left


func _on_trays() -> Array[String]:
	var away: Array[String] = []
	for tray: HospitalPharmacyTray in _trays():
		away.append_array(tray.things)
	return away


## Every tray there is, in hands or put down somewhere.
func _trays() -> Array[HospitalPharmacyTray]:
	var found: Array[HospitalPharmacyTray] = []
	var held := Hands.carried(self) as HospitalPharmacyTray
	if held != null:
		found.append(held)
	var floors := FloorManager.containing(self)
	if floors != null and floors.floor_root != null:
		for node: Node in floors.floor_root.get_children():
			var dropped := node as Hands.Dropped
			if dropped != null and dropped.item is HospitalPharmacyTray and not dropped.is_queued_for_deletion():
				found.append(dropped.item as HospitalPharmacyTray)
	return found


func _take(player: Player, crate: int) -> void:
	if _wall == null:
		return
	var tray := Hands.of(player).item as HospitalPharmacyTray
	var left := inside(crate)
	if left.is_empty():
		Captions.say(self, "Straw. Good straw. It has a label: STRAW.")
		return
	if tray == null:
		tray = HospitalPharmacyTray.new()
		Hands.of(player).take(tray)
	if tray.things.size() >= HospitalPharmacyTray.MOST:
		Captions.say(self, "The tray is full.")
		return
	for id: String in left:
		if tray.things.size() < HospitalPharmacyTray.MOST:
			tray.add(id)
	Hands.of(player).describe()
	sound("hospital_pharmacy_tray", Vector3(crate_x(crate), 0.3, 0), -4.0)
	refresh()


func _read(player: Player) -> void:
	if _wall == null:
		return
	if _wall.is_done():
		sound("hospital_pharmacy_sign", Vector3(1.22, 0.05, 0.16), -4.0)
		Captions.say(self, "Signed for. The next delivery comes when nobody is looking.", 4.0)
		_wall.send_for_more(func() -> void: sound("hospital_pharmacy_tray", Vector3(0, 0.3, 0), -6.0, 0.8))
		return
	var held := Hands.of(player).item as HospitalPharmacyTray
	var strays := 0
	for tray: HospitalPharmacyTray in _trays():
		if tray != held:
			strays += tray.things.size()
			tray.get_parent().queue_free()
	refresh.call_deferred()
	if strays > 0:
		Captions.say(self, "You put the stray tray back in the crates.")
		return
	Captions.say(self, "Delivery %d. Thirty things. %s put away. The index cards say where." % [_wall.delivery + 1, "None" if _wall.homes() == 0 else str(_wall.homes())], 5.0)


func refresh() -> void:
	if _wall == null or not is_inside_tree():
		return
	_docket.prompt = "Sign for the next delivery" if _wall.is_done() else "Read the docket"
	for crate: int in CRATES:
		for old: Node in _load[crate].get_children():
			old.queue_free()
		var left := inside(crate)
		_handles[crate].prompt = "Fill a tray from this crate" if not left.is_empty() else "Look in the empty crate"
		var glass := HospitalGlassware.new()
		_load[crate].add_child(glass)
		var all := _wall.order().slice(crate * EACH, crate * EACH + EACH)
		for i: int in all.size():
			if all[i] in left:
				var it := HospitalPharmacy.thing(all[i])
				var lean := Basis.from_euler(Vector3(0.09 * sin(i * 2.1), 0.4 * sin(i * 1.7), 0.08 * cos(i * 3.3)))
				glass.add(int(it.shape), Transform3D(lean, Vector3((i % 3 - 1) * 0.112, 0.03, (i / 3 - 0.5) * 0.135)), HospitalPharmacy.color_of(all[i]), 0.22, 0.78, 1.0)
		glass.finish()


