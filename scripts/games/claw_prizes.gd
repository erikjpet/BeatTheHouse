extends RefCounted

const ItemIconArt := preload("res://scripts/ui/item_icon_art.gd")

# Stock entries store the index into this table in paid rounds and saves. Append new prizes.
# Ink bounds exclude transparent padding in the original 32 px inventory sprites.
const ALL := [
	{
		"id":"roadside_map", "name":"Roadside Map", "guide":"Loop grip · helps scout the road",
		"start":Vector2i(3,5), "lift":80, "carry":90,
		"texture":preload("res://assets/art/items/roadside_map.png"),
		"sprite_size":Vector2(32, 26), "ink":Rect2(1, 1, 31, 31),
	},
	{
		"id":"cheap_sunglasses", "name":"Cheap Sunglasses", "guide":"Slim case · reduces cheat Heat",
		"start":Vector2i(6,3), "lift":70, "carry":70,
		"texture":preload("res://assets/art/items/cheap_sunglasses.png"),
		"sprite_size":Vector2(32, 26), "ink":Rect2(1, 20, 31, 12),
	},
	{
		"id":"thermos_black_coffee", "name":"Thermos of Black Coffee", "guide":"Heavy tin · sobers you up",
		"start":Vector2i(9,1), "lift":60, "carry":55,
		"texture":preload("res://assets/art/items/thermos_black_coffee.png"),
		"sprite_size":Vector2(23, 36), "ink":Rect2(4, 1, 24, 31),
	},
	{
		"id":"lucky_keychain", "name":"Lucky Keychain", "guide":"Metal loop · softens losses",
		"start":Vector2i(3,2), "lift":84, "carry":80,
		"texture":preload("res://assets/art/items/lucky_keychain.png"),
		"sprite_size":Vector2(28, 26), "ink":Rect2(1, 6, 31, 26),
	},
	{
		"id":"pocket_watch", "name":"Pocket Watch", "guide":"Brass case · tells the exact time",
		"start":Vector2i(5,1), "lift":66, "carry":69,
		"texture":preload("res://assets/art/items/pocket_watch.png"),
		"sprite_size":Vector2(28, 29), "ink":Rect2(1, 1, 30, 30),
	},
	{
		"id":"basic_strategy_card", "name":"Basic Strategy Card", "guide":"Laminated edge · guides blackjack play",
		"start":Vector2i(9,4), "lift":73, "carry":85,
		"texture":preload("res://assets/art/items/basic_strategy_card.png"),
		"sprite_size":Vector2(30, 26), "ink":Rect2(1, 1, 30, 31),
	},
	{
		"id":"lucky_penny", "name":"Lucky Penny", "guide":"Small rim · shields a scratch penalty",
		"start":Vector2i(7,5), "lift":67, "carry":78,
		"texture":preload("res://assets/art/items/lucky_penny.png"),
		"sprite_size":Vector2(23, 22), "ink":Rect2(1, 1, 31, 31),
	},
	{
		"id":"instant_coffee", "name":"Instant Coffee", "guide":"Packet seam · sharpens legal play",
		"start":Vector2i(2,1), "lift":73, "carry":76,
		"texture":preload("res://assets/art/items/instant_coffee.png"),
		"sprite_size":Vector2(26, 30), "ink":Rect2(3, 1, 26, 31),
	},
	{
		"id":"timing_bracelet", "name":"Timing Bracelet", "guide":"Open band · helps time slot nudges",
		"start":Vector2i(6,2), "lift":81, "carry":77,
		"texture":preload("res://assets/art/items/timing_bracelet.png"),
		"sprite_size":Vector2(29, 25), "ink":Rect2(2, 1, 28, 31),
	},
	{
		"id":"return_spring", "name":"Return Spring", "guide":"Coiled wire · strengthens pinball returns",
		"start":Vector2i(9,2), "lift":78, "carry":73,
		"texture":preload("res://assets/art/items/return_spring.png"),
		"sprite_size":Vector2(29, 26), "ink":Rect2(4, 1, 25, 31),
	},
	{
		"id":"odds_notebook", "name":"Odds Notebook", "guide":"Book spine · helps track cards",
		"start":Vector2i(2,3), "lift":74, "carry":78,
		"texture":preload("res://assets/art/items/odds_notebook.png"),
		"sprite_size":Vector2(31, 29), "ink":Rect2(2, 1, 28, 31),
	},
	{
		"id":"foil_sleeve", "name":"Foil Sleeve", "guide":"Folded foil · helps at slots and roulette",
		"start":Vector2i(9,3), "lift":71, "carry":75,
		"texture":preload("res://assets/art/items/foil_sleeve.png"),
		"sprite_size":Vector2(29, 27), "ink":Rect2(2, 1, 29, 31),
	},
	{
		"id":"ledger_pencil", "name":"Ledger Pencil", "guide":"Thin shaft · softens losses",
		"start":Vector2i(4,4), "lift":67, "carry":71,
		"texture":preload("res://assets/art/items/ledger_pencil.png"),
		"sprite_size":Vector2(29, 26), "ink":Rect2(1, 1, 31, 31),
	},
	{
		"id":"cold_quarters", "name":"Cold Quarters", "guide":"Loose change · useful at the pusher",
		"start":Vector2i(9,5), "lift":65, "carry":65,
		"texture":preload("res://assets/art/items/cold_quarters.png"),
		"sprite_size":Vector2(25, 24), "ink":Rect2(1, 2, 31, 30),
	},
	{
		"id":"payment_calendar", "name":"Payment Calendar", "guide":"Card edge · tracks payments",
		"start":Vector2i(1,4), "lift":73, "carry":75,
		"texture":preload("res://assets/art/items/payment_calendar.png"),
		"sprite_size":Vector2(29, 28), "ink":Rect2(1, 1, 30, 30),
	},
	{
		"id":"pickled_olive_jar", "name":"Pickled Olive Jar", "guide":"Heavy glass · grip the lid",
		"start":Vector2i(7,3), "lift":73, "carry":75,
		"texture":preload("res://assets/art/items/flask_of_courage.png"),
		"sprite_size":Vector2(29, 28), "ink":Rect2(1, 1, 30, 30),
	},
	{
		"id":"bag", "name":"Bag", "guide":"Canvas loop · carries travel supplies",
		"start":Vector2i(4,1), "lift":73, "carry":75,
		"texture":preload("res://assets/art/items/bag.png"),
		"sprite_size":Vector2(29, 28), "ink":Rect2(1, 1, 30, 30),
	}
]

