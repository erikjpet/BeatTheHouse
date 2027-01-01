extends RefCounted

const CheatSfx := preload("res://scripts/ui/audio/cheat_sfx.gd")
const COIN_RING_SECONDS := 0.30


# Select the formula once per sound or prewarm chunk. Every sampler
# accepts elapsed seconds, the sample index and the cue duration.
static func event_sampler(event_id: String) -> Callable:
	if CheatSfx.SECONDS.has(event_id):
		return func(t: float, frame: int, seconds: float) -> float:
			return CheatSfx.sample(event_id, t, frame, seconds)
	match event_id:
		"crt_move":
			return func(t: float, _frame: int, seconds: float) -> float:
				return _sample_crt_move(t, seconds)
		"crt_select":
			return func(t: float, _frame: int, seconds: float) -> float:
				return _sample_crt_select(t, seconds)
		"button", "button_pinball":
			return _sample_button
		"button_buffalo":
			return _sample_buffalo_button
		"button_digital":
			return _sample_digital_button
		"drink_consumed":
			return _sample_drink_consumed
		"phone_call":
			return _sample_phone_call
		"phone_out_of_service":
			return _sample_phone_out_of_service
		"heat_gain":
			return _sample_heat_gain
		"coin_pusher_motor":
			return _sample_coin_pusher_motor
		"coin_pusher_coin_metal":
			return _sample_coin_pusher_impact.bind(false)
		"coin_pusher_coin_stack":
			return _sample_coin_pusher_impact.bind(true)
		"coin_pusher_slide":
			return _sample_coin_pusher_slide
		"coin_pusher_fall":
			return _sample_coin_pusher_fall
		"coin_pusher_topple":
			return _sample_coin_pusher_topple
		"coin_pusher_ledge_tip":
			return _sample_coin_pusher_ledge_tip
		"coin_pusher_tray":
			return _sample_coin_pusher_tray
		"coin_pusher_gutter":
			return _sample_coin_pusher_gutter
		"coin_pusher_shake", "coin_pusher_tell_rock":
			return _sample_coin_pusher_shake
		"coin_pusher_chirp":
			return _sample_coin_pusher_chirp
		"coin_pusher_alarm":
			return _sample_coin_pusher_alarm
		"scratch_paper_foley_loop":
			return _sample_scratch_paper_foley_loop
		"scratch_box_pop":
			return _sample_scratch_box_pop
		"lever":
			return _sample_lever
		"lever_buffalo":
			return func(t: float, frame: int, seconds: float) -> float:
				return _sample_lever(t, frame, seconds) * 0.55 + _sample_buffalo_reel_stop(t, frame, seconds) * 0.55
		"lever_digital":
			return func(t: float, frame: int, seconds: float) -> float:
				return _sample_digital_button(t, frame, seconds) * 0.70 + _sample_bonus_start_digital(t, frame, seconds) * 0.35
		"nudge", "nudge_pinball":
			return _sample_nudge
		"nudge_buffalo":
			return func(t: float, frame: int, seconds: float) -> float:
				return _sample_nudge(t, frame, seconds) * 0.45 + _sample_buffalo_reel_stop(t, frame, seconds) * 0.80
		"nudge_digital":
			return _sample_digital_glitch
		"reel_loop", "reel_loop_pinball":
			return _sample_reel_loop
		"reel_loop_buffalo":
			return _sample_buffalo_reel_loop
		"reel_loop_digital":
			return _sample_digital_reel_loop
		"reel_stop", "reel_stop_pinball":
			return _sample_reel_stop
		"reel_stop_buffalo":
			return _sample_buffalo_reel_stop
		"reel_stop_digital":
			return _sample_digital_reel_stop
		"gold_coin_tease":
			return _sample_gold_coin_tease
		"double_gold_coin_tease":
			return _sample_double_gold_coin_tease
		"bonus_start", "bonus_start_pinball":
			return _sample_bonus_start
		"bonus_start_buffalo":
			return _sample_bonus_start_buffalo
		"bonus_start_digital":
			return _sample_bonus_start_digital
		"bumper":
			return _sample_bumper
		"pinball_money_ding":
			return _sample_pinball_money_ding
		"bonus_step_buffalo":
			return _sample_bonus_step_buffalo
		"bonus_step_digital":
			return _sample_bonus_step_digital
		"jackpot_hit":
			return _sample_jackpot_hit
		"jackpot_hit_buffalo":
			return func(t: float, frame: int, seconds: float) -> float:
				return _sample_bonus_start_buffalo(t, frame, seconds) * 0.55 + _sample_coin_cascade(t, frame, seconds, 5) * 0.50
		"jackpot_hit_digital":
			return func(t: float, frame: int, seconds: float) -> float:
				return _sample_jackpot_hit(t, frame, seconds) * 0.45 + _sample_bonus_step_digital(t, frame, seconds) * 0.85
		"payout":
			return _sample_coin_cascade.bind(7)
		"payout_digital":
			return func(t: float, frame: int, seconds: float) -> float:
				return _sample_coin_cascade(t, frame, seconds, 5) * 0.65 + _sample_bonus_step_digital(t, frame, seconds) * 0.45
		"bonus_total":
			return _sample_bonus_total
		"bonus_total_buffalo":
			return func(t: float, frame: int, seconds: float) -> float:
				return _sample_bonus_start_buffalo(t, frame, seconds) * 0.42 + _sample_coin_cascade(t, frame, seconds, 10) * 0.68
		"bonus_total_digital":
			return func(t: float, frame: int, seconds: float) -> float:
				return _sample_bonus_total(t, frame, seconds) * 0.45 + _sample_bonus_start_digital(t, frame, seconds) * 0.85
		"jackpot":
			return _sample_jackpot
		"jackpot_buffalo":
			return func(t: float, frame: int, seconds: float) -> float:
				return _sample_bonus_start_buffalo(t, frame, seconds) * 0.54 + _sample_jackpot(t, frame, seconds) * 0.62
		"jackpot_digital":
			return func(t: float, frame: int, seconds: float) -> float:
				return _sample_jackpot(t, frame, seconds) * 0.42 + _sample_bonus_start_digital(t, frame, seconds) * 0.95
		"lose":
			return _sample_lose
		"pull_tab_click":
			return _sample_pull_tab_click
		"pull_tab_thump":
			return _sample_pull_tab_thump
		"paper_peek":
			return _sample_paper_peek
		"paper_peel":
			return _sample_paper_peel
		"blackjack_card":
			return _sample_blackjack_card
		"blackjack_chip":
			return _sample_blackjack_chip
		"blackjack_felt":
			return _sample_blackjack_felt
		"blackjack_payout":
			return _sample_blackjack_payout
		"blackjack_bust":
			return _sample_blackjack_bust
		"blackjack_peek":
			return _sample_blackjack_peek
		"blackjack_count":
			return _sample_blackjack_count
		"blackjack_distraction":
			return _sample_blackjack_distraction
		"video_poker_button":
			return func(t: float, frame: int, seconds: float) -> float:
				return _sample_button(t, frame, seconds) * 0.72 + _sample_rounded_cabinet_click(t, frame, seconds) * 0.35
		"video_poker_deal":
			return func(t: float, frame: int, seconds: float) -> float:
				return _sample_blackjack_card(t, frame, seconds) * 0.70 + _sample_blackjack_card(t - 0.090, frame + 31, maxf(0.01, seconds - 0.090)) * 0.50 + _sample_rounded_cabinet_click(t, frame, seconds) * 0.35
		"video_poker_hold":
			return _sample_rounded_cabinet_click
		"video_poker_draw":
			return func(t: float, frame: int, seconds: float) -> float:
				return _sample_blackjack_card(t, frame, seconds) * 0.60 + _sample_blackjack_card(t - 0.105, frame + 37, maxf(0.01, seconds - 0.105)) * 0.52 + _sample_blackjack_card(t - 0.220, frame + 71, maxf(0.01, seconds - 0.220)) * 0.44 + _sample_rounded_cabinet_click(t, frame, seconds) * 0.22
		"video_poker_cheat":
			return func(t: float, frame: int, seconds: float) -> float:
				return _sample_bonus_start_digital(t, frame, seconds) * 0.38 + _sample_blackjack_peek(t, frame, seconds) * 0.65
		"video_poker_cheat_beat":
			return func(t: float, frame: int, seconds: float) -> float:
				return _sample_bonus_step_digital(t, frame, seconds) * 0.45 + _sample_rounded_cabinet_click(t, frame, seconds) * 0.55
		"video_poker_double":
			return func(t: float, frame: int, seconds: float) -> float:
				return _sample_gold_coin_tease(t, frame, seconds) * 0.42 + _sample_rounded_cabinet_click(t, frame, seconds) * 0.45
		"video_poker_win":
			return func(t: float, frame: int, seconds: float) -> float:
				return _sample_coin_cascade(t, frame, seconds, 7) * 0.60 + _sample_bonus_total(t, frame, seconds) * 0.35
		"roulette_chip_select":
			return _sample_roulette_chip_select
		"roulette_chip_place":
			return _sample_roulette_chip_place
		"roulette_chip_lift":
			return _sample_roulette_chip_lift
		"roulette_chip_stack":
			return _sample_roulette_chip_stack
		"roulette_chip_sweep", "roulette_felt_sweep":
			return _sample_roulette_chip_sweep
		"roulette_rotor_launch":
			return _sample_roulette_rotor_launch
		"roulette_ball_loop":
			return _sample_roulette_ball_loop
		"roulette_ball_rim_tick":
			return _sample_roulette_ball_rim_tick
		"roulette_ball_roll":
			return _sample_roulette_ball_roll
		"roulette_ball_drop":
			return _sample_roulette_ball_drop
		"roulette_ball_scatter":
			return _sample_roulette_ball_scatter
		"roulette_ball_bounce":
			return _sample_roulette_ball_bounce
		"roulette_ball_pocket":
			return _sample_roulette_ball_pocket
		"roulette_dolly_tap":
			return _sample_roulette_dolly_tap
		"roulette_payout":
			return _sample_roulette_payout
		_:
			return func(_t: float, _frame: int, _seconds: float) -> float:
				return 0.0


