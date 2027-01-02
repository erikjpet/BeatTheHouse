extends SceneTree

const Wardrobe := preload("res://scripts/ui/character_wardrobe.gd")


func _initialize() -> void:
	var library := ContentLibrary.new()
	library.load()
	var room := PixelSceneCanvas.new()
	var portrait := TalkDock.PortraitModel.new()
	var failures: Array[String] = []
	for character in library.characters:
		var member := CharacterRoster._member_snapshot(character)
		var style := room._character_actor_style(member, {}, false, {})
		portrait.set_speaker({"members": [member]})
		var talking := portrait._visible_style(0.0, 0)
		var identity := str(character.id)
		if style.identity != identity or talking.identity != identity \
				or Wardrobe.resolve(style) != Wardrobe.resolve(talking):
			failures.append("Changed outfit between room and dialogue for " + identity)
		style.faceless = true
		if Wardrobe.resolve(style) != Wardrobe.Cut.SHADOW:
			failures.append("A faceless speaker disclosed an outfit for " + identity)
	room.free()
	portrait.free()
	for identity in Wardrobe.ROSTER:
		if library.character(identity).is_empty():
			failures.append("Unknown wardrobe character " + str(identity))
	var guest := {"role": "patron", "identity": "Nix", "formal": true, "seat_style": "vest"}
	var watching := guest.merged({"pose": "snitch", "accent": Color.RED, "blink": true})
	if Wardrobe.resolve(guest) != Wardrobe.Cut.VEST or Wardrobe.resolve(watching) != Wardrobe.resolve(guest):
		failures.append("A roulette tell replaced the guest's vest")
	if Wardrobe.resolve({"role": "dealer", "uniform_accent": "bar towel"}) != Wardrobe.Cut.APRON:
		failures.append("Bar dice staff lost their work apron")
	for failure in failures:
		push_error(failure)
	quit(0 if failures.is_empty() else 1)
