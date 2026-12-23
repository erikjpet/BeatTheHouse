# Grand Casino Endgame Design Lock

This document describes the Grand Casino Act 1 endgame. The canonical
ids and save-compatible state names below are binding. The earlier 0.4
single-room and single-roll finale contracts are explicitly superseded at the
end of this document.

The implementation sources are `data/environments/archetypes.json`,
`data/events/events.json`, `data/collections/collections.json`,
`scripts/core/run_state.gd`, `scripts/core/casino/grand_casino_showdown_model.gd`,
`scripts/core/casino/grand_casino_duel_model.gd`, and
`scripts/core/collection/meta_collection_service.gd`.

## Narrative Contract

The Grand Casino is Act 1's boss destination. The honest route asks the player
to sustain low-heat winning, climb Linda's Bronze/Silver/Gold Players Card
ladder, and deliberately claim Gold at the Cage. The cheat route asks the
player to read a living floor, act while Rourke is elsewhere, answer his
summons, play or skip five quick tricks, get through the search, and play a
five-hand heads-up blackjack duel against him.

Both routes are terminal Act 1 outcomes. A Gold-card victory records a door
into Act 2, but the current game does not make Act 2 playable.

## Canonical IDs

These values must never be renamed. They are used by saves, reports, events,
tests, and meta rewards.

| Purpose | Canonical value |
| --- | --- |
| Grand Casino archetype / Main Floor | `grand_casino` |
| High-Limit Room archetype | `grand_casino_high_limit` |
| Back Room archetype | `grand_casino_back_room` |
| Grand Casino objective id | `grand_casino_demo_bankroll` |
| Showdown event id | `the_house_calls` |
| Players Card event id | `high_roller_cashout` |
| Showdown failure reason | `casino_taken_out_back` |
| Clean victory route | `high_roller_cashout` |
| Heat victory route | `pit_boss_showdown` |

`the_house_calls` remains the complete four-phase Rourke encounter. The event
id is not a label for a separate legacy check. `high_roller_cashout` is both
the Cage review event id and the clean route stored in `demo_victory_route`.

The duel's outcome ladder has its own canonical ids:

| Outcome | Canonical value | Terminal meaning |
| --- | --- | --- |
| Walk out clean | `walk_out_clean` | Showdown-route victory; the Cage cashes the rack. |
| Shown the door | `shown_the_door` | Showdown-route victory with uncashed chips kept as a meta item. |
| Taken out back | `taken_out_back` | Failure through `casino_taken_out_back`. |

## Four-Room Casino

The casino is one stateful venue split into four walkable sub-environments:

| Room | Contents | Access |
| --- | --- | --- |
| Main Floor (`grand_casino`) | Slots, video poker, pull tabs, bar dice, Linda's host desk, and room doors. | World-map arrival. |
| High-Limit Room (`grand_casino_high_limit`) | Boss-config blackjack, baccarat, and roulette tables. | Silver Players Card or a $60 cash buy-in. |
| Back Room (`grand_casino_back_room`) | The Rourke heads-up blackjack duel. | Only while the showdown duel is active. |
| Cage (`grand_casino_cage`) | Linda's service counter, the Grand Casino ATM, and a chip-priced gift case. | Freely accessible from the Main Floor. |

Room movement takes five in-world minutes and is not world-map travel. Heat,
attention, evidence, chips, card progress, staff memory, and showdown state are
shared across all four rooms. The Cage is a physical fourth room and does not
open a modal window.

## Chips and the Cage

Every Grand Casino game uses `grand_casino_chips` for payouts. Wagers consume
the chip rack first and seamlessly cover any shortage from bankroll cash;
outside the Grand Casino those same games remain cash-only. Chip purchase and
cash-out are 1:1 transfers, so neither operation changes Grand Casino net winnings. The clean
objective always measures:

```text
(bankroll + grand_casino_chips) - grand_casino_entry_bankroll
```

Linda's tier chip bonuses increase the rack and the remembered entry baseline
by the same amount, so comps cannot manufacture objective profit.