static func _sample_crt_move(t: float, seconds: float) -> float:
	return _crt_console_note(t, 880.0, 0.039, 0.20, 9.0) \
		+ _crt_console_note(t - 0.043, 1318.510228, seconds - 0.043, 0.18, 9.0)


static func _sample_crt_select(t: float, seconds: float) -> float:
	return _crt_console_note(t, 880.0, 0.085, 0.20, 4.5) \
		+ _crt_console_note(t - 0.090, 1046.502261, 0.085, 0.19, 4.5) \
		+ _crt_console_note(t - 0.180, 1318.510228, seconds - 0.180, 0.18, 4.5)


static func _crt_console_note(local: float, frequency: float, seconds: float, strength: float, decay: float) -> float:
	if local < 0.0 or local >= seconds or seconds <= 0.0:
		return 0.0
	var phase := TAU * frequency * local
	var pulse := (sin(phase) + sin(phase * 3.0) * 0.20 + sin(phase * 5.0) * 0.06) / 1.26
	var envelope := _decay_env(local, seconds, 0.002, minf(0.055, seconds * 0.40))
	return pulse * envelope * exp(-local * decay) * strength


static func _sample_button(t: float, frame: int, seconds: float) -> float:
	var press := _cabinet_button_click(t, frame, 3, 0.92)
	var return_tick := _cabinet_button_click(t - 0.052, frame + 17, 19, 0.38)
	return (press + return_tick) * _decay_env(t, seconds, 0.001, 0.070)


static func _sample_drink_consumed(t: float, frame: int, seconds: float) -> float:
	var glass_lift := _glass_tick(t, frame, 1709, 0.60)
	var sip_window := _pulse_window(t, 0.055, 0.270)
	var liquid := (_soft_noise(frame, 1711, 3) - _soft_noise(frame, 1721, 17)) * 0.075 * _pulse_train(t, 18.0, 0.70) * sip_window
	var pour := _warm_tone(t, lerpf(260.0, 122.0, clampf(t / 0.30, 0.0, 1.0)), 0.28) * 0.030 * sip_window
	var bubbles := _rounded_bell(t, 520.0 + 70.0 * sin(TAU * 4.7 * t), 0.09, 0.008) * 0.040 * _pulse_train(t, 13.0, 0.22) * sip_window
	var swallow_t := t - 0.270
	var swallow := 0.0
	if swallow_t >= 0.0:
		var swallow_progress := clampf(swallow_t / 0.24, 0.0, 1.0)
		var swallow_frequency := lerpf(175.0, 82.0, swallow_progress)
		var swallow_env := _decay_env(swallow_t, 0.25, 0.018, 0.13)
		swallow = (_warm_tone(swallow_t, swallow_frequency, 0.40) * 0.15 + _soft_noise(frame, 1913, 19) * 0.020) * swallow_env
	var settle := _glass_tick(t - 0.455, frame + 29, 1741, 0.45)
	return glass_lift + liquid + pour + bubbles + swallow + settle


static func _sample_phone_call(t: float, frame: int, seconds: float) -> float:
	var dial_click := 0.0
	if t <= 0.040:
		var click_env := 1.0 - clampf(t / 0.040, 0.0, 1.0)
		dial_click = (sin(TAU * 880.0 * t) * 0.060 + _noise(frame, 6029) * 0.035) * click_env
	var ring_one := _telephone_ring_segment(t, frame, 0.025, 0.315)
	var ring_two := _telephone_ring_segment(t, frame + 2300, 0.425, 0.315)
	var line_hiss := _noise(frame, 6043) * 0.004 * _pulse_window(t, 0.04, seconds - 0.04)
	var cradle_tail_t := t - 0.96
	var cradle := 0.0
	if cradle_tail_t >= 0.0 and cradle_tail_t <= 0.12:
		var cradle_env := 1.0 - clampf(cradle_tail_t / 0.12, 0.0, 1.0)
		cradle = (sin(TAU * 135.0 * cradle_tail_t) * 0.060 + _noise(frame, 6053) * 0.012) * cradle_env
	return dial_click + ring_one + ring_two + line_hiss + cradle


static func _sample_phone_out_of_service(t: float, frame: int, seconds: float) -> float:
	var dial_click := 0.0
	if t <= 0.040:
		var click_env := 1.0 - clampf(t / 0.040, 0.0, 1.0)
		dial_click = (sin(TAU * 880.0 * t) * 0.060 + _noise(frame, 6101) * 0.035) * click_env
	var ring_one := _telephone_ring_segment(t, frame, 0.025, 0.315)
	var ring_two := _telephone_ring_segment(t, frame + 2300, 0.425, 0.315)
	var line_hiss := _noise(frame, 6113) * 0.004 * _pulse_window(t, 0.04, 0.76)
	var disconnect_local := t - 0.775
	var disconnect_click := 0.0
	if disconnect_local >= 0.0 and disconnect_local <= 0.055:
		var click_decay := 1.0 - clampf(disconnect_local / 0.055, 0.0, 1.0)
		disconnect_click = (_noise(frame, 6121) * 0.050 + sin(TAU * 165.0 * disconnect_local) * 0.045) * click_decay
	var service_tone := _telephone_out_of_service_tone(t - 0.840, frame)
	return dial_click + ring_one + ring_two + line_hiss + disconnect_click + service_tone


