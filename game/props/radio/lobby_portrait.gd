extends Prop
## One of the hosts, in their frame. The picture lamp over Del's is the only
## one still lit.

@export_multiline var says := ""
@export var prompt := "Look at the nameplate"
@export var plate := ""
@export var shining := false


func _ready() -> void:
	handle(prompt, Vector3(0.66, 0.98, 0.1), Vector3(0, 0.5, 0.05), func(_player: Player) -> void: Captions.say(self, says, 5.0))
	words(plate, 0.02, Vector3(0, -0.053, 0.0145), Color("2a1810"), "sign")
	if shining:
		rounded(Vector3(0.26, 0.012, 0.03), 0.005, Vector3(0, 1.052, 0.142), "#ffd9a0 r0.4 g2.4")
		lamp(Vector3(0, 0.98, 0.32), Color("ffc888"), 0.75, 2.6)
