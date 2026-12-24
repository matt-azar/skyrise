class_name LullOfficeCount
extends Prop
## The count of the house, night by night: tickets sold, and heads. The heads are always one more.


func _ready() -> void:
	var book := LullOffice.page(self, "jazz_office/count", Vector3(0, 0.029, 0))
	book.used.connect(func(_by: Player) -> void:
		fact("jazz_office_ledger")
		Lull.mark(self, "ledger"))
