extends Prop
## The switchman's desk. Its three drawers have one thing each.

const INSIDE: Array[String] = ["A sandwich order for two. The switchman works alone.", "A bag of cord tips, and a cord with no ends.", "A roll of jack labels, all printed SPARE."]


func _ready() -> void:
	for i: int in 3:
		handle("Open the drawer", Vector3(0.38, 0.17, 0.06), Vector3(0.55, 0.15 + i * 0.19, 0.325), func(_player: Player) -> void:
			sound("drawer_open", Vector3(0.55, 0.3, 0.3), -9.0)
			Captions.say(self, INSIDE[i])).name = "Drawer%d" % i
