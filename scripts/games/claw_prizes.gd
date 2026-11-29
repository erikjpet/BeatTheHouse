extends RefCounted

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
	}
]