static func _telephone_out_of_service_tone(local: float, frame: int) -> float:
	if local < 0.0:
		return 0.0
	var tone_duration := 0.245
	var gap_duration := 0.035
	var segment_duration := tone_duration + gap_duration
	var tone_index := int(floor(local / segment_duration))
	if tone_index < 0 or tone_index >= 3:
		return 0.0
	var tone_local := local - float(tone_index) * segment_duration
	if tone_local < 0.0 or tone_local > tone_duration:
		return 0.0
	var frequencies := [950.0, 1400.0, 1800.0]
	var frequency := float(frequencies[tone_index])
	var attack := clampf(tone_local / 0.012, 0.0, 1.0)
	var release := clampf((tone_duration - tone_local) / 0.025, 0.0, 1.0)
	var envelope := minf(attack, release)
	var fundamental := sin(TAU * frequency * tone_local)
	var telephone_grit := sin(TAU * frequency * 0.5 * tone_local + 0.23) * 0.11 + _noise(frame, 6131 + tone_index * 17) * 0.008
	return (fundamental * 0.155 + telephone_grit) * envelope


static func _sample_scratch_paper_foley_loop(t: float, frame: int, seconds: float) -> float:
	var coin_grit := _scratch_coin_grit(t, frame, seconds, 2719, 0.85)
	var latex_drag := _warm_tone(t, 72.0 + 12.0 * sin(TAU * 2.4 * t), 0.18) * 0.020
	return coin_grit + latex_drag


static func _sample_scratch_box_pop(t: float, frame: int, seconds: float) -> float:
	var foil_snap := _pulse_window(t, 0.0, 0.038) * (_soft_noise(frame, 4547, 3) * 0.100 + _body_thump(t, seconds, 240.0, 0.16) * 0.16)
	var coin_lift := _inharmonic_coin_ping(t - 0.018, frame, 4561, 680.0, 0.26)
	var dust := _scratch_coin_grit(t, frame + 53, seconds, 4567, 0.34) * _pulse_window(t, 0.012, 0.100)
	return foil_snap + coin_lift + dust


static func _sample_lever(t: float, frame: int, seconds: float) -> float:
	var handle_pull := _pulse_window(t, 0.0, 0.145) * _warm_tone(t, lerpf(96.0, 45.0, clampf(t / 0.145, 0.0, 1.0)), 0.30) * 0.28
	var ratchet := 0.0
	for i in range(5):
		var local := t - (0.032 + float(i) * 0.034)
		ratchet += _clay_chip_clack(local, frame + i * 41, 11 + i * 13, 0.34)
	var spring_local := t - 0.170
	var spring := 0.0
	if spring_local >= 0.0:
		spring = sin(TAU * lerpf(18.0, 8.0, clampf(spring_local / 0.14, 0.0, 1.0)) * spring_local) * _rounded_bell(spring_local, 360.0, 0.16, 0.003) * 0.090
	var return_clunk := _pulse_window(t, 0.255, 0.075) * (_body_thump(t - 0.255, 0.10, 92.0, 0.45) + _soft_noise(frame, 31, 5) * 0.080)
	return (handle_pull + ratchet + spring + return_clunk) * _decay_env(t, seconds, 0.004, 0.260)


static func _sample_nudge(t: float, frame: int, seconds: float) -> float:
	var thump := _body_thump(t, seconds, 72.0, 0.38) * 0.92
	var rattle := _soft_noise(frame, 29, 5) * 0.12 * _pulse_train(t, 20.0, 0.45) * _decay_env(t, seconds, 0.012, 0.260)
	var buzz := _warm_tone(t, 104.0, 0.25) * 0.060 * _decay_env(t, seconds, 0.012, 0.240)
	return thump + rattle + buzz


static func _sample_reel_loop(t: float, frame: int, seconds: float) -> float:
	var local := fposmod(t, seconds)
	var motor := _warm_tone(t, 58.0, 0.34) * 0.044 + _warm_tone(t, 116.0, 0.20) * 0.020
	var tick_phase := fposmod(local * 18.0, 1.0)
	var detent := _pulse_window(tick_phase, 0.0, 0.115) * (_clay_chip_clack(tick_phase * 0.035, frame, 41, 0.28) + _soft_noise(frame, 43, 5) * 0.018)
	var belt := (_soft_noise(frame, 53, 17) - _soft_noise(frame, 59, 29)) * 0.016
	return motor + detent + belt


static func _sample_reel_stop(t: float, frame: int, seconds: float) -> float:
	var brake := _clay_chip_clack(t, frame, 61, 0.92)
	var detent := _clay_chip_clack(t - 0.055, frame + 23, 67, 0.56)
	var lock := _pulse_window(t, 0.070, 0.110) * _warm_tone(t - 0.070, lerpf(190.0, 82.0, clampf((t - 0.070) / 0.11, 0.0, 1.0)), 0.28) * 0.16
	return (brake + detent + lock) * _decay_env(t, seconds, 0.001, 0.170)


static func _sample_buffalo_button(t: float, frame: int, seconds: float) -> float:
	var click := _sample_button(t, frame, seconds) * 0.60
	var wood := _body_thump(t, seconds, 120.0, 0.22) * 0.55
	return click + wood + _soft_noise(frame, 211, 7) * 0.025 * _pulse_window(t, 0.0, 0.050)


static func _sample_digital_button(t: float, frame: int, seconds: float) -> float:
	var plastic := _cabinet_button_click(t, frame, 223, 0.55)
	var chirp := _rounded_bell(t, 760.0, 0.050, 0.004) * 0.050 * _pulse_window(t, 0.0, 0.045)
	return plastic + chirp + _soft_noise(frame, 229, 5) * 0.010


static func _sample_buffalo_reel_loop(t: float, frame: int, seconds: float) -> float:
	var rumble := _warm_tone(t, 38.0, 0.40) * 0.052 + _warm_tone(t, 76.0, 0.25) * 0.025
	var hoof_phase := fposmod(t * 7.0, 1.0)
	var hoof := _pulse_window(hoof_phase, 0.0, 0.22) * (_body_thump(t, seconds, 108.0, 0.18) * 0.34 + _soft_noise(frame, 233, 5) * 0.040)
	var belt := _sample_reel_loop(t, frame, seconds) * 0.28
	return rumble + hoof + belt


static func _sample_digital_reel_loop(t: float, frame: int, seconds: float) -> float:
	var carrier := _warm_tone(t, 138.0, 0.30) * 0.034 + _warm_tone(t, 276.0, 0.20) * 0.020
	var shimmer := _rounded_bell(t, 620.0 + 52.0 * sin(TAU * 1.4 * t), 0.20, 0.010) * 0.022
	var data_tick := _pulse_train(t, 18.0, 0.48) * (_rounded_bell(t, 680.0, 0.08, 0.004) * 0.036 + _soft_noise(frame, 241, 7) * 0.020)
	return carrier + shimmer + data_tick


static func _sample_buffalo_reel_stop(t: float, frame: int, seconds: float) -> float:
	var thud := _body_thump(t, seconds, 88.0, 0.44) * _decay_env(t, seconds, 0.002, 0.150)
	var latch := _pulse_window(t, 0.055, 0.13) * (_soft_noise(frame, 251, 5) * 0.11 + _warm_tone(t, 180.0, 0.28) * 0.15)
	var dust := _soft_noise(frame, 257, 11) * 0.040 * _decay_env(t, seconds, 0.010, 0.180)
	return thud + latch + dust


static func _sample_gold_coin_tease(t: float, frame: int, seconds: float) -> float:
	var coin := _inharmonic_coin_ping(t, frame, 269, 610.0, 1.0)
	var table := _body_thump(t, seconds, 110.0, 0.18) * _decay_env(t, seconds, 0.002, 0.180)
	return coin + table


