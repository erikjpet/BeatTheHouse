# 0.6 Game Reference

This is the reference for the playable game roster and the scripts under `scripts/games/`.

The production catalog contains 12 games, all marked
`full_simulation` in `data/games/games.json`. Every game extends the shared
`GameModule` host contract, owns deterministic state, and exposes a real game
surface rather than a result-only placeholder. No gameplay outcome depends on
pointer movement: idle, deal, dispense, wheel, reel, table, and cabinet
animations continue on their scheduled presentation ticks.

## Playable games

| Catalog ID | Player-facing game | Production module | 0.6 behavior |
| --- | --- | --- | --- |
| `scratch_tickets` | Scratch Tickets | `scripts/games/scratch_tickets.gd` | Seven ticket identities with fixed-at-purchase outcomes, free-form scratching, win/dud filing, discard, collection discovery, counter redemption, and a physical vending cabinet. Each purchased ticket uses a 1.5-second lift/pick/lower dispense with machine audio, lands in the output tray, and enters the play area when the tray is selected. |
| `pull_tabs` | Pull Tabs | `scripts/games/pull_tabs.gd` | Counter-sold finite deals with persistent ticket rows/windows, fixed contents, redemption through venue staff, detector and item interactions, suspicious-cashout follow-up, and a rare eligible-ticket glimmer that never changes odds or outcomes. |
| `slot` | Slots | `scripts/games/slot.gd` | Deterministically generated Pinball and Buffalo machines across three formats, fixed `$2/$5/$10/$15/$20` bets, autoplay, timed Reel Nudges, family features, jackpots, persisted bonus state, and stuck-state recovery coverage. |
| `bar_dice` | Bar Dice | `scripts/games/bar_dice.gd` | High Five. Roll five dice up to three times against one regular. Tap to change holds. Stand keeps your score while the other player finishes. Higher total wins. Cash out after each win or risk the prize against the next player for double. Payouts include the original bet (2x, 4x, 8x). Ties return the stake. Shake by hand to pin a die against the cup, or trade any die for a carried pocket die. Both tricks draw Heat. |
| `blackjack` | Blackjack | `scripts/games/blackjack.gd` | Finite-shoe blackjack with hit, stand, split, double, surrender, insurance/side bets, patrons and dealer automation, count challenge with a suggested bet, hole-card peek, bet capping, surveillance response, and the five-hand Rourke duel host. |
| `baccarat` | Baccarat | `scripts/games/baccarat.gd` | Mini-baccarat/Punto Banco with Player, Banker, Tie, and pair bets; mandatory third-card rules; commission; finite shoe state; squeeze reveal; a shuffle the player can follow; the slug cut; and marked cards. |
| `craps` | Craps | `scripts/games/craps.gd` | Casino and street tables with 40 reachable wager types, point/on-off state, working and hopping bets, take-down and pass-dice flows, interruption/refund state, slide shots, pocket dice, derived house edges, and million-roll verification. |
| `roulette` | Roulette | `scripts/games/roulette.gd` | Deterministic wheel/ball resolution, inside and outside chip placement, recent history, payout choreography, wheel clocking with late chips, table nudges, and past posting. |
| `crew_draw_poker` | Back-Room Hold'em | `scripts/games/crew_draw_poker.gd` | Six-handed no-limit Texas Hold'em with blinds, four betting streets, shared community cards, side-pot conservation, dealer/card/chip choreography, five poker nights, and seven persistent Crew opponents. Opponents act automatically at readable, irregular intervals. Confidence, worry, scared, neutral, and pushy tells reflect both hand pressure and personality but can be masked or false; the player can also project a tell or nick a high card to know it from the back. Folded player cards leave only through the dealer/muck animation and are then hidden. |
| `video_poker` | Video Poker | `scripts/games/video_poker.gd` | Three authored cabinets: 9/6 Jacks or Better (one hand), Double Deuces/Deuces Wild (two hands), and Triple Double Bonus/Double Double Bonus (three hands). Supports 1-5 coins, cabinet denominations/paytables, hold/draw, max-coin royal treatment, bounded double-up, recommendations, the stuck HOLD key and the payout glitch. |
| `claw_machine` | Claw Machine | `scripts/games/claw_machine.gd` | Last Stop Claw, Lucky Orbit, and The Count Room use seeded prize stock, manual aiming and drops, physical prize carry, and persistent cabinet state. A lean on the cabinet slides the prizes and a service relay holds the grip. A camera films both. |
| `coin_pusher` | Quarter Falls | `scripts/games/coin_pusher.gd` | Three deterministic cabinets-Quarter Falls, Jackpot Ridge, and The Vault Drop-with live shelves/trays, carriage and nozzle controls, cups, heavy prizes, cabinet-specific goals/actions, persisted bodies and rewards, advantage nudges under a camera, alarms/Heat, conservation checks, and native/Web solver parity. |

