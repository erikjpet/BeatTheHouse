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
| `bar_dice` | Bar Dice | `scripts/games/bar_dice.gd` | High Five. Roll five dice up to three times against one regular. Tap to change holds. Stand keeps your score while the other player finishes. Higher total wins. Cash out after each win or risk the prize against the next player for double. Payouts include the original bet (2x, 4x, 8x). Ties return the stake. Load a five or palm a six to change your lowest die and stand. Both tricks draw heat. |
| `blackjack` | Blackjack | `scripts/games/blackjack.gd` | Finite-shoe blackjack with hit, stand, split, double, surrender, insurance/side bets, patrons and dealer automation, count challenge, hole-card peek, surveillance response, and the five-hand Rourke duel host. |
| `baccarat` | Baccarat | `scripts/games/baccarat.gd` | Mini-baccarat/Punto Banco with Player, Banker, Tie, and pair bets; mandatory third-card rules; commission; finite shoe state; squeeze reveal; shoe reading; and edge sorting. |
| `craps` | Craps | `scripts/games/craps.gd` | Casino and street tables with 40 reachable wager types, point/on-off state, working and hopping bets, take-down and pass-dice flows, interruption/refund state, dice setting/switching, derived house edges, and million-roll verification. |
| `roulette` | Roulette | `scripts/games/roulette.gd` | Deterministic wheel/ball resolution, inside and outside chip placement, recent history, payout choreography, wheel-bias reading, and timed past posting. |
| `crew_draw_poker` | Back-Room Hold'em | `scripts/games/crew_draw_poker.gd` | Six-handed no-limit Texas Hold'em with blinds, four betting streets, shared community cards, side-pot conservation, dealer/card/chip choreography, five poker nights, and seven persistent Crew opponents. Opponents act automatically at readable, irregular intervals. Confidence, worry, scared, neutral, and pushy tells reflect both hand pressure and personality but can be masked or false; the player can also project a tell. Folded player cards leave only through the dealer/muck animation and are then hidden. |
| `video_poker` | Video Poker | `scripts/games/video_poker.gd` | Three authored cabinets: 9/6 Jacks or Better (one hand), Double Deuces/Deuces Wild (two hands), and Triple Double Bonus/Double Double Bonus (three hands). Supports 1-5 coins, cabinet denominations/paytables, hold/draw, max-coin royal treatment, bounded double-up, recommendations, and the mark-holds/holdout action. |
| `claw_machine` | Claw Machine | `scripts/games/claw_machine.gd` | Last Stop Claw, Lucky Orbit, and The Count Room use seeded prize stock, manual aiming and drops, physical prize carry, and persistent cabinet state. Rock and hold interactions can draw the cashier’s attention. |
| `coin_pusher` | Quarter Falls | `scripts/games/coin_pusher.gd` | Three deterministic cabinets-Quarter Falls, Jackpot Ridge, and The Vault Drop-with live shelves/trays, carriage and nozzle controls, cups, heavy prizes, cabinet-specific goals/actions, persisted bodies and rewards, advantage nudges, alarms/Heat, conservation checks, and native/Web solver parity. |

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
| Pull Tabs | `buy_tab` | `tab_detector_scan` |
| Slots | `spin` | `counterfeit` |
| Bar Dice | `roll` | `loaded_toss`, `palmed_swap` |
| Blackjack | `play_basic` | `peek_hole_card`, `count_cards` |
| Baccarat | `deal_baccarat` | `read_baccarat_shoe`, `edge_sort` |
| Craps | `roll_craps`, `take_down_craps_bet`, `pass_craps_dice` | `dice_setting`, `dice_switching` |
| Roulette | `spin_roulette` | `read_wheel_bias`, `past_post` |
| Back-Room Hold'em | `deal` | No catalog cheat; reading opponents and projecting tells happen on the surface |
| Video Poker | `draw` | `mark_holds` |
| Claw Machine | `claw_play`, `claw_drop`, `claw_carry`, `claw_settle`, `claw_forfeit` | `claw_rock`, `claw_hold` |
| Coin Pusher | `drop_quarter` | `nudge_machine` (tap, shove, or slam toward left, right, or front) |

## Complete game-script inventory

The roster above lists the 12 catalog modules. The tables below cover the 56
supporting GDScript files under `scripts/games/`. The Coin Pusher section also
links to its separate export verification scene.

### Shared presentation and Scratch Ticket support