static func _sample_double_gold_coin_tease(t: float, frame: int, seconds: float) -> float:
	var first := _sample_gold_coin_tease(t, frame, seconds) * 0.82
	var local := t - 0.13
	var second := 0.0
	if local >= 0.0:
		second = _sample_gold_coin_tease(local, frame + 17, maxf(0.01, seconds - 0.13)) * 1.05
	var rise := _rounded_bell(t, lerpf(240.0, 520.0, clampf(t / seconds, 0.0, 1.0)), 0.52, 0.020) * 0.085
	return first + second + rise


static func _sample_digital_reel_stop(t: float, frame: int, seconds: float) -> float:
	var zip := _rounded_bell(t, lerpf(760.0, 360.0, clampf(t / 0.09, 0.0, 1.0)), 0.10, 0.004) * 0.13
	var lock := _pulse_window(t, 0.060, 0.060) * _rounded_bell(t, 540.0, 0.08, 0.004) * 0.10
	var static_tick := _soft_noise(frame, 263, 5) * 0.045 * _pulse_window(t, 0.018, 0.070)
	return zip + lock + static_tick


static func _sample_bonus_start_buffalo(t: float, frame: int, seconds: float) -> float:
	var horn := _warm_tone(t, lerpf(150.0, 92.0, clampf(t / seconds, 0.0, 1.0)), 0.44) * 0.20 * _decay_env(t, seconds, 0.020, 0.360)
	var stampede := _pulse_train(t, 10.0, 0.62) * (_warm_tone(t, 78.0, 0.34) * 0.14 + _soft_noise(frame, 271, 7) * 0.065) * _decay_env(t, seconds, 0.012, 0.380)
	var token := _rounded_bell(t, 520.0, 0.14, 0.006) * 0.060 * _pulse_window(t, 0.22, 0.12)
	return horn + stampede + token


static func _sample_bonus_start_digital(t: float, frame: int, seconds: float) -> float:
	var sweep := _rounded_bell(t, lerpf(260.0, 760.0, clampf(t / seconds, 0.0, 1.0)), 0.34, 0.014) * 0.15
	var glitch := _sample_digital_glitch(t, frame, seconds) * 0.32
	var gate := _pulse_train(t, 14.0, 0.48) * _rounded_bell(t, 640.0, 0.10, 0.006) * 0.030
	return sweep + glitch + gate


static func _sample_bonus_step_buffalo(t: float, frame: int, seconds: float) -> float:
	var hoof := _sample_buffalo_reel_stop(t, frame, seconds) * 0.62
	var token := _rounded_bell(t, 460.0, 0.16, 0.006) * 0.090 * _decay_env(t, seconds, 0.004, 0.150)
	return hoof + token


static func _sample_bonus_step_digital(t: float, frame: int, seconds: float) -> float:
	var arpeggio := 0.0
	var notes := [523.25, 659.25, 783.99]
	for i in range(notes.size()):
		var local := t - float(i) * 0.045
		if local >= 0.0:
			arpeggio += _rounded_bell(local, float(notes[i]), 0.20, 0.006) * 0.080 * _decay_env(local, 0.18, 0.004, 0.130)
	return arpeggio + _soft_noise(frame, 281, 7) * 0.012 * _decay_env(t, seconds, 0.006, 0.180)


static func _sample_digital_glitch(t: float, frame: int, seconds: float) -> float:
	var gate := _pulse_train(t, 22.0, 0.56)
	var bit := _rounded_bell(t, 360.0 + float((frame * 37) % 220), 0.08, 0.004) * 0.060
	var snap := _pulse_window(t, 0.0, 0.050) * (_soft_noise(frame, 293, 3) * 0.12 + _rounded_bell(t, 720.0, 0.07, 0.004) * 0.060)
	return (bit * gate + snap) * _decay_env(t, seconds, 0.002, 0.210)


static func _sample_bonus_start(t: float, frame: int, seconds: float) -> float:
	var plunger := _pulse_window(t, 0.0, 0.25) * _rounded_bell(t, lerpf(180.0, 520.0, clampf(t / 0.25, 0.0, 1.0)), 0.30, 0.012) * 0.15
	var spring := sin(TAU * 11.0 * t) * _rounded_bell(t, 560.0, 0.32, 0.014) * 0.070
	var launch := _pulse_window(t, 0.24, 0.12) * (_soft_noise(frame, 71, 5) * 0.11 + _rounded_bell(t, 640.0, 0.12, 0.006) * 0.080)
	return plunger + spring + launch


static func _sample_bumper(t: float, frame: int, seconds: float) -> float:
	var solenoid := _body_thump(t, seconds, 155.0, 0.34) * _pulse_window(t, 0.0, 0.115)
	var rubber_pop := _rounded_bell(t, lerpf(760.0, 420.0, clampf(t / 0.13, 0.0, 1.0)), 0.15, 0.003) * 0.16
	var contact := _soft_noise(frame, 83, 3) * 0.055 * _pulse_window(t, 0.0, 0.040)
	var rebound := _rounded_bell(t - 0.066, 540.0, 0.11, 0.003) * 0.070
	return solenoid + rubber_pop + contact + rebound


static func _sample_pinball_money_ding(t: float, frame: int, seconds: float) -> float:
	var notes := [523.25, 659.25, 783.99]
	var sample := 0.0
	for i in range(notes.size()):
		var local := t - float(i) * 0.052
		if local < 0.0:
			continue
		sample += _win_bell(local, frame + i * 13, 89 + i * 19, float(notes[i]), 0.74)
	var body := _warm_tone(t, 261.63, 0.38) * 0.045 * _decay_env(t, seconds, 0.012, 0.260)
	var strike := _soft_noise(frame, 89, 5) * 0.022 * _pulse_window(t, 0.0, 0.040)
	return (sample + body + strike) * _decay_env(t, seconds, 0.002, 0.300)


static func _sample_jackpot_hit(t: float, frame: int, seconds: float) -> float:
	var bell := 0.0
	for i in range(3):
		var local := t - float(i) * 0.060
		if local >= 0.0:
			bell += _win_bell(local, frame + i * 17, 91 + i * 23, 659.25 + float(i) * 110.0, 0.70)
	var coins := _sample_coin_cascade(t, frame, seconds, 4) * 0.42
	return bell + coins


static func _sample_coin_cascade(t: float, frame: int, seconds: float, count: int) -> float:
	var sample := 0.0
	for i in range(count):
		var scatter := float((i * 37) % 23) * 0.0015
		var start := 0.024 + float(i) * seconds / float(count + 1) + scatter
		var local := t - start
		if local < 0.0 or local > COIN_RING_SECONDS:
			continue
		var freq := 470.0 + float((i * 113) % 520)
		sample += _inharmonic_coin_ping(local, frame + i * 31, 97 + i * 17, freq, 0.72)
		var contact := _pulse_window(local, 0.030, 0.065)
		if contact != 0.0:
			sample += _soft_noise(frame + i * 19, 101, 5) * 0.012 * contact
	return sample * _decay_env(t, seconds, 0.006, seconds * 0.82)


static func _sample_bonus_total(t: float, frame: int, seconds: float) -> float:
	var arp_notes := [523.25, 659.25, 783.99, 1046.50]
	var sample := _sample_coin_cascade(t, frame, seconds, 9) * 0.74
	for i in range(arp_notes.size()):
		var start := float(i) * 0.085
		var local := t - start
		if local >= 0.0:
			sample += _rounded_bell(local, float(arp_notes[i]), 0.36, 0.008) * 0.080 * _decay_env(local, 0.36, 0.008, 0.280)
	return sample


