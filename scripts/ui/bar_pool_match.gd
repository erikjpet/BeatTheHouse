extends RefCounted
## Bar 8-ball. The open table stays open on the break, and any pocket counts.

enum Side { PLAYER, HOUSE }
enum Group { OPEN, SOLIDS, STRIPES, EIGHT }

var enabled := false
var side := Side.PLAYER
var groups: Array[int] = [Group.OPEN, Group.OPEN]
var winner := -1
var on_break := true
var ball_in_hand := false
var note := ""


func reset(active: bool) -> void:
	enabled = active
	side = Side.PLAYER
	groups = [Group.OPEN, Group.OPEN]
	winner = -1
	on_break = true
	ball_in_hand = false
	note = "Break the rack" if active else ""


static func group_of(ball: int) -> int:
	if ball == 8:
		return Group.EIGHT
	if ball <= 0:
		return Group.OPEN
	return Group.SOLIDS if ball < 8 else Group.STRIPES


static func group_name(group: int) -> String:
	return ["Open table", "Solids", "Stripes", "8-ball"][group]


static func cleared(pocketed: PackedByteArray, group: int) -> int:
	var count := 0
	for ball in range(1, pocketed.size()):
		if pocketed[ball] and group_of(ball) == group:
			count += 1
	return count


func target_group(pocketed: PackedByteArray) -> int:
	var group := groups[side]
	if group == Group.OPEN:
		if cleared(pocketed, Group.SOLIDS) + cleared(pocketed, Group.STRIPES) == 14:
			return Group.EIGHT
	elif cleared(pocketed, group) == 7:
		return Group.EIGHT
	return group


func legal_target(ball: int, target: int) -> bool:
	if ball <= 0:
		return false
	return (target == Group.OPEN and (on_break or ball != 8)) or group_of(ball) == target


# Returns whether the 8-ball should be respotted after the break.
func settle(target: int, first_hit: int, pots: Array[int], rails_after_contact: int,
		object_rails: int, scratch: bool) -> bool:
	var object_pots: Array[int] = []
	for ball in pots:
		if ball > 0:
			object_pots.append(ball)
	if on_break:
		on_break = false
		var spot_eight := object_pots.has(8)
		if scratch:
			_foul("Scratch on the break")
		elif first_hit < 1 or (object_pots.is_empty() and object_rails < 4):
			_foul("Soft break")
		elif object_pots.is_empty():
			_pass_turn("Dry break")
		else:
			note = "8-ball spotted · Table open" if spot_eight else "Good break · Table open"
		return spot_eight

	var foul := ""
	if scratch:
		foul = "Scratch"
	elif not legal_target(first_hit, target):
		foul = "No legal first contact"
	elif object_pots.is_empty() and rails_after_contact == 0:
		foul = "No ball reached a cushion"
	if 8 in object_pots:
		var win := target == Group.EIGHT and foul.is_empty()
		winner = side if win else 1 - side
		note = "8-ball pocketed" if win else ("Early 8-ball" if target != Group.EIGHT else foul + " on the 8-ball")
		return false
	if not foul.is_empty():
		_foul(foul)
		return false
	if target == Group.OPEN and not object_pots.is_empty():
		groups[side] = group_of(object_pots[0])
		groups[1 - side] = Group.STRIPES if groups[side] == Group.SOLIDS else Group.SOLIDS
		note = group_name(groups[side]) + " claimed"
		return false
	for ball in object_pots:
		if group_of(ball) == target:
			note = "Keep shooting"
			return false
	_pass_turn("Turn over")
	return false


func _foul(reason: String) -> void:
	_pass_turn(reason)
	ball_in_hand = true


func _pass_turn(reason: String) -> void:
	note = reason
	side = 1 - side
