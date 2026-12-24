class_name MobyCabinChartSheet
extends Control
## Everything put on Ahab's chart by hand: pricks, pencil lines, and the scrap of
## paper that holds the open log-book's entry. The printed chart is a picture
## under it, drawn by tools/assets/moby_cabin_chart.py with the same projection.

const PIXELS := Vector2(2048, 1109)
const PICTURE := Vector2(3072, 1664)
const MARGIN := 72.0
const LEFT := 20.0 ## Longitude of the chart's left edge.
const NORTH := 72.0

const PENCIL := Color("2b2622")
const RED := Color("8a2a1e") ## The captain's own pricks.
const SLIP := Rect2(70, 884, 890, 174)

var sightings: Array = []
var months: Array = []
var pricked := 0
## The month looked at, from 1 to 12, or 0 for all of them.
var month := 0
var lines: Array[PackedVector2Array] = []
var cursor := Vector2(-1, -1)
var crossing := Vector2(-1, -1)
var passage: PackedVector2Array = []
var walked := 0.0 ## How far along the passage the dividers have come, 0 to 1.
var note := ""


## Where a place is on the sheet.
static func at(lon: float, lat: float) -> Vector2:
	var across := (PICTURE.x - 2.0 * MARGIN) / TAU
	var x := MARGIN + deg_to_rad(fposmod(lon - LEFT, 360.0)) * across
	var y := MARGIN + (_northing(NORTH) - _northing(lat)) * across
	return Vector2(x, y) / PICTURE * PIXELS


## The longitude and latitude under a point of the sheet.
static func place(point: Vector2) -> Vector2:
	var across := (PICTURE.x - 2.0 * MARGIN) / TAU
	var on := point / PIXELS * PICTURE
	var lon := LEFT + rad_to_deg((on.x - MARGIN) / across)
	var lat := rad_to_deg(2.0 * atan(exp(_northing(NORTH) - (on.y - MARGIN) / across)) - PI / 2.0)
	return Vector2(wrapf(lon, -180.0, 180.0), lat)


static func in_words(where: Vector2) -> String:
	var north := roundi(absf(where.y))
	return "%d°%s, %d° %s" % [north, "" if north == 0 else " N" if where.y > 0.0 else " S", roundi(absf(where.x)), "E" if where.x >= 0.0 else "W"]


static func _northing(lat: float) -> float:
	return log(tan(PI / 4.0 + deg_to_rad(lat) / 2.0))


func pin(index: int) -> Vector2:
	return at(float(sightings[index].lon), float(sightings[index].lat))


## True if a sighting falls in the month looked at or one beside it.
func in_season(index: int) -> bool:
	if month == 0:
		return true
	var away := absi(int(sightings[index].month) - month)
	return mini(away, 12 - away) <= 1


func _draw() -> void:
	var hand := Lettering.font("hand")
	if cursor.x >= 0.0:
		var inner := Rect2(Vector2.ONE * MARGIN / PICTURE.x * PIXELS.x, PIXELS - Vector2.ONE * 2.0 * MARGIN / PICTURE.x * PIXELS.x)
		var faint := Color(PENCIL, 0.45)
		draw_line(Vector2(cursor.x, inner.position.y), Vector2(cursor.x, inner.end.y), faint, 1.5)
		draw_line(Vector2(inner.position.x, cursor.y), Vector2(inner.end.x, cursor.y), faint, 1.5)
		var words := in_words(place(cursor))
		var wide := hand.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 38).x
		var corner := cursor + Vector2(18, -18)
		if corner.x + wide > inner.end.x:
			corner.x = cursor.x - 18 - wide
		draw_rect(Rect2(corner + Vector2(-8, -34), Vector2(wide + 16, 44)), Color("d9c9a0", 0.85))
		draw_string(hand, corner, words, HORIZONTAL_ALIGNMENT_LEFT, -1, 38, PENCIL)
	for line: PackedVector2Array in lines:
		draw_polyline(line, Color(PENCIL, 0.8), 3.0, true)
	for i: int in mini(pricked, sightings.size()):
		var spot := pin(i)
		var dark := 1.0 if in_season(i) else 0.16
		draw_circle(spot, 9.0, Color(RED, 0.25 * dark), true, -1.0, true)
		draw_arc(spot, 10.0, 0.0, TAU, 24, Color(RED, 0.9 * dark), 2.5, true)
		draw_circle(spot, 3.6, Color(0.08, 0.05, 0.04, dark), true, -1.0, true)
		var below := i % 2 == 0
		draw_string(hand, spot + Vector2(-26, 42 if below else -18), sightings[i].short, HORIZONTAL_ALIGNMENT_LEFT, -1, 34, Color(RED, dark))
	if walked > 0.0 and passage.size() > 1:
		_draw_passage()
	if crossing.x >= 0.0:
		draw_arc(crossing, 24.0, 0.3, TAU + 0.1, 32, RED, 3.5, true)
		draw_arc(crossing, 28.0, 2.0, TAU + 1.4, 32, Color(RED, 0.6), 2.0, true)
	if not note.is_empty():
		_draw_slip(hand)


func _draw_passage() -> void:
	var left := _length(passage) * walked
	for i: int in passage.size() - 1:
		var from := passage[i]
		var to := passage[i + 1]
		var long := from.distance_to(to)
		var way := (to - from) / long
		var along := 0.0
		while along < minf(long, left):
			draw_line(from + way * along, from + way * minf(along + 9.0, minf(long, left)), Color(RED, 0.85), 3.0, true)
			along += 16.0
		left -= long
		if left <= 0.0:
			return


static func _length(path: PackedVector2Array) -> float:
	var total := 0.0
	for i: int in path.size() - 1:
		total += path[i].distance_to(path[i + 1])
	return total


## Where the dividers stand on the passage.
func walker() -> Vector2:
	var left := _length(passage) * walked
	for i: int in passage.size() - 1:
		var long := passage[i].distance_to(passage[i + 1])
		if left <= long:
			return passage[i].lerp(passage[i + 1], left / long)
		left -= long
	return passage[-1]


func _draw_slip(hand: Font) -> void:
	draw_set_transform(SLIP.position, -0.012)
	draw_rect(Rect2(Vector2(5, 7), SLIP.size), Color(0.1, 0.07, 0.04, 0.35))
	draw_rect(Rect2(Vector2.ZERO, SLIP.size), Color("e9dfc4"))
	for k: int in 3:
		draw_line(Vector2(14, 62 + 44 * k), Vector2(SLIP.size.x - 14, 62 + 44 * k), Color(0.35, 0.42, 0.5, 0.28), 1.5)
	draw_multiline_string(hand, Vector2(20, 48), note, HORIZONTAL_ALIGNMENT_LEFT, SLIP.size.x - 40, 38, 3, Color("26201c"))
	if month > 0:
		for i: int in 12:
			var here := i + 1 == month
			draw_string(hand, Vector2(24 + i * 71, 150), String(months[i]).left(3), HORIZONTAL_ALIGNMENT_LEFT, -1, 37 if here else 27, RED if here else Color(PENCIL, 0.55))
	draw_set_transform(Vector2.ZERO)
