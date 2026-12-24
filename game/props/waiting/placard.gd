extends Prop
## The first thing anybody reads here.


func _ready() -> void:
	for side: float in [1.0, -1.0]:
		var face := pivot(Vector3(0, 1.17, 0))
		face.rotation.y = 0.0 if side > 0.0 else PI
		var lines := ["PLEASE TAKE\nA NUMBER", "The machine is at\nthe end of the line."] if side > 0.0 else ["THANK YOU", "Mind the gap where\nyou were sitting."]
		words(lines[0], 0.062, Vector3(0, 0.055, 0.0135), Color("efe7d0"), "sign", face)
		words(lines[1], 0.036, Vector3(0, -0.065, 0.0135), Color("d9b98a"), "sign_light", face)
		if side > 0.0:
			words("\u2192", 0.09, Vector3(0, -0.135, 0.0135), Color("efe7d0"), "sign", face)
