class_name MobyShipBoat
## The Pequod's whaleboats. The bow is toward -Z, +X is starboard and y = 0 is the water.
## `make()` gives one for use, with every part by name:
##   Hull, Line, TubLarge, TubSmall, Harpoon1, Harpoon2, Lance1, Lance2, Mast, Keg,
##   Piggin, Compass, SteeringOar and Oar1 to Oar5, counted from the bow.
## Each part turns about where it is held. An oar lies along its own +X, blade
## outward, with its origin in the thole pins. `still()` is one mesh for hanging up.
## tools/assets/moby_ship_boats.py builds both.

const LONG := 7.2
const WIDE := 1.56
const MODEL := "res://art/models/moby_ship/boat.glb"
const STILL := "res://art/models/moby_ship/boat_still.glb"
## The top of each thwart from the bow aft: harpooneer, bow, midship, tub, after. Oarsmen face aft.
const THWARTS: Array[Vector3] = [
	Vector3(0, 0.22, -2.0), Vector3(0, 0.22, -1.2), Vector3(0, 0.22, -0.4), Vector3(0, 0.22, 0.4), Vector3(0, 0.22, 1.2),
]
## Which side each oar goes over: 1 is starboard.
const SIDES: Array[int] = [1, -1, 1, -1, 1]
const BOW_STAND := Vector3(0, -0.06, -2.2) ## Where the harpooneer stands, thigh in the clumsy cleat.
const STERN_STAND := Vector3(0, 0.18, 2.1) ## Where the headsman steers from.
const CHOCK := Vector3(0, 0.80, -3.52) ## Where the line leaves the bow.
const LOGGERHEAD := Vector3(0.2, 0.62, 2.78)


## A boat whose parts can be moved. With `rowing` the oars are out, or else stowed along the thwarts.
static func make(rowing := false) -> Node3D:
	var boat := (load(MODEL) as PackedScene).instantiate() as Node3D
	boat.name = "Whaleboat"
	for node: Node in boat.find_children("*", "MeshInstance3D", true, false):
		(node as MeshInstance3D).gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	for i: int in 5:
		var oar := boat.get_node("Oar%d" % (i + 1)) as Node3D
		if rowing:
			oar.rotation = Vector3(0, 0.0 if SIDES[i] > 0 else PI, -0.12)
		else:
			oar.position = Vector3(-0.30 + 0.075 * i, 0.255 + 0.03 * (i % 2), -1.15 + 0.06 * i)
			oar.rotation = Vector3(0, -PI / 2.0, 0)
	var sweep := boat.get_node(^"SteeringOar") as Node3D
	if rowing:
		sweep.rotation = Vector3(0, -PI / 2.0, -0.2)
	else:
		sweep.position = Vector3(0.14, 0.36, -1.35)
		sweep.rotation = Vector3(0, -PI / 2.0, 0)
	return boat


## The whole boat as one mesh, stowed.
static func still() -> MeshInstance3D:
	var scene := (load(STILL) as PackedScene).instantiate()
	var boat := scene.get_node(^"Boat") as MeshInstance3D
	boat.owner = null
	scene.remove_child(boat)
	scene.free()
	boat.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	return boat