Linda's Cage counter is the single service point for buying chips, settling
casino ATM marker debt before cashing excess chips to bankroll, reading exact
next-tier progress, claiming drink and suite comps, and completing the
deliberate sequential Players Card claims. The Cage ATM issues $50 marker
increments and accrues 5% interest (rounded up) at each crossed 3:00 AM. During
a showdown the counter is locked. After `shown_the_door`, cash-out remains
permanently denied for that ending.

## Objective and Players Card Ladder

The following values are current data, repeated on all four room archetypes:

| Field | Value | Meaning |
| --- | ---: | --- |
| `high_roller_net_winnings` | 30 | Gold net-winnings target. |
| `high_roller_min_grand_casino_games` | 5 | Gold settled-game target. |
| `high_roller_max_heat` | 30 | Clean-route heat ceiling. |
| `players_card_bronze_min_games` | 1 | Bronze settled-game target. |
| `players_card_bronze_net_winnings` | 5 | Bronze net target. |
| `players_card_bronze_max_heat` | 30 | Bronze heat ceiling. |
| `players_card_bronze_chip_bonus` | 5 | Comped chips, baseline-neutral. |
| `players_card_bronze_drink_comps` | 1 | Claimable drink comp. |
| `players_card_silver_min_games` | 3 | Silver settled-game target. |
| `players_card_silver_net_winnings` | 15 | Silver net target. |
| `players_card_silver_max_heat` | 30 | Silver heat ceiling. |
| `players_card_silver_chip_bonus` | 10 | Comped chips, baseline-neutral. |
| `players_card_silver_drink_comps` | 1 | Additional drink comp. |
| `players_card_silver_suite_rests` | 1 | Four-hour suite rest. |
| `players_card_gold_min_games` | 5 | Gold settled-game target. |
| `players_card_gold_net_winnings` | 30 | Gold net target. |
| `players_card_gold_max_heat` | 30 | Gold heat ceiling. |
| `players_card_look_away_max_heat_gain` | 5 | Largest one-shot gain Linda can forgive. |
| `showdown_heat_threshold` | 70 | Attention plus heat calls Rourke. |
| `forced_showdown_heat_threshold` | 95 | Heat alone calls Rourke. |

A settled Grand Casino wager counts once when a successful game result has a
nonzero stake or stake cost. UI navigation, bet placement, holds, clears,
undo, and other surface-only actions do not count.

Tier progression is monotonic while eligible:

- Bronze opens Linda dialogue and grants five baseline-neutral chips plus one
  drink comp.
- Silver opens the High-Limit Room, grants ten baseline-neutral chips, one
  drink comp, one suite rest, and arms Linda's one-shot low-heat look-away.
- Gold exposes `high_roller_cashout` at the Cage. It does not auto-win.

Any Grand Casino result authored as `action_kind == "cheat"`, or an active
item explicitly used as a cheating tool, permanently makes the run ineligible
for every Players Card tier. A watched cheat is the severe subset. Later clean
play cannot restore eligibility or Silver access.

## Linda, Staff, and Casino Memory

Linda is the permanent Cage host and clean-route counterpart to Rourke. Her
dialogue announces Bronze and Silver, the Cage presents progress and comps,
and her Gold review ends the clean route. Her look-away may forgive one heat
gain of five or less while the player remains eligible.

Blackjack, baccarat, roulette, and bartender roles have seeded rosters. On an
in-run day rollover each role independently follows the data-authored 50%
rotation chance. Rourke and Linda never rotate. Re-entry cues surface pending
reviews, Rourke pressure, remembered cheat evidence, high heat, or simple
recognition. Staffing, memory, and room states round-trip through saves.

## Living Rourke and Rival Cheaters

Rourke occupies exactly one room and authored spot at a time. His state changes
only at action boundaries. Recent room heat decays to 80% at each evaluation;
every three eligible actions he moves at most one room toward the hottest room,
subject to a two-heat inertia margin. His position and facing are visible, and
`pit_boss_watch_status()` is spatial: he watches only the player's room.