`crew_draw_poker` is an internal compatibility ID, not the current ruleset name.
It remains in saves and code so 0.6 state does not need a risky schema rename.
Current player-facing documentation must call the game Back-Room Hold'em or
Crew Hold'em and must not describe the retired five-card draw flow.

## Catalog actions

These are the run-level entries declared by `data/games/games.json`. Surface
buttons expand them into the detailed actions described above.

| Game | Legal catalog actions | Advantage or cheat actions |
| --- | --- | --- |
| Scratch Tickets | `buy_scratch_ticket` | None |
| Pull Tabs | `buy_tab` | `tab_detector_scan` (penlight, or a scan with the Tab Detector) |
| Slots | `spin` | `counterfeit` (Reel Nudge), `payday_plug` |
| Bar Dice | `roll` | `loaded_toss` (Pinned Die), `palmed_swap` (pocket dice) |
| Blackjack | `play_basic` | `peek_hole_card`, `count_cards`, `cap_bet` |
| Baccarat | `deal_baccarat` | `read_baccarat_shoe` (Cut the Slug), `edge_sort` (Mark Cards) |
| Craps | `roll_craps`, `take_down_craps_bet`, `pass_craps_dice` | `dice_setting` (Slide Shot), `dice_switching` (pocket dice) |
| Roulette | `spin_roulette` | `read_wheel_bias` (Clock the Wheel), `past_post`; the wheel nudge happens on the surface |
| Back-Room Hold'em | `deal` | `mark_card`; reading opponents and projecting tells happen on the surface |
| Video Poker | `draw` | `mark_holds` (Stuck Hold), `payout_glitch` |
| Claw Machine | `claw_play`, `claw_drop`, `claw_settle`, `claw_forfeit` | `claw_rock`, `claw_hold` |
| Coin Pusher | `drop_quarter` | `nudge_machine` (tap, shove, or slam toward left, right, or front) |

Older action IDs stay in place because saves use them.

## How cheats work

Every cheat is available from the first visit. Some need a carried item, such as
a pocket die or the Payday Plug. The player performs each one by hand at the
table, in view of whoever is watching:

- A dealer’s cone of light or a camera’s neon laser sweeps the table. The art
  and the judge read the same sweep, so the light on screen is what counts.
- Out of the light is **Clean** and costs the quoted Heat. Just before the light
  arrives is **Noticed** at 1.5 times. In the light is **Caught** at twice the
  Heat, and the watcher looks harder for a while.
- Higher Heat, a caught hand and a watching pit boss make the sweep quicker.
- A pit boss on the floor adds the venue’s own Heat to any cheat that is seen,
  and nothing to a clean one.

Coin Pusher nudges keep their own Heat. The camera only adds to it.

At Vince’s table the player can lift the foil on one spot of a ticket. If his
light finds it, the player buys that ticket for 1.5 times its price.

## Complete game-script inventory

The roster above lists the 12 catalog modules. The tables below cover the
supporting GDScript files under `scripts/games/`. The Coin Pusher section also
links to its separate export verification scene.

### Shared presentation and Scratch Ticket support