static func _sample_jackpot(t: float, frame: int, seconds: float) -> float:
	var notes := [392.0, 523.25, 659.25, 783.99, 1046.5, 1318.5]
	var sample := _sample_coin_cascade(t, frame, seconds, 16) * 0.58
	for i in range(notes.size()):
		var start := float(i) * 0.105
		var local := t - start
		if local < 0.0:
			continue
		sample += _win_bell(local, frame + i * 29, 121 + i * 11, float(notes[i]), 0.78)
	sample += _warm_tone(t, 196.0, 0.36) * 0.050 * _decay_env(t, seconds, 0.020, seconds * 0.90)
	return sample


static func _sample_lose(t: float, frame: int, seconds: float) -> float:
	var clunk := _body_thump(t, seconds, 98.0, 0.24) * 0.62
	var cabinet := _soft_noise(frame, 113, 7) * 0.055 * _pulse_window(t, 0.0, 0.070)
	return clunk + cabinet


static func _sample_pull_tab_thump(t: float, frame: int, seconds: float) -> float:
	var thump := _body_thump(t, seconds, 82.0, 0.32) * _decay_env(t, seconds, 0.004, 0.190)
	var cardboard := _paper_friction(t, frame, 127, seconds, 0.70) * _pulse_window(t, 0.010, 0.105)
	var latch := _clay_chip_clack(t - 0.026, frame, 131, 0.34)
	var drop := _pulse_window(t, 0.140, 0.090) * (_soft_noise(frame, 137, 7) * 0.060 + _body_thump(t - 0.14, 0.12, 150.0, 0.22) * 0.30)
	return thump + cardboard + latch + drop


static func _sample_pull_tab_click(t: float, frame: int, seconds: float) -> float:
	var tab_snap := _pulse_window(t, 0.0, 0.050) * (_soft_noise(frame, 125, 3) * 0.095 + _rounded_bell(t, 620.0, 0.070, 0.003) * 0.060)
	var paper_tear := _paper_friction(t - 0.030, frame + 17, 129, 0.12, 0.62)
	var spring := _warm_tone(t, 108.0, 0.22) * 0.040 * _decay_env(t, seconds, 0.006, 0.120)
	return (tab_snap + paper_tear + spring) * _decay_env(t, seconds, 0.002, 0.130)


static func _sample_paper_peek(t: float, frame: int, seconds: float) -> float:
	var crinkle := _paper_friction(t, frame, 137, seconds, 0.82)
	var bend := _warm_tone(t, 190.0, 0.26) * 0.034 * _decay_env(t, seconds, 0.008, 0.130)
	return crinkle + bend


static func _sample_paper_peel(t: float, frame: int, seconds: float) -> float:
	var tear := _paper_friction(t, frame, 149, seconds, 1.10) * _pulse_train(t, 46.0, 0.65)
	var zipper := _warm_tone(t, lerpf(320.0, 210.0, clampf(t / seconds, 0.0, 1.0)), 0.20) * 0.038 * _decay_env(t, seconds, 0.006, 0.260)
	var snap := _pulse_window(t, 0.225, 0.055) * (_soft_noise(frame, 151, 5) * 0.070 + _rounded_bell(t, 520.0, 0.08, 0.004) * 0.040)
	return tear + zipper + snap


static func _sample_blackjack_card(t: float, frame: int, seconds: float) -> float:
	var slide := _paper_friction(t, frame, 163, seconds, 0.72) * _pulse_train(t, 54.0, 0.58)
	var snap := _pulse_window(t, 0.070, 0.060) * (_rounded_bell(t, 430.0, 0.08, 0.003) * 0.060 + _soft_noise(frame, 167, 5) * 0.090)
	var felt := _warm_tone(t, lerpf(132.0, 70.0, clampf(t / seconds, 0.0, 1.0)), 0.18) * 0.038 * _decay_env(t, seconds, 0.004, 0.110)
	return slide + snap + felt


static func _sample_blackjack_chip(t: float, frame: int, seconds: float) -> float:
	var sample := 0.0
	for i in range(4):
		var start := 0.012 + float(i) * 0.050
		var local := t - start
		sample += _clay_chip_clack(local, frame + i * 23, 173 + i * 17, 0.62)
	var stack := _body_thump(t, seconds, 112.0, 0.18) * 0.22
	return (sample + stack) * _decay_env(t, seconds, 0.002, 0.260)


static func _sample_blackjack_felt(t: float, frame: int, seconds: float) -> float:
	var tap := _body_thump(t, seconds, 118.0, 0.20) * 0.58
	var cloth := _soft_noise(frame, 181, 7) * 0.040 * _pulse_window(t, 0.0, 0.100)
	return tap + cloth


static func _sample_blackjack_payout(t: float, frame: int, seconds: float) -> float:
	var chips := 0.0
	for i in range(8):
		chips += _clay_chip_clack(t - (0.030 + float(i) * 0.066), frame + i * 17, 199 + i * 11, 0.50)
	var table := _warm_tone(t, 96.0, 0.28) * 0.060 * _decay_env(t, seconds, 0.012, 0.540)
	var accent := 0.0
	for i in range(3):
		var start := 0.11 + float(i) * 0.12
		var local := t - start
		if local >= 0.0:
			accent += _clay_chip_clack(local, frame + i * 21, 211 + i * 13, 0.34)
	return chips + table + accent


static func _sample_blackjack_bust(t: float, frame: int, seconds: float) -> float:
	var thud := _body_thump(t, seconds, 102.0, 0.25) * 0.70
	var scrape := _soft_noise(frame, 191, 5) * 0.080 * _pulse_train(t, 34.0, 0.48) * _decay_env(t, seconds, 0.008, 0.260)
	var low := _warm_tone(t, 42.0, 0.18) * 0.090 * _decay_env(t, seconds, 0.012, 0.320)
	return thud + scrape + low


static func _sample_heat_gain(t: float, frame: int, seconds: float) -> float:
	var progress := clampf(t / maxf(0.001, seconds), 0.0, 1.0)
	var scan := _warm_tone(t, lerpf(310.0, 460.0, progress), 0.20) * 0.090 * _decay_env(t, seconds, 0.012, 0.250)
	var first := _rounded_bell(t, 430.0, 0.14, 0.012) * 0.105
	var second_local := t - 0.082
	var second := _rounded_bell(second_local, 560.0, 0.13, 0.010) * 0.070 if second_local >= 0.0 else 0.0
	var radio_texture := _soft_noise(frame, 607, 17) * 0.018 * _pulse_train(t, 25.0, 0.38) * _decay_env(t, seconds, 0.008, 0.220)
	var pulse := _body_thump(t, seconds, 78.0, 0.10) * 0.105
	return scan + first + second + radio_texture + pulse


static func _sample_blackjack_peek(t: float, frame: int, seconds: float) -> float:
	var card_lift := _sample_paper_peek(t, frame, seconds) * 0.72
	var sting := _rounded_bell(t, lerpf(720.0, 430.0, clampf(t / seconds, 0.0, 1.0)), 0.16, 0.008) * 0.045
	var tension := _warm_tone(t, 72.0, 0.24) * 0.040 * _decay_env(t, seconds, 0.020, 0.210)
	return card_lift + sting + tension


static func _sample_blackjack_count(t: float, frame: int, seconds: float) -> float:
	var blip := _rounded_bell(t, lerpf(420.0, 610.0, clampf(t / seconds, 0.0, 1.0)), 0.13, 0.008) * 0.085
	var tick := _pulse_window(t, 0.055, 0.040) * (_rounded_bell(t, 680.0, 0.07, 0.004) * 0.060 + _soft_noise(frame, 197, 5) * 0.030)
	return blip + tick


