extends WhiteRoomProp
## Flowers in a vase. They were cut when the room was made, and nobody has
## changed them since. The vase itself is data.

const STEMS := 9
const FRESH: Array[Color] = [Color("f2dcd8"), Color("f4efe2"), Color("e8bfc0")]
const DRY := Color("8a6f4c")
const LINES: Array[String] = [
	"The flowers are fresh. They have no scent.",
	"The flowers have started to droop.",
	"The flowers are dry.",
	"The flowers are dry and most of the petals have dropped.",
]

@export var mouth := 0.3 ## How high the vase is.
@export var tall := 0.3 ## How far the flowers stand above it.

var _flowers: MeshInstance3D


func _ready() -> void:
	middle = Vector3(0, mouth + tall / 2.0, 0)
	_flowers = part(null, Vector3.ZERO)
	handle("Smell the flowers", Vector3(tall, mouth + tall, tall), Vector3(0, (mouth + tall) / 2.0, 0), func(_player: Player) -> void:
		Captions.say(self, LINES[room.age if room != null else 0]))
	_arrange(0)
	live()


func _grow_old(age: int, _instant: bool) -> void:
	_arrange(age)


func _arrange(age: int) -> void:
	# Each ring of petals: how many, how dark, how far open, how long, how curled and how far out.
	const RINGS: Array[Array] = [[7.0, 0.0, 0.78, 1.25, 0.3, 0.16], [6.0, 0.05, 0.42, 1.2, 0.12, 0.12], [4.0, 0.12, 0.12, 1.05, -0.12, 0.07]]
	var share := age / 3.0
	var parts: Array = []
	var green := "#" + Color("5f8a55").lerp(Color("7d6a45"), share).to_html(false) + " r0.7"
	for i: int in STEMS:
		var around := i * 2.4
		var out := Vector3(sin(around), 0, cos(around))
		var lean := (0.12 + 0.1 * (i % 3)) if i > 0 else 0.02
		var high := tall * (1.0 - 0.13 * (i % 3))
		var droop := share * (0.35 + 0.65 * fposmod(i * 0.37, 1.0))
		var path := PackedVector3Array()
		for step: int in 7:
			var up := step / 6.0
			var fall := pow(up, 2.4) * droop
			path.append(Vector3(0, mouth - 0.05 + (up * high) - fall * high * 1.15, 0) + out * (0.02 * up + lean * up * up * tall * 1.6 + fall * tall * 0.38))
		parts.append([Shapes.tube(path, 0.0028, Blocks.material(green), 5), Vector3.ZERO])
		var way := (path[6] - path[5]).normalized()
		var side := way.cross(Vector3.RIGHT if absf(way.x) < 0.8 else Vector3.UP).normalized()
		var place := Transform3D(Basis(side, way, side.cross(way)), path[6])
		if i % 2 == 0:
			var leaf := Transform3D(Basis(Vector3.UP, around) * Basis(Vector3.RIGHT, 0.9 + droop * 1.2), path[3])
			parts.append([WhiteRoomMeshes.petal(0.095, 0.034, 0.1, 0.35, green), leaf])
		if age == WhiteRoom.SLAB and i % 3 != 0:
			continue # Only the stem is left.
		var tint := FRESH[i % 3].lerp(DRY, clampf(share * 0.55 + droop * 0.4, 0.0, 1.0))
		var size := (0.036 + 0.007 * (i % 2)) * (1.0 - share * 0.35)
		parts.append([Shapes.lathe(PackedVector2Array([Vector2(0.003, 0), Vector2(size * 0.26, size * 0.12), Vector2(size * 0.3, size * 0.32), Vector2(0, size * 0.36)]), Blocks.material(green), 10), place])
		# Three rings of petals, the outer ones open and the inner ones still closed over the middle.
		for ring: int in 3:
			var look := PackedFloat32Array(RINGS[ring])
			var hue := "#" + tint.darkened(look[1]).to_html(false) + " r0.85"
			for petal: int in int(look[0]):
				var turn := Basis(Vector3.UP, petal * TAU / look[0] + ring * 0.5) * Basis(Vector3.RIGHT, look[2] + droop * 0.5 + 0.05 * sin(petal * 2.3 + i))
				var foot := Vector3(0, size * (0.16 + 0.06 * ring), 0) + turn * Vector3(0, 0, size * look[5])
				parts.append([WhiteRoomMeshes.petal(size * look[3], size * look[3] * 0.92, 0.2 + 0.06 * ring, look[4] - droop * 0.3, hue), place * Transform3D(turn, foot)])
	for i: int in age * 5: # What has fallen already.
		var tint := FRESH[i % 3].lerp(DRY, 0.3 + share * 0.5)
		var spot := Vector3(sin(i * 2.4) * (0.07 + 0.007 * i), 0.003, cos(i * 2.4) * (0.06 + 0.004 * i))
		parts.append([WhiteRoomMeshes.petal(0.03, 0.026, 0.22, 0.1, "#" + tint.to_html(false) + " r0.9"), Transform3D(Basis(Vector3.UP, i * 1.7) * Basis(Vector3.RIGHT, -PI / 2.0), spot + Vector3(0, 0.003, 0))])
	_flowers.mesh = WhiteRoomMeshes.gather(parts)
	_flowers.visibility_range_end = 0.0
