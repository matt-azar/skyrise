extends Prop
## The words on the change machine.


func _ready() -> void:
	words("CHANGE", 0.12, Vector3(0, 1.495, 0.2745), Color("3a1c08"), "bold")
	words("INSERT BILL FACE UP", 0.013, Vector3(-0.09, 1.215, 0.2665), Color("e8e3d4"), "sign")
	words("QUARTERS ONLY", 0.016, Vector3(0.0, 0.82, 0.2595), Color("e8e3d4"), "sign")
