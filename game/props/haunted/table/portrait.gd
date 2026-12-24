class_name HauntedDinerPortrait
extends Prop
## A family portrait that eats when nobody looks. The nearer the table is to
## ready, the more has happened to its napkin.

@export var work := "obadiah"
@export var title := ""
@export var wide := 0.6
@export var high := 0.75

var stage := 0

var _face: StandardMaterial3D


func _ready() -> void:
	remember()
	_face = StandardMaterial3D.new()
	_face.roughness = 0.5
	var canvas := QuadMesh.new()
	canvas.size = Vector2(wide, high)
	canvas.material = _face
	part(canvas, Vector3(0, 0, 0.012))
	var plate := box(Vector3(0.2, 0.03, 0.006), Vector3(0, -high / 2.0 - 0.05, 0.047), "haunted_brass")
	plate.visibility_range_end = 14.0
	handle("Look at the portrait", Vector3(wide, high, 0.06), Vector3(0, 0, 0.03), func(_by: Player) -> void: _look())
	HauntedHouse.behind_back(self, 4.0, Vector3(0, 0, 0.05), _eat)
	_paint()


func capture() -> Variant:
	return stage


func restore(state: Variant) -> void:
	stage = int(state)
	_paint()


func _eat() -> void:
	var laid := HauntedSupper.laid(self).size()
	var wanted := 2 if HauntedSupper.is_served(self) else 1 if laid >= 2 else 0
	if stage < wanted:
		stage += 1
		_paint()


func _look() -> void:
	Captions.say(self, title + [".", ". There was no napkin before.", ". There is soup on the napkin."][stage])


func _paint() -> void:
	_face.albedo_texture = load("res://art/pictures/haunted/table_%s_%d.jpg" % [work, stage]) as Texture2D
