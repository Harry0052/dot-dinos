class_name Pal
extends RefCounted
## Dot Dinos palette: bright and friendly. The four blueprint tokens are SKY,
## GRASS, ORANGE and CREAM; everything else is derived. Text is always dark ink
## on light, or white on a deep colour - checked for contrast.

const SKY := Color("57B7EB")
const GRASS := Color("85CA67")
const ORANGE := Color("FDBA55")
const CREAM := Color("F7F4ED")

const SKY_DEEP := Color("1F6F9E")
const SKY_PALE := Color("D4EEFA")
const GRASS_DEEP := Color("3E7A2E")
const ORANGE_DEEP := Color("C9771A")
const CREAM_DEEP := Color("E9E2D3")
const INK := Color("23303B")
const INK_SOFT := Color("4E5C66")
const PINK := Color("F27FB2")
const WHITE := Color("FFFFFF")


static func ui() -> Dictionary:
	return {
		"bg": CREAM,
		"surface": WHITE,
		"surface_alt": CREAM_DEEP,
		"primary": ORANGE,
		"on_primary": INK,
		"accent": SKY_DEEP,
		"on_accent": WHITE,
		"text": INK,
		"text_dim": INK_SOFT,
		"danger": Color("B5473D"),
		"success": GRASS_DEEP,
		"outline": Color(0, 0, 0, 0.14),
	}