static func _sample_blackjack_distraction(t: float, frame: int, seconds: float) -> float:
	var glass := _glass_tick(t, frame, 211, 0.62) + _glass_tick(t - 0.095, frame + 23, 223, 0.38)
	var chatter := _soft_noise(frame, 211, 11) * 0.055 * _pulse_train(t, 20.0, 0.56) * _decay_env(t, seconds, 0.012, 0.360)
	var bump := _body_thump(t, seconds, 140.0, 0.18) * 0.38
	return glass + chatter + bump


static func _sample_rounded_cabinet_click(t: float, frame: int, seconds: float) -> float:
	return _cabinet_button_click(t, frame, 503, 0.72) * _decay_env(t, seconds, 0.001, 0.090)


static func _sample_roulette_chip_select(t: float, frame: int, seconds: float) -> float:
	var snap := _clay_chip_clack(t, frame, 337, 0.76)
	var ceramic := _clay_chip_clack(t - 0.038, frame + 19, 347, 0.34)
	var tray := _body_thump(t, seconds, 132.0, 0.12) * 0.18
	return (snap + ceramic + tray) * _decay_env(t, seconds, 0.001, 0.120)


static func _sample_roulette_chip_place(t: float, frame: int, seconds: float) -> float:
	var sample := 0.0
	var starts := [0.0, 0.038, 0.082]
	for i in range(starts.size()):
		var local := t - float(starts[i])
		sample += _clay_chip_clack(local, frame + i * 19, 347 + i * 17, 0.55)
	var felt := _warm_tone(t, 88.0, 0.30) * 0.060 * _decay_env(t, seconds, 0.004, 0.210)
	return (sample + felt) * _decay_env(t, seconds, 0.001, 0.240)


static func _sample_roulette_chip_lift(t: float, frame: int, seconds: float) -> float:
	var scrape := _soft_noise(frame, 359, 3) * 0.050 * _pulse_train(t, 42.0, 0.48) * _decay_env(t, seconds, 0.006, 0.140)
	var click := _clay_chip_clack(t - 0.070, frame, 367, 0.46)
	var felt := _warm_tone(t, 74.0, 0.26) * 0.038 * _decay_env(t, seconds, 0.006, 0.170)
	return scrape + click + felt


static func _sample_roulette_chip_stack(t: float, frame: int, seconds: float) -> float:
	var sample := 0.0
	for i in range(7):
		var local := t - (0.012 + float(i) * 0.044)
		sample += _clay_chip_clack(local, frame + i * 29, 373 + i * 17, 0.48)
	var stack_body := _warm_tone(t, 112.0, 0.28) * 0.060 * _decay_env(t, seconds, 0.006, 0.320)
	return (sample + stack_body) * _decay_env(t, seconds, 0.001, 0.360)


static func _sample_roulette_chip_sweep(t: float, frame: int, seconds: float) -> float:
	var scrape := _soft_noise(frame, 389, 3) * 0.090 * _pulse_train(t, 48.0, 0.62) * _decay_env(t, seconds, 0.008, 0.380)
	var sample := scrape + _warm_tone(t, 62.0, 0.22) * 0.060 * _decay_env(t, seconds, 0.010, 0.420)
	for i in range(6):
		var local := t - (0.030 + float(i) * 0.058)
		sample += _clay_chip_clack(local, frame + i * 31, 397 + i * 19, 0.38)
	return sample


static func _sample_roulette_rotor_launch(t: float, frame: int, seconds: float) -> float:
	var hand_push := _body_thump(t, seconds, 76.0, 0.28) * 0.48
	var wood := _soft_noise(frame, 409, 7) * 0.036 * _pulse_train(t, 30.0, 0.52) * _decay_env(t, seconds, 0.012, 0.420)
	var spindle := _warm_tone(t, lerpf(108.0, 156.0, clampf(t / seconds, 0.0, 1.0)), 0.26) * 0.066 * _decay_env(t, seconds, 0.024, 0.500)
	var ball_throw := _pulse_window(t, 0.240, 0.110) * (_ivory_ball_tick(t - 0.240, frame, 419, 0.62) + _soft_noise(frame, 421, 5) * 0.025)
	return hand_push + wood + spindle + ball_throw


static func _sample_roulette_ball_loop(t: float, frame: int, seconds: float) -> float:
	var local := fposmod(t, seconds)
	var tick_phase := fposmod(local * 30.0, 1.0)
	var tick := _pulse_window(tick_phase, 0.0, 0.115) * (_ivory_ball_tick(tick_phase * 0.028, frame, 431, 0.22) + _soft_noise(frame, 433, 5) * 0.010)
	var rim := _warm_tone(t, 92.0, 0.16) * 0.020 + _warm_tone(t, 184.0, 0.10) * 0.011
	var air := _soft_noise(frame, 439, 23) * 0.010
	var rotor := _warm_tone(t, 37.0, 0.16) * 0.016
	return tick + rim + air + rotor


static func _sample_roulette_ball_rim_tick(t: float, frame: int, seconds: float) -> float:
	var ivory := _ivory_ball_tick(t, frame, 443, 0.72)
	var rail := _warm_tone(t, 230.0, 0.24) * 0.040 * _decay_env(t, seconds, 0.004, 0.120)
	var grain := _soft_noise(frame, 443, 5) * 0.030 * _pulse_window(t, 0.0, 0.055)
	return ivory + rail + grain


static func _sample_roulette_ball_roll(t: float, frame: int, seconds: float) -> float:
	var tick_rate := lerpf(33.0, 13.0, clampf(t / seconds, 0.0, 1.0))
	var tick := _pulse_train(t, tick_rate, 0.28) * (_ivory_ball_tick(t, frame, 307, 0.40) + _soft_noise(frame, 309, 5) * 0.016)
	var rim := _warm_tone(t, 84.0, 0.20) * 0.030 + _warm_tone(t, 168.0, 0.13) * 0.016
	var hiss := _soft_noise(frame, 311, 17) * 0.014
	return (tick + rim + hiss) * _decay_env(t, seconds, 0.006, 0.240)


static func _sample_roulette_ball_drop(t: float, frame: int, seconds: float) -> float:
	var whirr := _warm_tone(t, lerpf(220.0, 150.0, clampf(t / seconds, 0.0, 1.0)), 0.18) * 0.030 * _decay_env(t, seconds, 0.006, 0.280)
	var rail := _sample_roulette_ball_rim_tick(t, frame, seconds) * 0.68
	var diamonds := 0.0
	for i in range(4):
		var local := t - (0.105 + float(i) * 0.052)
		diamonds += _ivory_ball_tick(local, frame + i * 23, 449 + i * 17, 0.38)
	return whirr + rail + diamonds


static func _sample_roulette_ball_scatter(t: float, frame: int, seconds: float) -> float:
	var sample := 0.0
	for i in range(5):
		var start := 0.018 + float(i) * 0.052
		var local := t - start
		if local < 0.0:
			continue
		var click := _ivory_ball_tick(local, frame + i * 19, 317 + i * 11, 0.66)
		var body := _warm_tone(local, 190.0 - float(i) * 14.0, 0.20) * 0.038
		sample += (click + body) * _decay_env(local, 0.13, 0.001, 0.105)
	return sample * _decay_env(t, seconds, 0.002, 0.360)


static func _sample_roulette_ball_bounce(t: float, frame: int, seconds: float) -> float:
	var sample := 0.0
	var starts := [0.0, 0.090, 0.178, 0.282, 0.404]
	for i in range(starts.size()):
		var local := t - float(starts[i])
		if local < 0.0:
			continue
		var strength := pow(0.72, float(i))
		var ivory := _ivory_ball_tick(local, frame + i * 31, 331 + i * 13, 0.72)
		var pocket := _warm_tone(local, 180.0 - float(i) * 14.0, 0.26) * 0.105
		var scrape := _soft_noise(frame + i * 31, 331, 5) * 0.040
		sample += (ivory + pocket + scrape) * strength * _decay_env(local, 0.17 + float(i) * 0.025, 0.001, 0.145)
	return sample * _decay_env(t, seconds, 0.001, 0.500)


