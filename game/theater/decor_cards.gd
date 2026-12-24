class_name DecorCards
extends DecorWall
## The four lobby cards of a film, in one frame.

const TITLES: Dictionary[String, String] = {
	"moon": "A Trip to the Moon, 1902", "usher": "The Fall of the House of Usher, 1928", "haunted_house": "The Haunted House, 1908",
	"skyscrapers": "The Skyscrapers of New York, 1906", "subway": "Interior New York Subway, 1905", "manhatta": "Manhatta, 1921",
	"bat_whispers": "The Bat Whispers, 1930",
}
const CARD := Vector2(0.356, 0.278) # Eleven inches by fourteen.
const GAP := 0.028

@export var film := "moon"
## Two for a square, four for a row, one for a column.
@export_range(1, 4) var across := 2
@export var height := 1.6


func _ready() -> void:
	var down := ceili(4.0 / across)
	var full := Vector2(across, down) * CARD + Vector2(across + 1, down + 1) * GAP
	var parts := pivot(Vector3.ZERO)
	var middle := Vector3(0, height, 0)
	DecorParts.frame(self, parts, middle, full, 0.045)
	box(Vector3(full.x, full.y, 0.012), middle + Vector3(0, 0, 0.012), "#3a0c10 r0.9", parts)
	DecorParts.lamp(self, parts, middle + Vector3(0, full.y / 2.0 + 0.045, 0), full.x * 0.45)
	DecorParts.plate(self, parts, middle + Vector3(0, -full.y / 2.0 - 0.09, 0), TITLES.get(film, film), Vector2(0.34, 0.04))
	DecorParts.merge(parts)
	for i: int in 4:
		var at := middle + Vector3((i % across - (across - 1) / 2.0) * (CARD.x + GAP), ((down - 1) / 2.0 - i / across) * (CARD.y + GAP), 0.021)
		items.append({"at": at, "size": CARD, "part": Rect2(Vector2(i % 2, i / 2) * 0.5, Vector2(0.5, 0.5))})
	part(DecorParts.pictures(items, DecorParts.paper("cards_" + film, 0.4)), Vector3.ZERO)
	make_viewer("Look at the lobby cards")
	Blocks.light_from_probes(self)