| Path | Responsibility |
| --- | --- |
| `scripts/games/playing_card_renderer.gd` | Shared card face, back, rank, and suit drawing used by card games and ticket art. |
| `scripts/games/table_game_visuals.gd` | Shared room/table/dealer/patron/chip presentation and autonomous character poses for table games. |
| `scripts/games/ticket_counter_game.gd` | Shared clerk name and redemption counter for Scratch Tickets and Pull Tabs. |
| `scripts/games/scratch_tickets/scratch_ticket_background_renderer.gd` | Ticket paper, panel, and authored-region backgrounds. |
| `scripts/games/scratch_tickets/scratch_ticket_icon_renderer.gd` | Ticket symbols, numbers, cards, and mechanic-specific iconography. |
| `scripts/games/scratch_tickets/scratch_ticket_foil_renderer.gd` | Latex/foil layer rendering. |
| `scripts/games/scratch_tickets/scratch_ticket_mask.gd` | Scratch-mask mutation, interpolation, completion, and data coercion. |
| `scripts/games/scratch_tickets/scratch_ticket_region_model.gd` | Authored ticket-region normalization and geometry. |
| `scripts/games/scratch_tickets/scratch_ticket_machine_renderer.gd` | Detailed lottery/trading-card-style cabinet, lift shelf, stock glass, console, tray, waste basket, lights, and 1.5-second dispense animation. |
| `scripts/games/scratch_tickets/scratch_ticket_mask_schema.gd` | Persisted scratch-mask format and normalization. |
| `scripts/games/scratch_tickets/scratch_ticket_room_game.gd` | Room-only scratch cabinet state and readouts without the interactive game. |
| `scripts/games/scratch_tickets/scratch_ticket_counter.gd` | Cabinet queue, Vince’s purchases and wallet redemption. |
| `scripts/games/scratch_tickets/scratch_ticket_sales.gd` | Player purchases, gifts, scratching and filing. |
| `scripts/games/scratch_tickets/scratch_vending_layout.gd` | Shared slot addresses, cabinet layout and restock timing. |
| `scripts/games/scratch_tickets/scratch_mat_renderer.gd` | Scratch mat, ticket sleeves, slips, pockets, and discard presentation. |

### Pull Tab and Video Poker cabinet support

| Path | Responsibility |
| --- | --- |
| `scripts/games/pull_tab_machine_spec.gd` | Cabinet timings, action IDs, and stock dimensions shared with presentation. |
| `scripts/games/pull_tab_presentation.gd` | Cabinet display state, tray and hand views, dispense events and the portable ticket mat. |
| `scripts/games/pull_tab_renderer.gd` | Room counter, four-column dispenser, tray, stack and cash-in controls. |
| `scripts/games/pull_tab_paper.gd` | Printed ticket art, prize chart, peeling windows and payment slips. |
| `scripts/games/pull_tab_room_game.gd` | Room-only Pull Tab cabinet state and readouts. |
| `scripts/games/video_poker_room_source.gd` | Room-only Video Poker cabinet state and readouts without loading playable poker. |
| `scripts/games/video_poker_renderer.gd` | Three-cabinet video-poker glass, paytable, cards, holds, controls, ritual state, and result presentation. |

### Slot support

Reel Nudge appears during paid manual spins that roll a near miss or a natural bonus. The bonus coin peeks into the last reel during the slow roll. Let it ride to keep the original result with no Heat. At the bell, Spin lights up as Nudge. Press it or tap the last reel to lock in the cabinet bonus. If a second bell offers a Shove, use that same button again. Fast Stop stays available beside it. An early or late press busts even a natural bonus. Pressing adds Heat and a miss adds another 10 before modifiers. There is no second wager. Play the actual Pinball board or Buffalo feature for winnings. Guaranteed awards, free spins, autoplay and challenges that disable cheats skip the nudge.

The cabinet announces each bonus after the reels settle. Buffalo shows the award and the goal before Auto takes the first free spin or respin. Pinball shows the ball count, with Launch and Flip Both in the Spin position.

Buffalo counts paid spins separately for each cabinet and bet. A feature starts within 45 paid spins. A Grand still requires the cabinet’s jackpot rules.

