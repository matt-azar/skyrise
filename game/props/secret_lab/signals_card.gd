class_name LabSignalsCard
## A punched card with words typed along its top edge.

const ID := "lab_card"


static func held(maker: Prop, words: String) -> Held:
	var item := Held.new(StringName(ID + ":" + words), "Card, \"%s\"" % words, Vector3(0.187, 0.004, 0.083))
	item.pose = Transform3D(Basis.from_euler(Vector3(1.15, 0.1, 0.0)), Vector3(0.14, -0.16, -0.36))
	item.mass = 0.02
	var face := maker.part(LabSignalsKit.panel("card"), Vector3.ZERO)
	maker.remove_child(face)
	face.rotation.x = -PI / 2.0
	face.position.y = 0.003
	item.add_child(face)
	var back := maker.box(Vector3(0.187, 0.002, 0.083), Vector3(0, 0.001, 0), "#d8caa2 r0.9")
	maker.remove_child(back)
	item.add_child(back)
	var line := maker.words(words, 0.0075, Vector3(0.004, 0.0034, -0.0355), Color("2b2822"), "typed", item)
	line.rotation.x = -PI / 2.0
	return item


## The words on a carried card, or "" if there is none.
static func carried(from: Node) -> String:
	var item := Hands.carried(from)
	return String(item.id).trim_prefix(ID + ":") if item != null and String(item.id).begins_with(ID + ":") else ""
