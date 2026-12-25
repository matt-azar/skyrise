class_name LabSignalsReader
extends Prop
## The card reader. A card goes through it, the lamps run, and the answer comes out of
## the line printer.

const SLOT := Vector3(-0.12, 1.0, 0.1)

var last := ""
var _net: LabSignals
var _slot: Interactable
var _ready_lamp: MeshInstance3D
var _working := false


func _ready() -> void:
	part(LabSignalsKit.panel("reader"), Vector3(0, 0.86, 0.3015))
	_ready_lamp = ball(0.011, Vector3(0.3, 0.86, 0.302), "#7dffa0 g1.6")
	_slot = handle("Feed the card", Vector3(0.62, 0.3, 0.5), Vector3(0, 1.05, 0.05), func(player: Player) -> void:
		var words_on_it := LabSignalsCard.carried(self)
		if _working:
			return
		if words_on_it.is_empty():
			Captions.say(self, "The reader is empty. Use a card from the tray, or punch one.", 3.0)
			return
		Hands.of(player).discard()
		feed(words_on_it))
	_slot.name = "Slot"
	FloorManager.when_complete(func() -> void: _net = LabSignals.of(self))


func feed(card_words: String) -> void:
	_working = true
	last = card_words
	LabSignalsKit.paint(_ready_lamp, "#ffb347 g2")
	var card := pivot(SLOT + Vector3(0, 0.05, 0))
	card.rotation.x = -PI / 2.0
	part(LabSignalsKit.panel("card"), Vector3.ZERO, card)
	sound("lab_signals_feed", SLOT, -3.0)
	var slide := create_tween()
	slide.tween_property(card, "position:x", 0.24, 0.8).set_trans(Tween.TRANS_QUAD)
	slide.tween_property(card, "position:y", SLOT.y + 0.005, 0.2)
	await slide.finished
	card.queue_free()
	for node: Node in get_tree().get_nodes_in_group(&"lab_signals_frame"):
		(node as LabSignalsFrame).work(2.6)
	for node: Node in get_tree().get_nodes_in_group(LabSignalsDrive.GROUP):
		if (node as LabSignalsDrive).number > 1:
			(node as LabSignalsDrive).run(2.4)
	await get_tree().create_timer(1.6, false).timeout
	if _net != null:
		_net.printed.emit(LabSignalsPrograms.run(card_words), "Printout, \"%s\"" % card_words)
	LabSignalsKit.paint(_ready_lamp, "#7dffa0 g1.6")
	_working = false
	fact("lab_card_run")