| Path | Responsibility |
| --- | --- |
| `scripts/games/slots/slot_room_game.gd` | Slot room state and previews before the playable cabinet loads. |
| `scripts/games/slots/slot_wagers.gd` | Wager checks, replay, handpays, active items and autoplay updates. |
| `scripts/games/slots/slot_token.gd` | Bell timing, input tolerance and bonus placement. |
| `scripts/games/slots/slot_nudge_renderer.gd` | Bonus coin and final reel travel during a tease. |
| `scripts/games/slots/slot_plug.gd` | Payday Plug charge, paying bands and breaker. |
| `scripts/games/slots/slot_tray.gd` | Coin-return tray for large wins. |
| `scripts/games/slots/slot_heat.gd` | Shared nudge Heat rules for previews and settlement. |
| `scripts/games/slots/slot_bonus_recovery.gd` | Read-only compatibility projection for persisted bonus state. |
| `scripts/games/slots/slot_catalog.gd` | Cabinet skins and lookup of math, cabinet and bonus variants. |
| `scripts/games/slots/slot_definition_cache.gd` | Immutable content-derived definitions shared by matching cabinets. |
| `scripts/games/slots/slot_machine_generator.gd` | Deterministic cabinet generation from run and environment RNG. |
| `scripts/games/slots/slot_machine_state.gd` | Canonical persistent machine schema, fixed bet ladder, selected bet, and active bonus state. |
| `scripts/games/slots/slot_resolver.gd` | Spin and nudge resolution, payout attribution, economy changes, feature opening/steps, and animation plans. |
| `scripts/games/slots/slot_family_pinball.gd` | Pinball reel rules, payouts, and feature-runtime adapter. |
| `scripts/games/slots/slot_family_buffalo.gd` | Buffalo ways, free games, Hold and Spin, wheel/monster paths, Gold Buffalo conversion, meters, and jackpots. |
| `scripts/games/slots/slot_presentation.gd` | Normalized surface-state projection. |
| `scripts/games/slots/slot_renderer.gd` | Procedural cabinet, reels, feature board, meters, and celebration drawing. |
| `scripts/games/slots/slot_rng_math.gd` | Stateless deterministic weighted picks and reel/grid math. |
| `scripts/games/slots/pinball/pinball_board.gd` | Compiled pinball board model. |
| `scripts/games/slots/pinball/pinball_boards.gd` | Authored board definitions and compiler entry. |
| `scripts/games/slots/pinball/pinball_feature.gd` | Feature lifecycle and slot-family bridge. |
| `scripts/games/slots/pinball/pinball_items.gd` | Pinball item hooks and modifiers. |
| `scripts/games/slots/pinball/pinball_sequencer.gd` | Feature event ordering and presentation sequence. |
| `scripts/games/slots/pinball/pinball_sim.gd` | Deterministic pinball feature simulation. |

### Craps support

| Path | Responsibility |
| --- | --- |
| `scripts/games/craps/craps_rules.gd` | Table rules, wager validation, roll resolution, odds, payoffs, and refund behavior. |
| `scripts/games/craps/craps_surface_view_model.gd` | Player-safe table and wager presentation model. |
| `scripts/games/craps/craps_felt_layout.gd` | Table wager placement and drag/drop geometry. |
| `scripts/games/craps/craps_practice_table.gd` | Guided casino, street and practice tables. Quick bets stage Pass Line, Field, or Any 7 at 1, 2, or 5 times the table minimum. A side bet adds the minimum Pass Line stake when the player needs a line wager to shoot. The cards show actual or hypothetical results after each roll. Felt taps and drags still stage editable wagers. Patrons talk when selected. |
| `scripts/games/craps/craps_shooter_motion.gd` | Animated paired dice throws using the host’s settled faces. |
| `scripts/games/craps/craps_table_guide.gd` | Next-roll goals and results. Profit excludes returned stakes and bets still in play. |

### Shared cheat support

| Path | Responsibility |
| --- | --- |
| `scripts/games/cheats/sight.gd` | Dealer light and camera laser: sweep, judging and drawing. |
| `scripts/games/cheats/sleight.gd` | Heat quotes, verdicts and the result of one hands-on cheat. |
| `scripts/games/cheats/chip_swap.gd` | The bet on the felt. Its arrows set a wager before the deal and slip chips on or off after it. |
| `scripts/games/cheats/card_marks.gd` | Nicked cards that stay marked through every deal and shuffle. |
| `scripts/games/cheats/shuffle.gd` | The visible shuffle and cut that every card table uses. |
| `scripts/games/cheats/pocket_dice.gd` | One-use 4, 5 and 6 dice for both dice games. |
| `scripts/games/cheats/coin_flood.gd` | Coin-return flood for large Slot wins. |
| `scripts/games/baccarat/tricks.gd` | Marking and following the slug in Baccarat. |
| `scripts/games/bar_dice/tricks.gd` | Hand shake, pinned die and pocket dice in Bar Dice. |
| `scripts/games/craps/craps_tricks.gd` | Slide Shot and pocket dice in Craps. |
| `scripts/games/roulette/clock.gd` | Clock the Wheel and its late-bet slice. |
| `scripts/games/roulette/nudge.gd` | Wheel nudge. |
| `scripts/games/roulette/late_chip.gd` | Past-posting slides. |
| `scripts/games/video_poker/stuck_hold.gd` | A HOLD key welded down between deals. |
| `scripts/games/video_poker/payout_glitch.gd` | Repeating a payout until the screen dies. |
| `scripts/games/pull_tab_penlight.gd` | Reading sealed stacks by penlight. |
| `scripts/ui/tickets/vince_peek.gd` | Lifting the foil on a ticket Vince still owns. |

