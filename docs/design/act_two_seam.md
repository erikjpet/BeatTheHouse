# Act Two Seam Contract

Runtime ownership remains in
`scripts/core/run_state.gd`, `scripts/core/collection/profile_inventory.gd`, and the
terminal/profile handoff path. Act 2 content itself remains deferred.

This is the Act 1 handoff contract. It records a small, versioned payload for a
future Act 2 without adding Act 2 rooms, economy, prestige, or story content.

## Carry Forward

The only cross-act run data is `ProfileInventory.act_seam`, written when an
Act 1 victory reaches the terminal profile handoff.

The payload carries:

- `schema_version`: `1` for Players Card and Showdown, `2` for Crew Heist
- `source_act`: `1`
- `target_act`: `2`
- `victory_route`: `players_card_cashout`, `showdown`, or `crew_heist`
- `demo_victory_route`: the raw RunState victory route ID
- `final_bankroll_band`: a band, not exact cash
- `story_flags`: the run's `story_flags` dictionary, empty when no dialogue
  story flags have landed in the run
- `route_payload`: small route-specific tone markers for future interpretation

Profile lifetime stats, run history, daily streaks, and challenge completions
remain in their existing profile sections. They are not duplicated into the seam.

## Route Payloads

Each Act 1 victory route has its own hook and payload fields.

| Route | Payload hook | Meaning |
| --- | --- | --- |
| `players_card_cashout` | `players_card_open_rooms` | The player left clean enough to be treated as valuable. |
| `showdown` | `rourke_remembers` | The player survived Rourke, but the house noticed. |
| `crew_heist` | `town_remembers` | Records the plan ID, outcome band, `crew_exit` tone, and the story scar when present. |

## Bankroll Bands

Act 2 receives only a band:

| Band | Final bankroll |
| --- | ---: |
| `empty_pockets` | `< 50` |
| `walking_money` | `50-149` |
| `solid_winnings` | `150-399` |
| `heavy_envelope` | `400-799` |
| `house_money` | `800+` |

## Reset

Everything not listed above resets with the run:

- Current room, world map, pending events, game states, inventory, debt, heat,
  alcohol state, clocks, RNG stream position, and temporary narrative flags.
- Failure routes write no `act_seam`.
- Act 2 does not consume this payload in this release.

## Persistence

Run saves write `act: 1` at the save envelope and RunState levels. Markerless
0.3 saves migrate to Act 1 on load.

Profiles write `act: 1` and profile schema version 5. Older profiles without an
`act_seam` load with an empty seam. Successful Act 1 victories replace it with
the latest cross-act payload.
