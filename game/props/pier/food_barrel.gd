extends Prop
## A steel drum for rubbish.

var _use: Interactable
var _look := 0.0


func _ready() -> void:
	var made := BowlingAssembly.new()
	made.text("THANK YOU", 0.05, Vector3(0, 0.455, 0.2535), "#7a3a30 r0.7", "sign")
	made.text("KEEP THE PIER TIDY", 0.022, Vector3(0, 0.41, 0.2535), "#7a3a30 r0.7", "sign_light")
	part(made.build(), Vector3.ZERO)
	_use = handle("", Vector3(0.5, 0.36, 0.5), Vector3(0, 0.96, 0), func(player: Player) -> void:
		var hands := Hands.of(player)
		if hands.item != null:
			hands.discard()
			sound("pier_food_bin", Vector3(0, 0.6, 0), -5.0)
		else:
			Captions.say(self, "Popcorn bags, sticks, and one good shoe.", 3.0))
	_use.prompt = "Look in the barrel"


func _process(delta: float) -> void:
	_look -= delta
	if _look > 0.0:
		return
	_look = 0.25
	var held := Hands.carried(self)
	_use.prompt = "Look in the barrel" if held == null else "Throw away the " + held.title.to_lower()
