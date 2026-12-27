class_name CathedralCloisterBed
extends Prop
## A square bed of one herb inside clipped box, with its name on a slate. It is dry until the player
## waters it, and then stands up again.

const ALL := 6
const TITLES := {"rosemary": "Rosemary", "lavender": "Lavender", "lily": "Madonna lily", "marigold": "Marigold", "bedstraw": "Our Lady’s bedstraw", "mantle": "Our Lady’s mantle"}
const SMELL := {
	"rosemary": ["In an old story, Mary dried her blue cloak on a rosemary bush, and its flowers turned blue.", "It smells of pine."],
	"lavender": ["Lavender. It is dried and laid between the vestments to keep moths away.", "It smells sweet and sharp."],
	"lily": ["In paintings, the angel Gabriel often carries a white lily when he comes to Mary.", "It has a strong, sweet smell."],
	"marigold": ["The name means Mary’s gold. People laid the flowers at her statues.", "They smell of pepper."],
	"bedstraw": ["In an old legend, this was the straw in the manger at Bethlehem.", "It smells of honey and hay."],
	"mantle": ["The pleated leaves were thought to look like Mary’s cloak.", "Drops of water stand on the leaves."],
}

@export var herb := "rosemary"
## Which way its path is: 1 for east, -1 for west.
@export var side := 1.0

var watered := false

var _plants: MeshInstance3D
var _ground: MeshInstance3D
var _touch: Interactable
var _smelled := 0


func _ready() -> void:
	add_to_group(&"cathedral_beds")
	remember()
	CathedralCloister.grow(self, "hedge")
	_ground = box(Vector3(0.98, 0.006, 0.98), Vector3(0, 0.073, 0), "#4d3d30 r1")
	_plants = CathedralCloister.grow(self, herb, Transform3D(Basis(Vector3.UP, side * 0.4 + global_position.z), Vector3(0, 0.06, 0)))
	_plants.set_instance_shader_parameter(&"thirst", 1.0)
	# The slate leans at the edge of the bed, facing the path.
	var sign_ := pivot(Vector3(side * 0.67, 0.13, 0.0))
	sign_.rotation = Vector3(0, side * PI / 2.0, 0)
	var slate := BowlingAssembly.new()
	slate.box(Vector3(0.31, 0.1, 0.012), Vector3(0, 0.1, 0.03), "#3d4249 r0.8", Vector3(-24, 0, 0))
	slate.box(Vector3(0.018, 0.2, 0.012), Vector3(0, 0.02, 0.01), "#6b5238 r0.9")
	part(slate.build(), Vector3.ZERO, sign_)
	var name_ := words(TITLES[herb], 0.045 if String(TITLES[herb]).length() < 13 else 0.034, Vector3(0, 0.103, 0.0385), Color("d9dcd6"), "hand", sign_)
	name_.rotation.x = deg_to_rad(-24)
	name_.shaded = true
	name_.visibility_range_end = 9.0
	_touch = handle("", Vector3(1.24, 0.6, 1.24), Vector3(0, 0.3, 0), _used)
	_ask()


func _process(_delta: float) -> void:
	if CathedralCloister.near(self, 4.0):
		_ask()


func _ask() -> void:
	var can := Hands.carried(self)
	var title := String(TITLES[herb])
	var name_ := title if title.begins_with("Our") or title.begins_with("Mad") else title.to_lower()
	_touch.prompt = ("Water " if title.begins_with("Our") else "Water the ") + name_ if can != null and can.id == CathedralCloisterCan.ID and not watered else ("Smell " if title.begins_with("Our") else "Smell the ") + name_


func _used(player: Player) -> void:
	var can := Hands.carried(self)
	if can == null or can.id != CathedralCloisterCan.ID or watered:
		var lines: Array = SMELL[herb]
		Captions.say(self, String(lines[_smelled % lines.size()]) if watered else String(lines[_smelled % lines.size()]) + " The soil is dry.")
		_smelled += 1
		sound("greenhouse_leaves", Vector3.UP * 0.3, -18.0, 1.2)
		return
	if float(can.data.get("water", 0.0)) < 0.1:
		Captions.say(self, "The can is empty. Fill it at the well.")
		return
	can.data["water"] = maxf(float(can.data.water) - 1.0 / CathedralCloisterCan.BEDS, 0.0)
	var body := can.get_child(0) as Node3D
	var tip := can.create_tween()
	tip.tween_property(body, ^"rotation:z", 0.75, 0.35)
	tip.tween_interval(1.0)
	tip.tween_property(body, ^"rotation:z", 0.0, 0.4)
	sound("greenhouse_pour", Vector3.UP * 0.2, -6.0)
	_water(false)
	var beds := get_tree().get_nodes_in_group(&"cathedral_beds")
	var left := beds.filter(func(bed: Node) -> bool: return not (bed as CathedralCloisterBed).watered).size()
	if left == 0:
		Cathedral.keep(self, "garden")
	elif float(can.data.water) < 0.1:
		Captions.say(self, "The can is empty. %d more beds to water." % left)
	else:
		Captions.say(self, "%d more beds to water." % left)
	Hands.of(player).describe()


func _water(at_once: bool) -> void:
	watered = true
	_ground.mesh = Blocks.box_mesh(Vector3(0.98, 0.006, 0.98), "#1f1712 r0.55")
	if at_once:
		_plants.set_instance_shader_parameter(&"thirst", 0.0)
	else:
		create_tween().tween_method(func(t: float) -> void: _plants.set_instance_shader_parameter(&"thirst", t), 1.0, 0.0, 6.0).set_trans(Tween.TRANS_SINE).set_delay(0.8)
	_ask()


func capture() -> Dictionary:
	return {"watered": watered}


func restore(state: Dictionary) -> void:
	if bool(state.get("watered", false)):
		_water(true)
