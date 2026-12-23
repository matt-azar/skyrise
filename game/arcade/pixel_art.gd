class_name PixelArt
## Turns rows of letters into small pictures, one letter a dot.

const COLORS: Dictionary[String, Color] = {
	"W": Color("f4f1e4"), "w": Color("a9b0c0"), "g": Color("5a6274"), "k": Color("171a26"),
	"Y": Color("ffe16b"), "O": Color("ff9a3c"), "R": Color("ff4d5e"), "r": Color("9c2440"),
	"P": Color("ff6fd0"), "p": Color("8a3fc4"), "V": Color("5638a8"), "B": Color("4aa8ff"),
	"b": Color("2456b8"), "C": Color("5ff2e6"), "G": Color("6bea7a"), "n": Color("8b5a3a"),
	"N": Color("d6a06a"),
}


static func picture(rows: Array) -> Image:
	var result := Image.create_empty(String(rows[0]).length(), rows.size(), false, Image.FORMAT_RGBA8)
	for y: int in rows.size():
		var row: String = rows[y]
		for x: int in row.length():
			if COLORS.has(row[x]):
				result.set_pixel(x, y, COLORS[row[x]])
	return result


static func texture(rows: Array) -> ImageTexture:
	return ImageTexture.create_from_image(picture(rows))


## Completes a picture whose rows give only the left half.
static func mirrored(rows: Array) -> Array:
	return rows.map(func(row: String) -> String: return row + row.reverse())
