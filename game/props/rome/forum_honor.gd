extends Prop
## An empty plinth with Brutus's name on it. "Give him a statue with his ancestors," they
## said, and if the player speaks well enough for him, somebody has.

const BUST := "res://art/models/rome_bust/rome_bust.glb"

var is_filled := false

var _bust: Node3D


func _ready() -> void:
	remember()
	var name_ := BowlingAssembly.new()
	name_.text("M · BRVTVS", 0.045, Vector3(0, 0.68, 0.2175), "#1c1712 r0.6", "serif_bold")
	part(name_.build(), Vector3.ZERO)
	_bust = (load(BUST) as PackedScene).instantiate() as Node3D
	_bust.position.y = 1.05
	add_child(_bust)
	Blocks.light_from_probes(_bust)
	handle("Look at the plinth", Vector3(0.44, 0.5, 0.44), Vector3(0, 1.0, 0), func(_player: Player) -> void:
		Captions.say(self, "“Give him a statue with his ancestors.”" if is_filled else "Reserved for Brutus. They are waiting to hear him speak."))
	_show()
	var rome := Rome.of(self)
	if rome != null:
		rome.news.connect(func(what: StringName, about: Dictionary) -> void:
			if what == &"speech" and about.get("ending", "") == "crowned" and not is_filled:
				rome.when_unseen(self, Vector3(0, 1.3, 0), func() -> void:
					is_filled = true
					_show()))


func capture() -> bool:
	return is_filled


func restore(state: Variant) -> void:
	is_filled = bool(state)
	_show()


func _show() -> void:
	_bust.visible = is_filled