Each casino visit has one to three seeded rival cheaters on the Main and
High-Limit floors. Their action-boundary heat can pull Rourke away. A 12%
seeded escort opportunity can take a rival to the Back Room, leaving Rourke
off the public floor for four actions. Rare tier-2 cameos establish prior
Rourke history. No movement, rotation, escort, or rival draw uses wall-clock or
engine-global randomness.

Staff attention is the aggregate of these concrete sources:

| Source key | Source |
| --- | --- |
| `rourke_watch` | Rourke is active, present, and watching in the player's room. |
| `watched_cheat` | Persistent watched-cheat evidence. |
| `pit_boss_sweep` | The player acted natural during the sweep. |
| `eye_in_the_sky` | An unresolved camera event or pressing onward. |
| `watched_risky` | A risky action resolved while spatially watched. |
| `host` | The player accepted the watched suite offer. |
| `high_roller_review` | Profit is ready but heat/evidence blocks clean review. |
| `forced_heat` | Heat reached the forced threshold. |

At heat 70, an active source routes the run to `the_house_calls`. Heat 95
forces the route even without another source. Grand Casino heat routing runs
before generic police capture; non-Grand environments retain normal capture.

## Endgame State Machine

`narrative_flags["grand_casino_endgame_state"]` uses only:

- `pre-grand`
- `grand-incomplete`
- `high-roller-ready`
- `showdown-pending`
- `showdown-active`
- `victory`
- `failure`

Important transitions are:

| From | Trigger | To / effect |
| --- | --- | --- |
| `pre-grand` | Enter any Grand Casino room. | `grand-incomplete`; initialize entry value and shared room state. |
| `grand-incomplete` | Gold criteria met while eligible. | `high-roller-ready`; expose the Cage review without ending the run. |
| `grand-incomplete` | Heat+attention, forced heat, or dirty profit. | `showdown-pending`; set `the_house_calls_pending`. |
| `high-roller-ready` | Complete Linda's Cage review. | `victory` through `high_roller_cashout`. |
| `high-roller-ready` | Cheat or cross a blocker before review. | `showdown-pending`. |
| `showdown-pending` | Answer Rourke's call. | `showdown-active`, phase `walk`. |
| `showdown-active` | `walk_out_clean` or `shown_the_door`. | `victory` through `pit_boss_showdown`. |
| `showdown-active` | Blatant pat-down or `taken_out_back`. | `failure` through `casino_taken_out_back`. |

Leaving the casino without a pending finale clears the temporary clean-review
surface but preserves durable games, evidence, tier, memory, and attention for
re-entry. A pending or active showdown owns the terminal path and cannot be
converted into a generic police-capture result.

## Rourke Showdown

The showdown is saveable at every phase. Every random choice uses a named
`RngStream` fork keyed by attempt, hand, or action boundary.

### The summons and the search

Let the current wager settle before Rourke takes focus. The gear tray shows
the tools that will help, their effects, the chip stakes and any search cost
after using them. The player chooses to play five tricks or skip to the search.
Playing carries the tools into the games. Each matching tool leaves the run
only when its trick scores, win or lose. An unassisted trick costs no item.
The guards search what remains after the fifth result.

Skipping gives Rourke five chips and opens the original drop-off. Preview the
cost of keeping everything, throwing away one item or handing one to the Crew
if the player has ties. The Crew returns the item on either successful ending.
Throwing something away here has a seeded 15% chance to add four Heat. Using
a tool in a trick does not carry that risk.

The search classifies the items still in the player's pocket.

- Contraband includes `marked_cards`, `foil_sleeve` and `weighted_keyring`.
- Surveillance includes `xray_glasses`, `tab_detector` and `tarot_card`.

| Tier | Rule | Result |
| --- | --- | --- |
| Clean | No classified items. | No penalty. |
| Minor | One contraband item. | Classified items confiscated. |
| Serious | Surveillance present or at least two contraband items. | Confiscation, 18-stack handicap, and +5 forced ante. |
| Blatant | At least three contraband items, or watched cheat plus contraband. | Immediate `casino_taken_out_back` failure. |

