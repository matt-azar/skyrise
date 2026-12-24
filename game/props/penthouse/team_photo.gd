extends Prop
## The Tower Billiard Club, 1931. Nobody turned up, or nobody shows.


func _ready() -> void:
	var paper := StandardMaterial3D.new()
	paper.albedo_texture = load("res://art/textures/penthouse_games/team_photo.jpg") as Texture2D
	paper.roughness = 0.35
	var quad := QuadMesh.new()
	quad.size = Vector2(0.72, 0.45)
	quad.material = paper
	part(quad, Vector3(0, 0.36, 0.022))
	words("TOWER BILLIARD CLUB     1931", 0.018, Vector3(0, 0.054, 0.0275), Color("f0dcae"), "deco")
	var look := station("Look closer", "[Esc]  Step back", Vector3(0.8, 0.6, 0.06), Vector3(0, 0.33, 0.03), Vector3(0, 0.35, 0.5), Vector3(0, 0.35, 0))
	look.began.connect(func() -> void:
		Captions.say(self, "Eleven chairs, eleven cues, one cup. Everyone must have been told a different day.", 5.0))
