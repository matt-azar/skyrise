extends GreenhouseToolPlace
## An enamel tub of sifted soil with a scoop standing in it. A scoop that comes
## back is filled again first, and put away after that.


func _ready() -> void:
	var label := words("SOIL, SIFTED", 0.019, Vector3(0, 0.16, 0.2215), Color("ece6d2"), "serif_bold")
	label.rotation.x = 0.087
	label.shaded = true
	keep(GreenhouseScoop.make(GreenhouseScoop.HOLDS, false), Transform3D(Basis.from_euler(Vector3(-1.05, 0.7, 0)), Vector3(0.03, 0.55, -0.02)), Vector3(0.5, 0.26, 0.5), Vector3(0, 0.62, 0))


func _use(player: Player) -> void:
	if _can_fill():
		GreenhouseScoop.fill(Hands.carried(self), GreenhouseScoop.HOLDS, false)
		Hands.of(player).describe()
		sound("greenhouse_soil", Vector3(0, 0.5, 0), -6.0)
		_update()
		return
	super(player)


func _update() -> void:
	super()
	if _can_fill():
		_spot.enabled = true
		_spot.prompt = "Fill the scoop"
	elif tool != null and not Hands.has(self, _id):
		_spot.prompt = "Take a scoop of soil"


func _can_fill() -> bool:
	var held := Hands.carried(self)
	return held != null and held.id == _id and int(held.data.soil) < GreenhouseScoop.HOLDS
