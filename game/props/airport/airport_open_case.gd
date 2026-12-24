class_name AirportOpenCase
extends Prop
## A suitcase lying open, with what is in it to look at. Closing it makes it
## something to pick up again.

const SECONDS := 0.8

var case: AirportCase
var contents: AirportContents


## Opens a case that lies somewhere.
static func unpack(dropped: Hands.Dropped) -> AirportOpenCase:
	if dropped == null or not dropped.item is AirportCase:
		return null
	var opened := AirportOpenCase.new()
	opened.name = "OpenCase"
	opened.collision_layer = 0
	opened.case = dropped.item as AirportCase
	var where := dropped.global_transform
	var flat := Vector3(where.basis.z.x, 0, where.basis.z.z).normalized()
	if flat == Vector3.ZERO:
		flat = Vector3.BACK
	var home := dropped.get_parent()
	dropped.remove_child(opened.case)
	dropped.queue_free()
	home.add_child(opened)
	opened.global_transform = Transform3D(Basis.looking_at(-flat), where.origin)
	opened._open()
	return opened


func _open() -> void:
	add_child(case)
	case.transform = Transform3D.IDENTITY
	contents = AirportContents.new()
	contents.fill(case.which())
	add_child(contents)
	contents.position = Vector3(0, 0.02, 0)
	Blocks.light_from_probes(self)
	sound("airport_latch", Vector3(0, 0.1, 0.2), -4.0)
	var swing := create_tween()
	swing.tween_interval(0.25)
	swing.tween_callback(sound.bind("airport_case_open", Vector3(0, 0.1, 0), -8.0))
	swing.tween_property(case.lid, "rotation:x", -1.95, SECONDS).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	swing.tween_callback(func() -> void:
		if contents.first_words != "":
			Captions.say(self, contents.first_words))
	handle("Close the " + case.title.to_lower(), Vector3(case.size.x, 0.06, 0.09), Vector3(0, case.size.y * 0.5 - 0.02, case.size.z / 2.0 + 0.03),
			func(_player: Player) -> void: close())
	var airport := Airport.of(self)
	if airport != null:
		var opened: Array = airport.memory.get_or_add("opened", [])
		if not opened.has(case.which()):
			opened.append(case.which())
	fact("airport_case_" + case.which())


func close() -> void:
	for thing: Node in find_children("*", "Interactable", true, false):
		(thing as Interactable).enabled = false
	var swing := create_tween()
	swing.tween_property(case.lid, "rotation:x", 0.0, 0.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	swing.tween_callback(_shut)


func _shut() -> void:
	sound("airport_latch", Vector3(0, 0.1, 0.2), -2.0, 0.9)
	contents.queue_free()
	remove_child(case)
	var dropped := Hands.Dropped.new(case)
	get_parent().add_child(dropped)
	dropped.global_transform = global_transform
	await get_tree().create_timer(0.6, false).timeout # Lets the latch finish.
	queue_free()
