class_name SecurityMug
extends BreakMug
## A guard's mug. It also takes tea.

var is_tea := false


func pour_tea() -> void:
	pour()
	is_tea = true
	_show()


func pour(amount := 1.0) -> void:
	is_tea = false
	super(amount)


func _show() -> void:
	super()
	if is_tea and coffee > 0.01:
		title = "Mug of tea"
		(_drink.mesh as CylinderMesh).material = Blocks.material("#7a3a10 r0.08")
	elif coffee <= 0.0:
		is_tea = false