### Five quick cheats

Deal five distinct tricks from the 24 in `scripts/core/casino/trick_deal.gd`.
Cooler's Cufflinks and X-Ray Glasses get first pick for their matching tricks.
Fill the remaining slots with other gear matches, then draw from tables still
missing from the lineup. Shuffle the five before play.

Each trick can use one tool, and each tool can help only once. Locked or
reserved items are ineligible. Save the deal before spending any gear.
Entering the Back Room and loading a save preserve the lineup, the practice
hands and the difficulty order.

Each set mixes Easy, Fast and Wild. The fuse burns only while the player
can act. It pauses during rolls, shuffles and previews. Assisted games get
one extra second except for Peek, which gets a full second attempt instead.
Reduced motion removes deadlines, holds the coin still and shows the targets
throughout memory games. Practice hands leave the real shoe and Heat alone.

| Trick | Action | Example gear |
| --- | --- | --- |
| Hold Peek | Hold to lift the card and release when the eye closes. Watch for false glances. | Cooler's Cufflinks give one retry after a miss or timeout. |
| Card counting | Drag each card to its chip or tap the chip. Count +1 for 2 through 6, zero for 7 through 9 and −1 for 10 through ace. | Counter's Notes show the sign. |
| Holdout | Swap one card to make three of a kind, one suit or the specified run. | Foil Sleeve marks the card to replace. |
| Coin Nudge | Catch one to three coins inside the ring. | Coin-Return Shim doubles the catch window. |
| Marked Ace | Follow the ace through one to three swaps. | Marked Cards keep the crown visible. |
| Loaded Die | Match the gold die or roll higher or lower for up to three rolls. | Weighted Keyring marks the winning side. |
| Chip Sweep | Drag through the gold chips or pick top and bottom, avoiding the red traps. | Chip-Slide Wax traces the route. |
| Pull Tabs | Spot the highest of four prizes before the rows seal. On Wild, similar amounts flash by quickly. Pick once. | X-Ray Glasses reveal the prizes and mark the best one until the pick. |
| Edge Echo | Remember the lit symbol on each of two to four cards. When the cards turn over, tap the same marks. Baccarat marks 10 through ace high, 7 through 9 in the middle and 2 through 6 low. | Edge-Sort Loupe keeps the marks visible. |
| Late Money | Wait for the roulette ball to settle. Slide a chip onto the winning number or tap its square before the payout closes. | Chip-Slide Wax lights the winning number. |
| Golden Grab | Hold when the claw is over the gold bear and keep holding through the lift. | Timing Bracelet widens the grip. |
| Bell Skip | Nudge as the last bell crosses the line. | Split-Reel Note gives you more time to nudge. |
| Silver Lining | Rub the foil off the star. | Lucky Penny thins the foil. |
| Stone Face | Bluff on 7–2 and stay quiet on pairs. | Cheap Sunglasses show the tell. |
| Plus One | Tap 2 through 6 as they enter the box. | Counter's Notes light the low cards. |
| Shoe Runner | Hold to deal, then pick the mark that appeared most. | Shoe-Cut Marker keeps the marks lit. |
| Slip It In | Swap the odd suit. On Wild, keep both pairs and replace the single card. | Holdout Wax marks the swap. |
| Top Heavy | Slide the base toward the lean to keep the stack up. | Cold Quarters soften the tilt. |
| Bank Shot | Throw the dice into the ring. | Dice Calipers widen the ring. |
| Gold Rush | Drop two to four coins into the moving cup before the second spill. | Jackpot Magnet widens the cup. |
| Cup Switch | Follow the cup with the star, then hide the dice under it. | False-Bottom Cup keeps the star lit. |
| Rotor Read | Trace the arrows, then bet on the side the wheel favors. | Odds Notebook shortens the trace. |
| Pop the Tabs | Find the longest row of stars and rip across it. | Tab Detector marks the row. |
| Steady Five | Hold the big die and release on the matching face. | Mags' Loaded Dice slow the roll. |