static func _sample_roulette_ball_pocket(t: float, frame: int, seconds: float) -> float:
	var clack := _pulse_window(t, 0.0, 0.075) * (_ivory_ball_tick(t, frame, 461, 0.72) + _soft_noise(frame, 461, 5) * 0.035)
	var pocket := _body_thump(t, seconds, 190.0, 0.26) * 0.62
	var settle := _pulse_window(t, 0.155, 0.110) * (_ivory_ball_tick(t - 0.155, frame + 17, 467, 0.38) + _soft_noise(frame, 467, 7) * 0.020)
	return (clack + pocket + settle) * _decay_env(t, seconds, 0.001, 0.360)


static func _sample_roulette_dolly_tap(t: float, frame: int, seconds: float) -> float:
	var wood := _body_thump(t, seconds, 165.0, 0.18) * 0.42
	var tap := _pulse_window(t, 0.035, 0.060) * (_clay_chip_clack(t - 0.035, frame, 479, 0.30) + _soft_noise(frame, 479, 5) * 0.018)
	var felt := _soft_noise(frame, 487, 11) * 0.024 * _pulse_window(t, 0.0, 0.090)
	return wood + tap + felt


static func _sample_roulette_payout(t: float, frame: int, seconds: float) -> float:
	var chips := _sample_roulette_chip_stack(t, frame, seconds) * 0.84
	var tray := _sample_roulette_chip_sweep(t, frame, seconds) * 0.42
	var accent := 0.0
	for i in range(4):
		var local := t - (0.180 + float(i) * 0.095)
		accent += _clay_chip_clack(local, frame + i * 19, 491 + i * 13, 0.34)
	return chips + tray + accent


static func _telephone_ring_segment(t: float, frame: int, start: float, duration: float) -> float:
	var local := t - start
	if local < 0.0 or local > duration:
		return 0.0
	var attack := clampf(local / 0.018, 0.0, 1.0)
	var release := clampf((duration - local) / 0.045, 0.0, 1.0)
	var envelope := minf(attack, release)
	var warble_phase := sin(TAU * 12.5 * local)
	var tremolo := 0.58 + 0.42 * absf(sin(TAU * 18.0 * local))
	var tone_a := sin(TAU * 440.0 * local + warble_phase * 0.18)
	var tone_b := sin(TAU * 480.0 * local - warble_phase * 0.12 + 0.15)
	var striker := _noise(frame, 6071) * 0.020 * (1.0 - clampf(local / 0.022, 0.0, 1.0))
	return (tone_a * 0.52 + tone_b * 0.48) * envelope * tremolo * 0.145 + striker


static func _sample_coin_pusher_motor(t: float, frame: int, seconds: float) -> float:
	var cycle := fposmod(t, seconds) / maxf(0.001, seconds)
	var load := 0.74 + sin(cycle * TAU) * 0.12
	var motor := _warm_tone(t, 54.0 + load * 8.0, 0.40) * 0.058
	var belt := _soft_noise(frame, 60621, 13) * 0.016 * (0.72 + absf(sin(cycle * TAU)) * 0.28)
	var detent := _body_thump(fposmod(t, seconds), seconds, 78.0, 0.06) if cycle < 0.10 else 0.0
	return motor + belt + detent


static func _sample_coin_pusher_impact(t: float, frame: int, seconds: float, on_stack: bool) -> float:
	var base := 690.0 if on_stack else 940.0
	var ping := _inharmonic_coin_ping(t, frame, 60623 if on_stack else 60629, base, 0.86 if on_stack else 1.0)
	var bed := _body_thump(t, seconds, 126.0 if on_stack else 168.0, 0.11 if on_stack else 0.16)
	return ping + bed


static func _sample_coin_pusher_slide(t: float, frame: int, seconds: float) -> float:
	var grit := _scratch_coin_grit(t, frame, seconds, 60631, 0.66) * _decay_env(t, seconds, 0.012, seconds * 0.78)
	var pile := _warm_tone(t, 92.0, 0.16) * 0.028 * _decay_env(t, seconds, 0.010, seconds * 0.70)
	return grit + pile


static func _sample_coin_pusher_fall(t: float, frame: int, seconds: float) -> float:
	var flight := _soft_noise(frame, 60637, 17) * 0.018 * _pulse_window(t, 0.0, 0.16)
	var landing := _sample_coin_pusher_impact(t - 0.14, frame + 37, maxf(0.10, seconds - 0.14), false)
	return flight + landing


static func _sample_coin_pusher_topple(t: float, frame: int, seconds: float) -> float:
	var result := _body_thump(t, seconds, 112.0, 0.16)
	for index in range(4):
		result += _inharmonic_coin_ping(t - float(index) * 0.052, frame + index * 29, 60641 + index * 7, 640.0 + float(index) * 75.0, 0.52)
	return result


static func _sample_coin_pusher_ledge_tip(t: float, frame: int, seconds: float) -> float:
	var scrape := _scratch_coin_grit(t, frame, seconds, 60671, 0.34) * _pulse_window(t, 0.0, 0.11)
	var ring := _inharmonic_coin_ping(t - 0.09, frame + 17, 60679, 780.0, 0.62)
	return scrape + ring


static func _sample_coin_pusher_tray(t: float, frame: int, seconds: float) -> float:
	var result := _body_thump(t, seconds, 118.0, 0.18)
	for index in range(9):
		var delay := float(index) * 0.061 + float((index * 17) % 5) * 0.008
		result += _inharmonic_coin_ping(t - delay, frame + index * 31, 60703 + index * 13, 610.0 + float((index * 97) % 330), 0.62)
	return result


static func _sample_coin_pusher_gutter(t: float, frame: int, seconds: float) -> float:
	var swallow := _body_thump(t, seconds, 74.0, 0.26)
	var flat := _soft_noise(frame, 60733, 9) * 0.030 * _decay_env(t, seconds, 0.004, seconds * 0.58)
	return swallow + flat


static func _sample_coin_pusher_shake(t: float, frame: int, seconds: float) -> float:
	var wood := _body_thump(t, seconds, 86.0, 0.30)
	var glass := _rounded_bell(t, 410.0, 0.18, 0.003) * 0.045
	var rattle := _soft_noise(frame, 60757, 5) * 0.040 * _pulse_train(t, 34.0, 0.42) * _decay_env(t, seconds, 0.004, seconds * 0.72)
	return wood + glass + rattle


static func _sample_coin_pusher_chirp(t: float, frame: int, seconds: float) -> float:
	var first := _rounded_bell(t, 910.0, 0.09, 0.002) * 0.095
	var second := _rounded_bell(t - 0.10, 1210.0, 0.10, 0.002) * 0.080
	var relay := _soft_noise(frame, 60773, 3) * 0.018 * _pulse_window(t, 0.0, 0.018)
	return first + second + relay


static func _sample_coin_pusher_alarm(t: float, frame: int, seconds: float) -> float:
	var pulse := 0.70 + 0.30 * signf(sin(TAU * 7.0 * t))
	var siren := (_warm_tone(t, 690.0 + sin(TAU * 2.3 * t) * 120.0, 0.12) * 0.105 + _warm_tone(t, 1035.0, 0.08) * 0.055) * pulse
	var relay := _soft_noise(frame, 60781, 3) * 0.025 * _pulse_train(t, 7.0, 0.16)
	return (siren + relay) * _decay_env(t, seconds, 0.008, seconds * 0.86)


