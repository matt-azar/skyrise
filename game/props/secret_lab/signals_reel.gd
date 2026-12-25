class_name LabSignalsReel
## A reel of tape to carry from the recorder to the computer.

const ID := "lab_reel"
const GROUP := &"lab_signals_reel"


static func held(net: LabSignals, key: String, maker: Prop) -> Held:
	var item := Held.new(StringName(ID + ":" + key), "Reel, %s" % net.label_of(key).to_lower(), Vector3(0.25, 0.03, 0.25))
	item.add_to_group(GROUP)
	item.pose = Transform3D(Basis.from_euler(Vector3(0.9, 0.2, 0.0)), Vector3(0.2, -0.17, -0.42))
	var made := LabSignalsKit.reel(maker, maker)
	maker.remove_child(made)
	made.position.y = 0.014
	item.add_child(made)
	var label := maker.words(net.label_of(key), 0.016, Vector3(0, 0.0165, 0.032), Color("2b2822"), "typed", made)
	label.rotation.x = -PI / 2.0
	return item


## The tape a carried reel holds, or "".
static func carried(from: Node) -> String:
	var item := Hands.carried(from)
	return String(item.id).get_slice(ID + ":", 1) if item != null and String(item.id).begins_with(ID + ":") else ""


## True while a reel is in somebody's hands or lying about.
static func is_out(from: Node, key: String) -> bool:
	for node: Node in from.get_tree().get_nodes_in_group(GROUP):
		if String((node as Held).id) == ID + ":" + key and not node.is_queued_for_deletion():
			return true
	return false