A win adds four starting chips for the player. A miss adds three for Rourke.
The game spends the tool and awards the chips together, after any retry.
Older saves keep their original draw, search costs and earned bonuses.
Players who already completed the old sequence go straight to the table.

### Endless Rush

On the Home practice console, Endless Rush uses the same 24 games and
controls. No items, attempts, chips or results carry between practice and the
story. The first two games are Easy and the third is Fast. Each shuffle deals
all 24 tricks once. The last trick of one shuffle cannot open the next.
Wild games grow more common, and after 24 wins only Fast and Wild remain.
The first miss or timeout ends play. Show the streak and the best streak
for this session, with controls to play again or return to the console.
Entering a custom console seed makes the starting sequence repeatable.

### Heads-up blackjack duel

The duel is a boss-configured use of the existing blackjack module. It lasts
at most five hands with a base ante of 20. The base stack is 100; Rourke gains
five starting chips per aggression level. Rourke's edge chance is 10% plus 20%
per cheat level. Correctly calling the visible edge swings 18 chips; a false
call costs six. Player cheat detection starts at 55%, adds five per aggression
and five per cheat level, and being caught costs 18 chips.

The duel ends early if either stack reaches zero. Otherwise the margin after
five hands determines the ladder:

| Margin | Outcome |
| ---: | --- |
| `>= 12` | `walk_out_clean` |
| `>= -60` and `< 12` | `shown_the_door` |
| `< -60` | `taken_out_back` |

`walk_out_clean` cashes chips and ends in showdown-route victory.
`shown_the_door` ends in showdown-route victory but preserves only 50% of the
uncashed rack's face value in score and mints the full rack as a meta item.
`taken_out_back` fails the run with the canonical failure reason.

### Encounter presentation

Rourke has the floor from his summons through the last hand. Pause waiting
conversations, including their Heat timers, and block new floor encounters.
Rourke speaks through the sequence and his table dialogue.

Use the floor interruption ticket and its native controls. Show both stacks,
stake, hand count and the next action at the table. **Table terms** explains
both bonuses and any search costs. Add each bonus after the stack minimum.
The guards can confiscate unused tools. The five results do not change
the ending thresholds. Return the existing ending receipt with the reason,
final margin and what the player takes home.

#### Read Rourke at the table

- **Challenge the shoe** calls out a stacked deck. The shoe is the
  card holder Rourke deals from. He squares a packet twice when he has stacked
  the next cards. Draw the movement at the shoe and use a small optional caption
  there, “Rourke squares the cards twice.”
- **Challenge the hidden card** calls out a card swap. Show his thumb
  lingering under his face-down card when he is about to switch it. A matching
  caption, “Rourke's thumb stays under the card,” conveys the same evidence.
- Group the accusations under **Challenge Rourke** after Deal. One quiet line
  explains the choice, “Saw something? You can challenge once this hand.”
  The player can keep playing blackjack or inspect the two actions for a
  one-line description and the current chip risk. Challenge availability
  should give no clue about whether Rourke is cheating. A correct call stops
  the edge and transfers chips. A false call costs chips. Show the exact
  transfer as it happens.
- Use the hand position, silhouette, and held caption to carry the tell on
  smaller screens and with reduced motion or muted audio. A brief card or
  shoe sound can reinforce the animation. Keep the evidence available to
  inspect until the window to challenge closes. Place **Peek**, the player's
  own cheat, with the player's tools.

Show the live margin and a short explanation of the three finish bands in a
table detail the player can open from either stack. Pull the values from the
same rules that settle the duel. Each phase keeps one obvious next action and
focus returns to it after inspecting details. Tap, click, keyboard and
controller all reach the same choices.

#### Acceptance before changing the balance

- A first-time player can enter the Back Room, explain why an item was taken,
  read their starting terms, and finish a legal duel using ordinary blackjack.
- With the first-run help unopened, players can tell which object each challenge
  concerns and can identify both tells in representative hands. Validate this
  with audio off, reduced motion, and a narrow touch layout.
