extends Prop
## Orchids and air plants on cork, 2 m wide, on an iron frame for a wall. The
## frame comes from data; its back is at z = 0. Everything on it is one mesh.

const CORK := Color("8a6a48")
const NOTES: Array[String] = [
	"Moth orchid. Phalaenopsis amabilis.\nHung here to keep it from the lamps.",
	"Air plant. Tillandsia ionantha.\nNobody hung this one.",
	"Slipper orchid. Paphiopedilum insigne.\nFound the wall by itself.",
	"Bird's-nest fern. Asplenium nidus.\nToo high for the birds.",
	"Ghost fern. Athyrium niponicum.\nWas an orchid until Tuesday.",
	"Moth orchid. Phalaenopsis violacea.\nTurns toward whoever read the last label.",
]
## The slabs: x, y, width, height and what grows there.
const SLABS: Array[Array] = [
	[-0.76, 1.66, 0.3, 0.52, "moth_orchid"], [-0.36, 1.94, 0.24, 0.3, "air_plant"], [0.06, 1.72, 0.32, 0.58, "moth_orchid"], [0.42, 1.98, 0.2, 0.24, "air_plant"],
	[0.76, 1.76, 0.36, 0.42, "birdsnest_fern"], [-0.72, 1.03, 0.36, 0.38, "slipper_orchid"], [-0.33, 1.34, 0.26, 0.5, "moth_orchid"], [-0.24, 0.86, 0.2, 0.22, "air_plant"],
	[0.2, 1.04, 0.32, 0.38, "ghost_fern"], [0.5, 1.4, 0.2, 0.26, "air_plant"], [0.78, 1.1, 0.3, 0.5, "moth_orchid"],
]

static var _made: Dictionary[int, ArrayMesh] = {}

@export var seed := 1

var _read := 0


## Grows what all copies share. See FloorManager._read.
func prepare() -> void:
	var which := posmod(seed, 2)
	if not _made.has(which):
		_made[which] = _hang(which)


func _ready() -> void:
	prepare()
	part(_made[posmod(seed, 2)], Vector3.ZERO)
	_read = seed
	var touch := GreenhouseThirst.new("orchids", "Read a label", func(_player: Player) -> void:
		Captions.say(self, NOTES[posmod(_read, NOTES.size())])
		_read += 1)
	add_child(touch)
	Blocks.add_shape(touch, "Shape", Vector3(2.0, 1.5, 0.3), Vector3(0, 1.42, 0.17))


static func _hang(which: int) -> ArrayMesh:
	var b := GreenhouseFoliage.new(80 + which)
	for i: int in SLABS.size():
		var slab := SLABS[i]
		var mirror := -1.0 if which == 1 else 1.0
		var at := Vector3(float(slab[0]) * mirror, slab[1], 0.055)
		var tall: float = slab[3]
		b.pattern(GreenhouseFoliage.ROUGH, -60)
		var strips := maxi(roundi(float(slab[2]) / 0.05), 4)
		for strip: int in strips: # Bark comes off in long ridges, thickest in the middle.
			var off := (strip + 0.5) / strips * 2.0 - 1.0
			var high := tall * (1.0 - 0.16 * off * off) * b.vary(0.94, 0.07)
			b.block(Transform3D(Basis(Vector3.BACK, b.vary(0, 0.035)) * Basis(Vector3.UP, off * 0.7), at + Vector3(off * float(slab[2]) / 2.0, b.vary(0, 0.018), 0.012 * (1.0 - off * off) + b.vary(0, 0.004))),
					Vector3(float(slab[2]) / strips * 1.3, high, 0.05), 0.015, b.shade(CORK, 0.22))
		var foot := at + Vector3(b.vary(0, 0.03), -tall * 0.1, 0.045)
		b.pattern(GreenhouseFoliage.ROUGH, 260)
		b.blob(foot, Vector3(0.055, 0.04, 0.028), Color("75803e"), 5, 9)
		b.pattern()
		for tuft: int in 26:
			var way := Vector3(b.vary(0, 1), b.vary(0, 0.8), 0.5).normalized()
			b.spine(foot + way * Vector3(0.052, 0.038, 0.026), foot + way * Vector3(0.068, 0.052, 0.04), 0.008, Color("75803e"), Color("a5ac62"))
		b.stem([foot + Vector3(-0.07, 0.012, -0.02), foot + Vector3(0, 0.016, 0.029), foot + Vector3(0.07, 0.01, -0.02)], 0.0014, 0.0014, Color("b0693c"), 3)
		var kind: String = slab[4]
		var size: float = {"moth_orchid": 0.9, "air_plant": 1.15, "slipper_orchid": 1.05, "birdsnest_fern": 0.6, "ghost_fern": 0.6}[kind]
		# Leans out from the wall, as they do on trees.
		var lean := Basis(Vector3.RIGHT, 0.75 if kind != "air_plant" else 1.1) * Basis(Vector3.UP, [0.5, 2.2, 3.4, 1.1][i % 4] if kind != "moth_orchid" else 0.35 * (i % 3) - 0.3)
		b.graft(GreenhousePlants.grow(kind, i + which, 1.0, true), Transform3D(lean.scaled(Vector3.ONE * size), foot + Vector3(0, 0.005, 0.015)))
		b.pattern()
		b.block(Transform3D(Basis(Vector3.RIGHT, -0.12), at + Vector3(0, -tall * 0.4 + 0.02, 0.05)), Vector3(0.062, 0.026, 0.002), 0.0006, Color("1f3d30"))
		b.block(Transform3D(Basis(Vector3.RIGHT, -0.12), at + Vector3(0, -tall * 0.4 + 0.02, 0.0513)), Vector3(0.04, 0.0024, 0.0005), 0.0001, Color("ece6d2"))
	return b.finish(0.38, true)