| Path | Responsibility |
| --- | --- |
| `scripts/games/playing_card_renderer.gd` | Shared card face, back, rank, and suit drawing used by card games and ticket art. |
| `scripts/games/table_game_visuals.gd` | Shared room/table/dealer/patron/chip presentation and autonomous character poses for table games. |
| `scripts/games/scratch_tickets/scratch_ticket_background_renderer.gd` | Ticket paper, panel, and authored-region backgrounds. |
| `scripts/games/scratch_tickets/scratch_ticket_icon_renderer.gd` | Ticket symbols, numbers, cards, and mechanic-specific iconography. |
| `scripts/games/scratch_tickets/scratch_ticket_foil_renderer.gd` | Latex/foil layer rendering. |
| `scripts/games/scratch_tickets/scratch_ticket_mask.gd` | Scratch-mask mutation, interpolation, completion, and data coercion. |
| `scripts/games/scratch_tickets/scratch_ticket_region_model.gd` | Authored ticket-region normalization and geometry. |
| `scripts/games/scratch_tickets/scratch_ticket_machine_renderer.gd` | Detailed lottery/trading-card-style cabinet, lift shelf, stock glass, console, tray, waste basket, lights, and 1.5-second dispense animation. |
| `scripts/games/scratch_tickets/scratch_ticket_mask_schema.gd` | Persisted scratch-mask format and normalization. |
| `scripts/games/scratch_tickets/scratch_ticket_room_game.gd` | Room-only scratch cabinet state and readouts without the interactive game. |
| `scripts/games/scratch_tickets/scratch_vending_layout.gd` | Shared slot addresses and layout for the cabinet and its touchscreen. |
| `scripts/games/scratch_tickets/scratch_mat_renderer.gd` | Scratch mat, ticket sleeves, slips, pockets, and discard presentation. |

### Pull Tab and Video Poker cabinet support

| Path | Responsibility |
| --- | --- |
| `scripts/games/pull_tab_machine_spec.gd` | Cabinet timings, action IDs, and stock dimensions shared with presentation. |
| `scripts/games/pull_tab_renderer.gd` | Room counter, four-column dispenser, tray, stack and cash-in controls. |
| `scripts/games/pull_tab_paper.gd` | Printed ticket art, prize chart, peeling windows and payment slips. |
| `scripts/games/pull_tab_room_game.gd` | Room-only Pull Tab cabinet state and readouts. |
| `scripts/games/video_poker_room_source.gd` | Room-only Video Poker cabinet state and readouts without loading playable poker. |
| `scripts/games/video_poker_renderer.gd` | Three-cabinet video-poker glass, paytable, cards, holds, controls, ritual state, and result presentation. |

### Slot support

Reel Nudge moves a coin past a spring pin on the middle reel. Wait for the gold center to cross the pin, then tap the reels or press Nudge. Either direction counts. Watching the coin and backing out are free. Pressing costs the selected stake and freezes the contact point. The pin strikes, then the reels snap back to show the result. A center hit starts the cabinet's bonus at that stake. Pinball opens its own board. Buffalo Heritage grants free games. Ways and Link Arena draw from their usual mix of free games, Hold and Spin and the trophy pick. Winnings come from playing the bonus. The blue rim returns the bet. A miss loses it. Every press raises Heat before modifiers. A miss adds another 10 Heat. Reel Nudge recharges after eight paid spins. A forced near miss from Lucky Reel Grease recharges it early. Free games, autoplay and an outstanding jackpot handpay block the cheat.

Buffalo counts paid spins separately for each cabinet and bet. A feature starts within 45 paid spins. A Grand still requires the cabinet’s jackpot rules.

| Path | Responsibility |
| --- | --- |
| `scripts/games/slots/slot_room_game.gd` | Slot room state and previews before the playable cabinet loads. |
| `scripts/games/slots/slot_token.gd` | Coin motion, contact grading and cooldown. |
| `scripts/games/slots/slot_nudge_renderer.gd` | Spring pin, timing sights and contact feedback. |
| `scripts/games/slots/slot_heat.gd` | Shared nudge Heat rules for previews and settlement. |
| `scripts/games/slots/slot_bonus_recovery.gd` | Read-only compatibility projection for persisted bonus state. |
| `scripts/games/slots/slot_catalog.gd` | Formats, families, math/cabinet/bonus variants, symbols, and content lookup. |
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

### Claw Machine support

| Path | Responsibility |
| --- | --- |
| `scripts/games/claw_machine/claw_variants.gd` | Cabinet variants, seeded prize placement, rotating stock, and variant layouts. |
| `scripts/games/claw_prizes.gd` | Stable saved prize IDs and inventory artwork preparation. |
| `scripts/games/claw_machine/claw_motion.gd` | Suspended claw and prize movement. |
| `scripts/games/claw_machine/claw_cabinet_geometry.gd` | Cabinet projection and depth geometry. |
| `scripts/games/claw_machine/claw_cabinet_skin.gd` | Materials, lighting, trim, and physical control appearance. |
| `scripts/games/claw_machine/claw_machine_art.gd` | Cabinet, playfield, and control drawing and hit regions. |

### Coin Pusher support

| Path | Responsibility |
| --- | --- |
| `scripts/games/coin_pusher/coin_pusher_live_session.gd` | Live cabinet session, bounded scheduling, snapshot publication, and settle handling. |
| `scripts/games/coin_pusher/coin_pusher_renderer.gd` | Cabinet/body projection, retained layers, live-body batches, and visual effects. |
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