### Claw Machine support

| Path | Responsibility |
| --- | --- |
| `scripts/games/claw_machine/claw_variants.gd` | Cabinet variants, seeded prize placement, rotating stock, and variant layouts. |
| `scripts/games/claw_prizes.gd` | Stable saved prize IDs and inventory artwork preparation. |
| `scripts/games/claw_machine/claw_motion.gd` | Suspended claw and prize movement. |
| `scripts/games/claw_machine/claw_cheats.gd` | Relay, breaker, cabinet lean and tilt alarm rules. |
| `scripts/games/claw_machine/claw_cheat_art.gd` | Relay, lean gauge, camera and breaker drawing. |
| `scripts/games/claw_machine/claw_cabinet_geometry.gd` | Cabinet projection and depth geometry. |
| `scripts/games/claw_machine/claw_cabinet_skin.gd` | Materials, lighting, trim, and physical control appearance. |
| `scripts/games/claw_machine/claw_machine_art.gd` | Cabinet, playfield, and control drawing and hit regions. |

### Coin Pusher support

| Path | Responsibility |
| --- | --- |
| `scripts/games/coin_pusher/coin_pusher_live_session.gd` | Live cabinet session, bounded scheduling, snapshot publication, and settle handling. |
| `scripts/games/coin_pusher/coin_pusher_renderer.gd` | Cabinet/body projection, retained layers, live-body batches, and visual effects. |
| `scripts/games/coin_pusher/pusher_cabinet.gd` | Cabinet controls, side drains, cup lights and replay feedback, prize arrivals, vault doors and directional nudges. |
| `scripts/games/coin_pusher/pusher_camera.gd` | Camera that films the nudge button and adds Heat to a seen nudge. |
| `scripts/games/coin_pusher/coin_pusher_solver.gd` | Authoritative deterministic fixed-point body solver. |
| `scripts/games/coin_pusher/coin_pusher_solver_api.gd` | Stable native/fallback solver facade. |
| `scripts/games/coin_pusher/coin_pusher_static_cache_canvas.gd` | Retained static cabinet layer. |
| `scripts/games/coin_pusher/coin_pusher_hardware_cache_canvas.gd` | Retained hardware/apparatus layer. |
| `scripts/games/coin_pusher/jackpot_ridge.gd` | Jackpot Ridge goals, apparatus, and variation behavior. |
| `scripts/games/coin_pusher/vault_drop.gd` | The Vault Drop goals, door/vault actions, and variation behavior. |
| `tests/coin_pusher/coin_pusher_export_parity_runner.tscn` | Standalone Native/Web solver parity replay. |

Run the parity scene directly from a development project:

```powershell
godot --headless --path . res://tests/coin_pusher/coin_pusher_export_parity_runner.tscn
```

To test an exported runtime, use a disposable project under the guarded QA workflow.
Set `run/main_scene` to the parity scene and duplicate the Windows or Web preset.
In the diagnostic preset, remove the `tests/*` and `tests/**` export exclusions
and add `tests/coin_pusher/coin_pusher_export_parity_input.json` to the include filter.
Export that preset directly with Godot. The release packager enforces the test
exclusion. Compare the `COIN_PUSHER_EXPORT_PARITY_RESULT=` console records across
targets. The Web page also exposes the result as `window.BTHCoinPusherParity`.

## Game data inventory

| Path | Responsibility |
| --- | --- |
| `data/games/games.json` | Twelve production definitions, module paths, catalog actions, game tuning, and machine variations. |
| `data/games/scratch_tickets.json` | The seven ticket identities, mechanics, weighted prizes, art tuning, and RTP bands. |
| `data/games/scratch_ticket_regions.json` | Ticket scratch/print region geometry. |
| `data/games/scratch_print_catalog.json` | Collectible scratch print definitions and set membership. |

The [Bar Dice](../../scripts/core/bar_dice_ritual_projection.gd) and
[Rourke duel](../../scripts/core/casino/grand_casino_duel_ritual_projection.gd)
displays derive their phases from the live game state.

## Release boundary

See [TODO.md](../../TODO.md) for placement and release work. Room placement
governs where the catalog games appear. Final packaging and publication remain
explicit owner actions.
