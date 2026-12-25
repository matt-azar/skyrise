class_name CathedralBibleFront
## Draws the pages of the great Bible that aren't its own words: whose it is, and the title.


static func draw(leaf: LibLeaf) -> void:
	var ink := leaf.book.ink
	match leaf.page:
		0:
			leaf.middle("This Bible belongs to the", 820.0, "garamond_italic", 48, ink)
			leaf.middle("CATHEDRAL OF SAINT MAREN", 910.0, "garamond", 52, ink, 6.0)
			leaf.rule(960.0, 220.0, ink)
			leaf.middle("Please leave it on the lectern.", 1040.0, "garamond_italic", 44, ink)
		1:
			leaf.middle("THE", 420.0, "garamond", 48, ink, 10.0)
			leaf.middle("HOLY BIBLE", 580.0, "garamond", 136, ink, 14.0)
			leaf.middle("containing the", 700.0, "garamond_italic", 44, ink)
			leaf.middle("OLD AND NEW TESTAMENTS", 780.0, "garamond", 56, ink, 6.0)
			leaf.rule(850.0, 300.0, ink)
			leaf.middle("Translated out of the original tongues", 950.0, "garamond_italic", 50, ink)
			leaf.middle("at the command of King James", 1014.0, "garamond_italic", 50, ink)
			leaf.middle("1611", 1540.0, "garamond", 60, ink, 4.0)
			leaf.middle("The text is that of 1769", 1620.0, "garamond_italic", 44, ink)
		2:
			leaf.middle("Words in italics were added by the translators", 1480.0, "garamond_italic", 40, ink)
			leaf.middle("to complete the sense.", 1536.0, "garamond_italic", 40, ink)
			leaf.middle("The sign ¶ begins a new paragraph.", 1610.0, "garamond_italic", 40, ink)