- The board and receipt agree with the saved stacks, ante, chip changes, and
  ending across a clean cash-out, a rack victory, and a loss.
- Continue returns to the last phase with the same cards, tell, accusation use,
  and chips. Reopening the table or replaying an input cannot repeat settlement.

## Meta Rewards and Prestige

A clean Gold victory mints one unique `Grand Casino Players Card` collection
instance (`itemdef_id` 9500). Its run stamp includes the seed, score, day,
highest tier, and route. It is pinned at condition 0.08 in the critical band,
does not normally decay, cannot be repaired, and is destroyed forever if
carried into a failed run.

Carrying a Players Card starts a prestige run. On Grand Casino entry it lowers
heat by 10, tightens every clean tier's heat ceiling by five, and raises the
meta collection drop tier by one step. The card remains on success and is
reported as destroyed on failure.

`shown_the_door` mints one stackable `Grand Casino Chips` collection instance
(`itemdef_id` 9501) with face value equal to the uncashed rack. It is not
loadout-eligible. Sal's meta-home pawn counter fences it for 60% of face value
in gold.

The run report presents minted cards, retained/destroyed prestige cards, and
uncashed chip stacks from terminal state. Meta settlement is idempotent.

## Act 2 Seam

Only a Gold-card clean victory sets `act_two_seam_ready = true`. It logs one
`act_two_seam` story entry and the run report adds exactly one line:

> The Gold card opens doors beyond this city.

The run still ends as the Act 1 `high_roller_cashout` victory. The flag and
copy do not promise a playable transition or new screen in the current build.

## Persistence Contract

All shared room, chips, living-floor, staff, tier, showdown phase, duel, and
outcome state is serialized through typed `RunState` fields or
`narrative_flags`. The central flags include:

- Objective: `grand_casino_entry_bankroll`, `grand_casino_games_played`,
  `grand_casino_net_winnings`, `grand_casino_max_heat`.
- Card: `grand_casino_players_card_tier`,
  `grand_casino_players_card_highest_tier`,
  `grand_casino_players_card_ineligible`, tier benefit flags, comp counts, and
  Linda look-away flags.
- Attention/evidence: `grand_casino_cheat_evidence`,
  `grand_casino_watched_cheat_evidence`, `grand_casino_staff_attention`, and
  `grand_casino_staff_attention_sources` plus the concrete attention flags.
- Showdown: `grand_casino_showdown_pending`,
  `grand_casino_showdown_active`, `grand_casino_showdown_step`, search results,
  `grand_casino_trick_deal`, `grand_casino_skip_cheats`, `grand_casino_showdown_timing`, `grand_casino_duel_terms`,
  `grand_casino_duel_state`,
  `grand_casino_duel_outcome`, and `grand_casino_showdown_margin`.
- Compatibility: `demo_finale_ready`, `demo_finale_pending`,
  `demo_finale_event_id`, `demo_finale_completed`, and
  `the_house_calls_pending`.

Mid-showdown loads resume the saved phase. The retained
`legacy_phase_4` migration exists only to upgrade slice-boundary saves into the
playable duel; no current event path authors that phase.

## Superseded 0.4 Contracts

The following historical designs are not current behavior and must not be
reintroduced:

- One `grand_casino` boss room containing both machines and public tables.
- A fixed alternating watch cycle unrelated to Rourke's spatial room state.
- An abstract clean cashout event away from Linda's physical Cage counter.
- A single deterministic `showdown_roll` checked against a synthesized
  `showdown_success_chance`.
- A binary pass/fail showdown without `walk_out_clean`, `shown_the_door`, and
  `taken_out_back`.
- Silent item/evidence modifier math in place of the visible search, chip
  bonuses and duel terms.
- Treating Players Cards as transient flags with no meta item, fragility, or
  prestige carry-in.

The canonical ids and broad state names from the 0.4 design remain binding;
the current mechanics in this document supersede the old implementation
instructions and formulas.
