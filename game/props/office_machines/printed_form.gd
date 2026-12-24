class_name PrintedForm
extends Document
## A document that can also be taken along, such as to the copier.

signal taken


func use(by: Player) -> void:
	Hands.of(by) # Names the F key, if nothing has been carried yet.
	super(by)
	if player != null:
		hint += "      [F]  Take it along"
		by.hint_changed.emit(hint)


func _station_input(event: InputEvent) -> void:
	if event.is_action_pressed(Hands.USE):
		var by := player
		leave()
		taken.emit()
		Hands.of(by).take(OfficeSheet.of_document(text))
		queue_free()
		return
	super(event)