# Legacy parcels keep their numeric keys. New themed stock stores the inventory ID
# so changing the order of the item database cannot change a saved prize.
static var special := {}
static var alternate_entries := {}

static func key_for(id: String) -> Variant:
	for i in ALL.size():
		if ALL[i].id == id: return i
	return id

static func prepare(stock: Array, library: ContentLibrary) -> void:
	for parcel: Dictionary in stock:
		var key: Variant = parcel.item
		if key is not String or special.has(key): continue
		var item := library.item(key)
		special[key] = {"id":key, "name":item.display_name, "guide":item.description,
			"lift":74, "carry":77, "sprite_size":Vector2(29,28), "ink":Rect2(1,1,30,30),
			"texture":load(item.asset_path)}

static func entry(key: Variant) -> Dictionary:
	var original: Dictionary = special[key] if key is String else ALL[int(key)]
	if not ItemIconArt.enabled:
		return original
	if not alternate_entries.has(key):
		var normal: Texture2D = original.texture
		var path := ItemIconArt.path(normal.resource_path, str(original.id))
		var prize := original
		if path != normal.resource_path:
			prize = original.duplicate()
			var texture := load(path) as Texture2D
			prize.texture = texture
			var image := texture.get_image()
			if image != null and not image.is_empty():
				var bounds := image.get_used_rect()
				if bounds.has_area():
					prize.draw_ink = Rect2(bounds)
		alternate_entries[key] = prize
	return alternate_entries[key]
