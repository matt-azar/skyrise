extends GreenhouseBed
## The potting bench: four clay pots and a heap of soil to fill them from.

const TOP := 0.9


func _ready() -> void:
	var earth := Shapes.lathe(PackedVector2Array([Vector2(0.0725, -0.004), Vector2(0.05, 0.002), Vector2(0.0001, 0.005)]), null, 20)
	words("PEAT & SAND", 0.022, Vector3(0.42, 0.345, 0.1155), Color("ece6d2"), "serif_bold").shaded = true
	for i: int in 4:
		add_plot(Vector3(-0.68 + i * 0.29, TOP + 0.142, 0.08), earth, Vector3(0.2, 0.36, 0.2))
	handle("Crumble the soil", Vector3(0.36, 0.16, 0.34), Vector3(0.62, TOP + 0.08, 0.04), func(_player: Player) -> void:
		sound("greenhouse_soil", Vector3(0.62, TOP, 0.04), -8.0)
		Captions.say(self, "Cool, black and just damp enough. Somebody sifted it."))
	begin()


func has_heap() -> bool:
	return true
