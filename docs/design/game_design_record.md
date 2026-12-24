# Beat the House · Game design record

**Product owner · Erik** · [Architecture](../architecture.md) · [Release history](../../CHANGELOG.md) · [Backlog](../../TODO.md)

These are the design rules for the Windows and Web **source in this checkout**.
The [changelog](../../CHANGELOG.md) distinguishes development changes from the
[0.6.2 download](https://github.com/erikjpet/BeatTheHouse/releases/tag/v0.6.2).
The [December feature assessment](feature_completeness.md) records evidence
from the [original audit](https://github.com/erikjpet/BeatTheHouse/tree/25096717e312e9e30b39914c4f792748b38a829f)
through [6c56a9245](https://github.com/erikjpet/BeatTheHouse/commit/6c56a924510955f5e3a4c84458c8908b7e6346a9).
Keep that historical scope separate from later rule changes here.

## The run

The player is a gambler moving through a pixel-art casino town. They choose where to go, what they can afford to risk, who to trust and when to walk away. The game is single-player. It simulates wagers with game currency and offers no cash prizes or purchases that affect the odds. The same seed and sequence of game decisions should reproduce the simulation. Input, animation and sound can reveal an outcome without drawing it again.

| Decision | Current rule and its consequence | Implementation authority |
| --- | --- | --- |
| Starting a run | A regular run uses a seed and starting conditions. Home and challenge choices can affect funds, inventory and opportunities. The Daily Challenge derives its seed from the full local date. The tutorial guides a real run. Practice creates its own run and excludes profile statistics. | `run_generator.gd`, `rng_stream.gd`, `tutorial_flow.gd`, [daily start](../../scripts/ui/foundation/session/run_start.gd), [practice](../../scripts/ui/foundation/menus/practice.gd) |
| Choosing a goal | Act 1 has three recorded victory routes. Earn Linda’s Gold Players Card cashout, survive Rourke’s showdown, or finish the Crew heist. The player can lose through exhausted funds with no recovery, being stranded, police capture, being taken out back or abandonment. Paid rounds and redeemable assets matter to terminal evaluation. | `RunState.TERMINAL_VICTORY_ROUTE_DEFINITIONS`, `run_terminal_evaluator.gd`, `profile_inventory.gd` |
| Money and risk | Cash bankroll, the Grand’s chip rack and persistent Home gold serve different purposes. Preserve the currency on quotes, wagers, receipts and repayments. Loans buy time at a cost. Optional cheats and advantages change information or outcomes in game-specific ways. Heat, observers, evidence and consequences make their risks legible. | `run_action_service.gd`, `cage_economy_model.gd`, `sight.gd`, `item_effect.gd`, `data/debt/lenders.json` |
| Time and state | Travel, actions, services, debt and opening hours have distinct clocks and consequences. A venue can close, a commitment can expire, and a paid table can still owe the player settlement. Traveling across midnight or continuing a run must apply each consequence once. | `environment_hours.gd`, `scenario_venue_cycle.gd`, `crew_delivery_schedule.gd`, `run_state.gd` |
| Learning and control | The menu offers normal play, challenges, guided play and practice. Room objects support use, inspection and blocked states. Reduced motion, audio calm, contrast, text and UI size, small-screen mode, object guides and coach preferences persist. The base canvas is 1280 × 720 with pointer/touch support. | `foundation_screen_builder.gd`, `pixel_scene_canvas.gd`, `talk_dock.gd`, `user_settings.gd`, `project.godot` |
| Saving and finishing | Continue restores the run, including committed purchases, paid games and travel handoffs. Run saves, player settings, career history and the Home collection have different owners. A victory can grant rewards and write a versioned Act 2 handoff with route, bankroll band and story flags. The Crew route has its own payload. Act 2 itself remains deferred. | `save_service.gd`, `run_save_codec.gd`, `meta_collection_service.gd`, `RunState.act_two_seam_payload` |

Find the named modules under [core](../../scripts/core/), [games](../../scripts/games/)
and [UI](../../scripts/ui/). The [architecture guide](../architecture.md#where-to-make-a-change)
identifies which component owns each kind of change.

## The twelve games

The [catalog](../../data/games/games.json) names the [module](../../scripts/games/)
for each simulation. Venue, seed, challenge, invitation and scenario can
determine availability. Practice can supply gear, opponents or currency the
player would otherwise have to earn. Cabinet variants, slot bonuses and
story encounters count under their base game.

| Game | What the player decides and what the game preserves | Qualification or polish |
| --- | --- | --- |
| Scratch Tickets | Buy a particular physical copy, pick it up, scratch, keep, sell or redeem it. The prize is fixed at issue. Seven base games and five additional print identities supply twelve named titles across the pack catalog. Cabinet stock, queue Heat, print identity and unpaid winnings outlive the reveal. | Follow one purchase from a real cabinet to a single payout or sale and through Continue. See the collection rules below. |
| Pull Tabs | Buy from a finite deal, peel the windows, sort tickets and redeem winners. A detector or rare glimmer can inform a decision without changing the ticket. | Keep the remaining deal, paid ticket and redemption state consistent when leaving the dispenser mid-action. |
| Slots | Choose a wager on a Pinball or Buffalo cabinet. Three formats per family shape play. Autoplay and nudge share the wager rules. Pinball has a timed board. Buffalo includes ways, free games and Hold & Spin. | Ordinary paid spins use 100% of the authored reel weights. Foil Sleeve adds 6 and Mags’ Lined Sleeve adds 7 percentage points to the weight multiplier for regular wins and smaller returns. Feature Magnet starts that multiplier at 35%. Free spins and feature odds keep their own rules. |
| Bar Dice | In High Five, roll five dice against one regular. You can keep or release any die. After three throws, the higher total wins. Stand lets the rival finish. | Beat one regular for twice the bet. Cash out or risk that prize for 4x, then 8x. A tie returns the stake and keeps the same opponent. The opener rotates after a loss or cash-out. |
| Blackjack | Play a finite shoe with hit, stand, eligible double, split and surrender, a 3:2 natural and configured side bets. Counting and peeking interact with surveillance. | Hold Peek and release when the eye beside the card closes. Drag off to cancel. The [lesson](../../data/tutorial/lessons.json) checks that the player used the [peek](../../scripts/games/blackjack/peek.gd). Committed bets survive reveals and Continue. |
| Baccarat | Bet Player, Banker, Tie or a pair. Mandatory third-card rules settle the hand. Banker commission, squeeze, marked cards and the slug cut affect what the player sees or earns. | Some optional side-wager hooks lack an ordinary venue that enables them. Keep them out of advertised features until that entry is identified. |
| Craps | Casino and Back Alley street play support come-out and point play, line/odds/proposition bets, working stakes, take-down and interruption handling. The normal tables now open on the guided felt. The full wager controls remain accessible. The venue determines chips or bankroll. | Patron controls and Auto throw belong to practice. The Windows throw/payout timing issue remains open. See the [feature completeness report](feature_completeness.md) for verification. |
| Roulette | Place inside or outside bets on generated double-zero tables, clock the ball, nudge the wheel and risk past posting. Reveal, settlement and recent history refer to the same spin. | The resolver supports single zero and la partage. An authored ordinary table offering them still needs evidence. |
| Back-Room Hold’em | Enter the invitation/trust-gated game. Six-handed no-limit Hold’em uses blinds, four betting streets, side pots, autonomous opponents and fallible tells across five night setups. | The internal ID `crew_draw_poker` and an older turn engine have compatibility consumers. Keep hidden cards private and conserve the pots. |
| Video Poker | Three cabinets offer single-hand Jacks or Better, two-hand Double Deuces and three-hand Triple Double Bonus. Set coins, deal, hold and draw, with recommendation support, bounded double-up, a stuck HOLD key and a payout glitch. | Preserve max-coin paytables, funding and the ordering of replacement cards and payout. |
| Claw | Last Stop Claw, Lucky Orbit and The Count Room charge $5 per attempt. Aim, drop, carry and settle. Moving prizes and chute rules distinguish cabinets. A camera films anyone who leans on the cabinet or holds the relay. | Claw is available in seeded rooms and practice in the development version. The 0.6.2 download has eleven games. |
| Coin Pusher | Quarter Falls, Jackpot Ridge and The Vault Drop use persistent beds, physical drops, nozzles, cups, heavy prizes and distinct goals. The tray establishes what can be collected. | The native implementation and GDScript support share a solver contract. A parity scene exercises that contract. The standalone parity replay lives under `tests/coin_pusher/`. Distribution exports exclude the replay and fixture. |

Numbers betting belongs to the [bookmaker event](../../scripts/core/town/numbers_model.gd).
Mags’ rig is a no-stakes practice interaction. Rourke’s duel, Street Craps and
slot bonuses reuse existing game families. See [room interactions](../../scripts/ui/foundation/rooms/)
and [practice entry](../../scripts/ui/foundation/menus/practice.gd).

### Finding the games in an ordinary run

| Venue or unlock | Authored availability before challenge and scenario overrides |
| --- | --- |
| Gas Station Casino, Bar, Jazz Club | Gas requires Scratch Tickets and Pull Tabs. When both optional cabinets occupy the floor, the Scratch Tickets rack stays visible and Nell sells Pull Tabs at her counter. The Bar and Jazz Club also require Pull Tabs. Other Bar slots draw from its pool, which includes Bar Dice, Slots and Coin Pusher. Luke’s Dive Bar also has its own playable 8-ball table. |
| Kitty Cat Lounge, Delta Queen | The Lounge requires Roulette and Bar Dice. The Queen requires Blackjack and Roulette. Extra cabinets can vary by seed. |
| Grand Main Floor, High-Limit Room | The Main Floor requires Slots, Video Poker, Coin Pusher, Blackjack and Craps. High-Limit requires Blackjack, Baccarat, Roulette, Craps and Coin Pusher. The door accepts Silver access or the default $60 cash buy-in. During Rourke’s active summoning, the encounter controls the doors. |
| Corner Store, Beach, Sal’s Pawn Shop | Each has one seeded cabinet slot that can draw Slots, Video Poker, Coin Pusher or Claw. A QA visit to one seed cannot establish all four cabinets. |
| The Punchline, Back Alley | The Crew Back Room requires Back-Room Hold’em. The hidden casino door requires current Made standing or a Rook escort. Street Craps belongs to an alley scenario. The default alley game pool is empty. |

The [venue catalog](../../data/environments/archetypes.json) distinguishes required
games from candidates for a seeded slot. Record the venue, seed, challenge and
unlock state when reporting ordinary play.

### Luke’s Dive Bar and 8-ball

Pool is a room activity separate from the twelve registered simulations. In ordinary Bar play, select the pool table or a visiting challenger in the panorama. Select again or press the confirm key once the table is focused to open the close-up. Mouse and touch both support shooting gestures. Free play is available at the table with no stake. [Room entry](../../scripts/ui/pixel_scene_canvas.gd) · [Table controls](../../scripts/ui/dive_bar/bar_pool_view.gd)

| Mode | Rules and stakes |
| --- | --- |
| Head-to-head 8-ball | The break leaves the table open and respots a pocketed 8. After the break, the first legal pot assigns solids and stripes. Clear your group before pocketing the 8 in any pocket. A scratch, illegal first contact or failure to pocket a ball or reach a rail after contact gives the other side ball in hand. An early or fouled 8 loses the rack. |
| Ordinary cash match | Red or Mae offers a rack on roughly two in five seeded visits outside Pool Night. Opening quotes are $10, $15 or $20. Negotiate in $5 steps, from a $5 minimum up to the regular’s limit. Accepting debits your stake once. A win pays the two-stake pot, a loss consumes your stake, and departing the venue during an active rack forfeits it. A settled match can lead to a rematch. |
| Pool Night | A weighted Bar scenario brings Mara’s invitation and free sign-up at the table. Beat Dot in the semifinal and then Red or Mae in the final. The bracket is single-elimination and belongs to that venue opening. Winning awards the Champ Trophy once for a run that does not already carry it. Carrying the trophy adds ten percentage points to ticket-machine restock chance from the award onward. |

Paid racks and bracket rounds checkpoint their phase and table state, including a stroke in motion. Reopening the table can restore that checkpoint. The scripted pool check seeds Bar rooms and finishing shots and exercises restored settlement through a serialized RunState. It also checks the free bracket, cash buy-in, pot, rematch, departure forfeiture and trophy restock. The canvas check exercises room focus and pointer/touch gestures. These cases leave fresh-run scenario discovery, an exported browser refresh during pool, and physical touchscreen usability open. [8-ball rules](../../scripts/ui/dive_bar/bar_pool_match.gd) · [Cash matches](../../scripts/core/bar_pool_wager.gd) · [Bracket](../../scripts/core/bar_pool_night.gd) · [Pool checks](../../tests/test_pool_night.gd) · [Canvas and input](../../tests/test_liveness.gd)

### What the game checks establish

The twelve-game room check uses real fixture activation, including Nell’s attached Pull Tabs action when both optional Gas Station cabinets fill the floor. It commits the Gas Station journey from Back Alley through the normal travel controls. It installs authored room or layer fixtures elsewhere and seeds starting funds. That isolates fixture publication and input from route economics, Crew trust and High-Limit entry. The [room check](../../tests/test_room_games.gd) and [travel check](../../tests/test_travel.gd) cover these different boundaries.

| Cases | Entry and continuity evidence |
| --- | --- |
| Scratch Tickets and Pull Tabs | The normal Gas Station room opens both modules. Settlement checks cover counter cash-in while another copy is unfinished. The scratch binder and wallet checks follow owned copies, partial scratches, redeemed winners and repeat claims. These focused checks include controlled stock and inventory, so they do not measure a natural queue or a player’s understanding of it. |
| Slots, Video Poker and Coin Pusher | The Main Floor supplies all three fixtures. The travel test saves a paid Slot spin after a real journey and verifies the checkpoint in a fresh process. The money suite compares uninterrupted play and restored settlement and waits for a durable Coin Pusher bed checkpoint. A solver replay exercises the native/fallback contract independently of floor access. |
| Bar Dice and Roulette | The Lounge offers both at normal fixtures. The money suite checks their restored settlement. A seeded Lounge fixture does not establish a full city route or the reachability of optional Roulette house rules. |
| Blackjack, Craps and Baccarat | Blackjack and Craps open from Main Floor fixtures. The Baccarat fixture uses the High-Limit Room. Separate checks exercise the High-Limit door after a Cage visit and a restored paid Craps roll. The Grand routes Blackjack, Baccarat, Roulette, Craps, Video Poker, Pull Tabs and Bar Dice through chips when used there. |
| Back-Room Hold’em and Claw | Hold’em opens from the Crew Back Room fixture. The room test supplies access. The [Crew player](../../tests/ending_solvers/crew_heist_solver/) earns access through public controls. A seeded ordinary Corner Store fixture opens Claw. The room check pays for an attempt, continues the saved room and activates the same cabinet again to compare variant, attempt, phase and bankroll. |

[Room entry and paid Claw check](../../tests/test_room_games.gd) · [Money and custody cases](../../tests/test_money_roundtrip.gd) · [Paid Craps fixture](../../tests/test_craps_live_table.gd) · [Scratch binder](../../tests/test_scratch_master_binder.gd)

## The town, the Crew and the Grand

| System | Decision in force | Evidence and limits |
| --- | --- | --- |
| Map and travel | Discovery, locks, hours, money and risk determine where the player can go. The 3D map previews the selected route. Confirmation commits the trip and hands off once at arrival. The game supports walking, buses, cabs and eligible offered rides. | `world_map.gd`, `foundation_travel_view_model.gd`, `travel_cinematic_overlay.gd`. The receipt preserves endpoints, fare, time, mode and venue path. The recap draws stop-to-stop segments. Exact historical street turns would require a new persistence decision. |
| Rooms and scenarios | Rooms bind people, events, games and exits to authored positions. A location can roll an empty scenario. Scheduled venues retire scenarios at closing and choose again at reopening. A 24-hour venue clears at 02:30 and selects at 04:00. A new cycle preserves earned rewards, paid games and Crew obligations. | `environment_instance.gd`, `environment_slot_binder.gd`, `scenario_venue_cycle.gd`. Placement mode is an authoring workflow. A player uses the finished room to find and act on objects. |
| Characters and town | Weather, happenings, travelers, rumors, reputation and police sweeps connect venues. Actors have authored roles, dialogue, chains and conditional offers. A recurring offer uses a saved character-and-cycle roll. Re-entering the room preserves the decision. | `town_state.gd`, `town_network.gd`, `police_sweep_model.gd`, `character_offer_model.gd`, `data/story/character_chains.json`. The design casts the player as a patron interacting with the staff. |
| Crew | Meet contacts, build trust, incur or repay favors, move packages, work jobs, recruit, play Numbers and coordinate actions. Heist preparation can lead to The Count and its aftermath, including the Turn. The active release list contains The Count. | `crew_run_facade.gd`, `delivery_run_model.gd`, `crew_turn_model.gd`, `data/crew/heist.json`. The Whale Game has authored data and implemented phases. Its normal release route and the full trust climb await Erik’s decision. |
| The Grand | Main Floor, High-Limit Room, Back Room and Cage share progress and attention. Linda handles chip services, markers and sequential card claims. Clean play opens the Gold cashout. When Rourke calls, the player can play five of 24 tricks or skip to the search. A five-hand blackjack duel follows if the player clears the search. | `grand_casino_run_facade.gd`, `grand_casino_showdown_model.gd`, `grand_casino_duel_model.gd`. Preserve currency conversions, access conditions, duel payout and a single terminal reward. |
| Home and persistence | Housing supplies storage and loadout capacity. Players collect, display, trade up, pawn and carry eligible items. Run reservations, terminal claims, career history and discovery survive through their respective stores. Practice grants do not count as normal progression. | `meta_collection_service.gd`, `profile_inventory.gd`, `sealed_container_carry.gd`, `sal_ticket_stock.gd`. Local collection is functional. External inventory and market ownership are deferred. |
| Tickets and trade | Each copy has identity, edition, serial, custody and a hidden prize. Vince’s market uses public information. Packs yield two distinct prints, bundles two packs and an item, boosters four packs and an item with a foil guarantee. The wallet and Home mat open products. The binder records progress and a player can frame or carry selected copies. | `scratch_pack_series.gd`, `scratch_ticket_market.gd`, `scratch_ticket_trade.gd`, `scratch_ticket_desk.gd`. Preserve exact copy identity across issuance, a winning reveal, sale, redemption, filing, loss and return. |
| Presentation and audio | Idle animation continues with a stationary pointer, including in placement mode. Reduced motion and muted audio must leave actions and results understandable. Authored stems, adaptive music, table cues and physical opening sounds serve distinct roles. The voice guide distinguishes house hospitality from street dialogue. | `game_surface_canvas.gd`, `pixel_scene_canvas.gd`, `procedural_music_player.gd`, `sfx_player.gd`, `data/audio/music_manifest.json`. Some tracks carry delivery-fixture names. Confirm selection and delivery per platform before assigning them to an archive. |
| External platform services | Daily Challenge and career records work locally. Online leaderboards and Steam achievements are deferred. | `RunState.daily_challenge()` builds the challenge from the local daily ID and seed. |

### Luck and protection

Earned luck stays with the run. The Wedding Ribbon Favor and Rent-Party Hat Pin each grant +1 on acquisition. Packing an ordinary Creased Luck Card gives its acquisition bonus once on a new run. Rolled Home gear adds its resolved luck only while carried. Each instance counts once. Continue restores earned luck and derives the carried bonus from the saved inventory.

When a dealer catches a peek, an ordinary pair of Cooler’s Cufflinks takes priority. It absorbs the peek Heat and breaks. Otherwise, a packed Home collectible reduces the base Heat by its rolled amount before the alcohol adjustment. The collectible stays with its owner. The wager and table ban still follow the dealer’s ruling. [Item rules and checks](feature_completeness.md#item-acquisition-equipment-and-protection)

### Item icon art

Settings → Interface → **Alternate item icons** switches to the Art TEST set. Original icons remain the default, and the applied choice persists in local settings. Items without an alternate texture retain their existing image. Applying the settings refreshes the equipped icon and any visible inventory. Final selection of item art for the player build remains an art decision. [Settings](../../scripts/core/user_settings.gd) · [Texture selection](../../scripts/ui/collection/item_icon_art.gd) · [Content checks](../../tests/test_content.gd)

### December catalog snapshot

The [audit revision](https://github.com/erikjpet/BeatTheHouse/tree/25096717e/data)
contained 18 environment archetypes, 12 games, 89 items, 17 content groups,
159 events, 18 services, five lenders, 12 route templates, eight challenges,
32 dialogues, 45 character identities, three character pools and 66 lessons.
Pool Night added a fixture-driven scenario, Mara’s invitation and the Champ
Trophy, bringing the totals to 56 scenarios across 12 venue keys, 33 dialogues
and 90 items. The other 55 scenarios used sequences. For current definitions,
consult [game data](../../data/). A catalog entry alone cannot establish
that a player can reach it.

### Room briefs and human review

The archived artist package contains 20 individual briefs. The branch that created it includes a room-specific silhouette, a support or fixture guide, exclusions and moving pieces. Reviewed against current runtime paths, the pack still makes a useful art brief. Reference racks, tables, counters, doors and props should reserve space for the game’s live objects, and the room guides need fresh captures after layout or scene changes. [Twenty artist briefs](https://github.com/erikjpet/BeatTheHouse/tree/a81d8897a/docs/art/artist_package/rooms)

| Rooms reviewed | Revision check before approving the art |
| --- | --- |
| Gas Station Casino, Corner Store, Back Alley, Motel Lobby | Keep Nell’s counter interaction and the Scratch Tickets rack available under cabinet variation. The Corner Store needs space for the new cabinet pool. Preserve the alley scenario lane and the Motel counter’s planted floor contact. |
| Bar, Sal’s Pawn Shop, Jazz Club | Keep Luke’s live pool table and its interaction area clear of decorative card silhouettes and nearby fixtures. Sal now needs readable gallery and vending fixtures. The Jazz Club stage leaves room for runtime performers and counter actions. |
| Punchline Comedy Club, Hidden Casino, Crew Back Room | Keep the public side door inconspicuous, leave distinct hidden-casino approaches, and give the planning table, Hold’em, number slips and no-stakes rig their own usable positions. |
| Kitty Cat Lounge, Delta Queen, Beach | Protect Roulette and Bar Dice access around the champagne bar. Add the Queen’s moved ceremony rope to the placement review and leave its gangway open. Keep the Beach cabinet/stall readable without filling the shoreline with casino scenery. |
| Grand Main, High-Limit, Back Room, Cage | Keep the Main Floor’s fixed machines and delegation carts including their cleared lane. High-Limit needs table positions for its five games. The Back Room needs clear staging for the tricks and the duel. Leave the Cage gift case, ATM, card review and return door readable in the same room. |
| Private Motel Room, Apartment, House | Ground furniture, keep storage and ticket surfaces usable, and make the House exit identifiable while a close-up is open. |

The November briefs target 900 × 430 backgrounds. The December Bar handoff
uses 1800 × 860 and a separate counter. Luke’s playable Dive Bar uses a
1935 × 720 layered panorama. Use the dimensions and layer contract in each
room’s assigned handoff. The [backlog](../../TODO.md#now) tracks approval
separately from the review of gameplay constraints above.

## Decisions still open

| Decision owner | Question or existing disposition | Effect on the game |
| --- | --- | --- |
| Erik · items and balance | Decide the effects for Lucky Penny and Ledger Pencil and the fate of Bumper Battery’s unused boost. Decide whether Home Cufflinks should take persistent damage and whether Sable could repair the same instance. | A change can alter odds, luck, observation, home loadouts and the economics of a whole run. Verify the selected behavior and its description together. |
| Erik · Crew | Decide whether to restore The Whale Game and the full trust climb, and whether to shorten The Count. The tracked example took 389 actions against a 150–350 design target. | Determines which heist phases should be reachable and the amount of preparation a player must undertake. |
| Erik and art lead · rooms | Set the remaining scenario polish scope and decide which layered rooms follow Luke’s integrated Dive Bar. Track the 20-room art pass, 12 doorway assets and placement review against the delivered art. | Changes silhouette, routes through the room, visible blockers, actor movement and available object positions. |
| Erik · future content | The Jackpot Job, Lights Out, High-Limit Invitational, an in-game Daily leaderboard and Act 2 are deferred. Steam Inventory, online scores/achievements, signed mobile builds, rebinding, translations, additional save slots and collection sorting are outside the current refinement pass. | Keep the visible promise of each menu, ending, inventory screen and release description consistent with playable scope. |
| Design and playtest · player comprehension | Observe a first-time player in Rourke’s encounter on narrow touch with reduced motion and muted audio. Repeat the existing House room-reading exercise with humans. | Five prior agent players moved the bag and left the room, but none confidently identified an inspect-only object or predicted the Night Bus exit. Their findings identify where to observe people. |

Erik deferred the five-player House study, first-time Rourke touch session and landscape-phone playtest until after this audit. Their observations remain open in the [root backlog](../../TODO.md). The [audit plan](codebase_audit_plan.md) records the automated checks separately.

## Where the detailed decisions live

The design briefs preserve earlier proposals. Check the current game rule,
implementation and [owner decisions](../../TODO.md) before expanding scope.

| Domain | Design files under `docs/design/` | How to use them |
| --- | --- | --- |
| Product and writing | [Roadmap](0.6_living_world_roadmap.md), [voice](0.6_voice_bible_world_register.md), [style](content_style_guide.md) | Check the original scope against the [current heist list](../../data/crew/heist.json) and local progression. |
| World and encounters | [Map](world_map_design.md), [venue lifecycle](SCENARIO-VENUE-LIFECYCLE.md), [characters](character_authoring.md), [offers](character_offers.md), [room playtest](room-reading-playtest.md) | Trace how the town changes and what players can discover in a room. |
| Games and endings | [Game reference](game_reference.md), [Video Poker](video_poker_reference.md), [Pinball](pinball_feel_reference.md), [the Grand](grand_casino_endgame_design.md), [Act 2 handoff](act_two_seam.md) | Check table rules and the data a victory carries forward for each Act 1 route. |
| Collection and presentation | [Collection](item_collection_meta_system_plan.md), [ticket openings](scratch_openings.md), [packaging](punchline_packaging.md), [audio contract](audio_engineer_delivery_contract.md), [handoff](audio_engineer_handoff.md) | Trace item ownership, opening gestures, material design and music delivery. |

When a decision changes, document the player situation, rule, scope,
rationale when known, owner, implementation and how a player can observe
the result. Preserve the earlier decision and reason in Git. The data packs
own individual prices, probabilities, dialogue and content identities.