static func _inharmonic_coin_ping(local: float, frame: int, seed: int, base_frequency: float, strength: float) -> float:
	if local < 0.0 or local > COIN_RING_SECONDS:
		return 0.0
	var contact := _pulse_window(local, 0.0, 0.018)
	var strike := _soft_noise(frame, seed, 3) * 0.065 * contact if contact != 0.0 else 0.0
	var env := _decay_env(local, COIN_RING_SECONDS, 0.002, 0.235)
	var p1 := sin(TAU * base_frequency * local)
	var p2 := sin(TAU * base_frequency * 2.62 * local + 0.17) * 0.46
	var p3 := sin(TAU * base_frequency * 3.83 * local + 0.31) * 0.24
	var p4 := sin(TAU * base_frequency * 5.07 * local + 0.43) * 0.12
	return ((p1 + p2 + p3 + p4) * 0.105 * env + strike) * strength


static func _win_bell(local: float, frame: int, seed: int, base_frequency: float, strength: float) -> float:
	if local < 0.0:
		return 0.0
	var strike := _soft_noise(frame, seed, 3) * 0.030 * _pulse_window(local, 0.0, 0.022)
	var bell := _rounded_bell(local, base_frequency, 0.42, 0.006) * 0.092
	var shimmer := sin(TAU * base_frequency * 2.01 * local + 0.12) * 0.026 * _decay_env(local, 0.50, 0.006, 0.400)
	return (bell + shimmer + strike) * strength


static func _clay_chip_clack(local: float, frame: int, seed: int, strength: float) -> float:
	# The ring is the last part of a chip hit to fade out.
	const RING_SECONDS := 0.16
	if local < 0.0 or local > RING_SECONDS:
		return 0.0
	var contact := _pulse_window(local, 0.0, 0.030)
	var edge := _soft_noise(frame, seed, 3) * 0.070 * contact if contact != 0.0 else 0.0
	var body := _warm_tone(local, 176.0 + float(seed % 37), 0.16) * 0.085 * _decay_env(local, 0.13, 0.001, 0.095)
	var low := _body_thump(local, 0.14, 118.0 + float(seed % 23), 0.20)
	var faint_ring := sin(TAU * (330.0 + float(seed % 71)) * local) * 0.030 * _decay_env(local, RING_SECONDS, 0.002, 0.110)
	return (edge + body + low + faint_ring) * strength


static func _cabinet_button_click(local: float, frame: int, seed: int, strength: float) -> float:
	if local < 0.0:
		return 0.0
	var cap_snap := _soft_noise(frame, seed, 3) * 0.065 * _pulse_window(local, 0.0, 0.026)
	var plunger := _body_thump(local, 0.11, 138.0 + float(seed % 19), 0.20)
	var plastic := _rounded_bell(local, 360.0 + float(seed % 90), 0.070, 0.003) * 0.035
	return (cap_snap + plunger + plastic) * _decay_env(local, 0.10, 0.001, 0.080) * strength


static func _paper_friction(t: float, frame: int, seed: int, seconds: float, strength: float) -> float:
	if t < 0.0 or t > seconds:
		return 0.0
	var fibers := (_soft_noise(frame, seed, 3) - _soft_noise(frame, seed + 7, 13)) * 0.062
	var crinkle := _soft_noise(frame, seed + 17, 5) * 0.040 * _pulse_train(t, 38.0, 0.54)
	return (fibers + crinkle) * _decay_env(t, seconds, 0.006, seconds * 0.78) * strength


static func _scratch_coin_grit(t: float, frame: int, seconds: float, seed: int, strength: float) -> float:
	if t < 0.0 or t > seconds:
		return 0.0
	var coarse := (_soft_noise(frame, seed, 3) - _soft_noise(frame, seed + 11, 23)) * 0.064
	var latex := _soft_noise(frame, seed + 23, 5) * 0.038 * _pulse_train(t, 54.0, 0.58)
	var foil_edge := _inharmonic_coin_ping(fposmod(t, 0.082), frame, seed + 41, 860.0, 0.16) * _pulse_train(t, 13.0, 0.20)
	return (coarse + latex + foil_edge) * strength


static func _ivory_ball_tick(local: float, frame: int, seed: int, strength: float) -> float:
	if local < 0.0:
		return 0.0
	var tick := _rounded_bell(local, 760.0 + float(seed % 80), 0.060, 0.002) * 0.075
	var hard_edge := _soft_noise(frame, seed, 3) * 0.045 * _pulse_window(local, 0.0, 0.018)
	var wheel := _warm_tone(local, 210.0 + float(seed % 30), 0.14) * 0.026 * _decay_env(local, 0.09, 0.001, 0.070)
	return (tick + hard_edge + wheel) * strength


static func _glass_tick(local: float, frame: int, seed: int, strength: float) -> float:
	if local < 0.0:
		return 0.0
	var glass := _rounded_bell(local, 720.0 + float(seed % 90), 0.18, 0.006) * 0.070
	var high := _rounded_bell(local, 1180.0 + float(seed % 170), 0.12, 0.004) * 0.035
	var contact := _soft_noise(frame, seed + 5, 3) * 0.024 * _pulse_window(local, 0.0, 0.020)
	return (glass + high + contact) * strength


static func _decay_env(t: float, seconds: float, attack: float, release: float) -> float:
	if t < 0.0 or t > seconds:
		return 0.0
	var attack_part := 1.0 if attack <= 0.0 else clampf(t / attack, 0.0, 1.0)
	var release_part := 1.0 if release <= 0.0 else clampf((seconds - t) / release, 0.0, 1.0)
	return minf(attack_part, release_part)


static func _pulse_window(t: float, start: float, duration: float) -> float:
	if t < start or t > start + duration or duration <= 0.0:
		return 0.0
	var p := clampf((t - start) / duration, 0.0, 1.0)
	return sin(p * PI)


static func _pulse_train(t: float, rate: float, width: float) -> float:
	var phase := fposmod(t * rate, 1.0)
	if phase > width:
		return 0.0
	return 1.0 - phase / maxf(0.001, width)


static func _warm_tone(t: float, frequency: float, harmonic_mix: float = 0.35) -> float:
	var base := sin(TAU * frequency * t)
	var second := sin(TAU * frequency * 2.0 * t + 0.18) * harmonic_mix * 0.42
	var third := sin(TAU * frequency * 3.0 * t + 0.31) * harmonic_mix * 0.16
	return (base + second + third) / (1.0 + harmonic_mix * 0.58)


static func _rounded_bell(t: float, frequency: float, release: float, attack: float = 0.004) -> float:
	if t < 0.0:
		return 0.0
	var env := _decay_env(t, release, attack, release)
	var body := _warm_tone(t, frequency, 0.30)
	var soft_partial := sin(TAU * frequency * 1.498 * t + 0.2) * 0.18
	return (body + soft_partial) * env


static func _body_thump(t: float, seconds: float, frequency: float, amount: float = 0.28) -> float:
	if t < 0.0:
		return 0.0
	var progress := clampf(t / maxf(0.001, seconds), 0.0, 1.0)
	var swept := lerpf(frequency, maxf(28.0, frequency * 0.42), progress)
	return _warm_tone(t, swept, 0.22) * amount * _decay_env(t, seconds, 0.004, seconds * 0.62)


static func _soft_noise(frame: int, seed: int, stride: int = 5) -> float:
	var current := _noise(frame, seed)
	var previous := _noise(frame - stride, seed + 17)
	var older := _noise(frame - stride * 2, seed + 31)
	return current * 0.50 + previous * 0.32 + older * 0.18


static func _noise(frame: int, seed: int) -> float:
	var n := int((frame * 1103515245 + seed * 12345) & 0x7fffffff)
	return (float(n % 2000) / 1000.0) - 1.0
