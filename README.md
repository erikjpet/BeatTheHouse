<h1 align="center">
  <img src="branding/content-packages/c00-trailer/preview/m/logo.png" width="376" alt="Beat the House">
</h1>

<p align="center">
  <strong>A single-player pixel-art casino roguelike</strong><br>
  Windows &amp; Web · Godot 4.6<br><br>
  <a href="https://github.com/erikjpet/BeatTheHouse/releases/latest"><strong>Download the game</strong></a> ·
  <a href="branding/content-packages/c00-trailer/preview/m/trailer.mp4">Development trailer (1:09, MP4)</a> ·
  <a href="#project-direction">Project direction</a> ·
  <a href="docs/architecture.md">Architecture</a> ·
  <a href="#run-from-source">Run from source</a> ·
  <a href="https://github.com/erikjpet/BeatTheHouse/actions/workflows/tests.yml">Test runs</a>
</p>

**You’re holding 15 against a ten. The dealer looks away.** There’s time
to peek at the hidden card. Get caught and the pit boss could close the table.
Do you take the risk?

<p align="center">
  <img width="32%" src="branding/content-packages/c00-trailer/preview/m/slide2.jpg" alt="A taxi outside a neon bar and a route across the city at night">
  <img width="32%" src="branding/content-packages/c00-trailer/preview/m/slide3.jpg" alt="Open collectible ticket packs or place chips on the roulette table">
  <img width="32%" src="branding/content-packages/c00-trailer/preview/m/slide5.jpg" alt="The Heat meter rises at Coin Pusher and a pit boss shuts down a blackjack table">
</p>

A run in **Beat the House** takes you across a changing city.
Your next bet might cost you the cab fare home. Watch closing times, earn
people’s trust and decide how much Heat you can afford. To win Act 1, cash out
with Linda’s Gold Players Card, beat Rourke in a showdown or pull off the Crew heist.

**All wagers are simulated.** There are no real-money bets, cash prizes or
purchases that affect the odds.

## Download

[Version 0.7.2](https://github.com/erikjpet/BeatTheHouse/releases/tag/v0.7.2)
includes all twelve games on Windows and Web. The trailer and images show
development builds. See the [changelog](CHANGELOG.md) for what shipped.

- **Windows** — Extract the entire ZIP. Run the game’s EXE with the accompanying DLL beside it.
- **Web** — Serve the extracted folder over HTTP with [cross-origin isolation headers](tools/serve_web_server.py)
  and open `index.html`. On Windows with Python 3, extract the Web files to
  `builds/web/` under this checkout and run `.\tools\serve_web.ps1`.

Open **Games** to try a practice table without affecting your career. Choose
**New Run** to see how your choices carry across town.

## Project direction

**Erik** owns creative direction, [priorities](TODO.md) and release decisions.
He sets expectations through [art and sound briefs](#content-team) and
directs AI coding agents through implementation, review and testing.

**Where should deliveries happen?** An early courier job sent the player
to a separate grid. In play, it felt like another menu. Erik
[cut the grid](docs/design/0.6_living_world_roadmap.md#delivery-runs---courier-work-on-the-real-map-round-5-rework).
Now [deliveries](scripts/core/town/delivery_run_facade.gd) use real venues.
The player weighs a deadline against the risk of taking contraband
through a police sweep.

**Why simulate every coin?** The first Coin Pusher represented piles as
counts in lanes. Erik [rejected that model](docs/design/0.6_living_world_roadmap.md#coin-pusher---a-3-variation-family-names-approved-round-3)
because it lost the feel of a physical machine. The [solver](scripts/games/coin_pusher/coin_pusher_solver.gd)
now moves individual coins. To check repeatability, a [replay test](tests/coin_pusher/coin_pusher_export_parity_runner.gd)
plays the same 260 ticks twice and compares the final states, including
two drops and a single tray collection.

**What should Heat sound like?** The [audio brief](docs/design/audio_engineer_delivery_contract.md)
calls for separate instrument tracks with aligned loops. As Heat rises, the
[music player](scripts/ui/procedural_music_player.gd) can distort more
instruments without interrupting the beat.

## Inside the code

| Question | Where to look |
| --- | --- |
| What can a player do? | [Current rules](docs/design/game_design_record.md) and [what the December review verified](docs/design/feature_completeness.md) |
| What happens after a bet? | [Follow a wager](docs/architecture.md#follow-a-wager) through the [scene controllers](scripts/ui/foundation/) and [run rules](scripts/core/run/) |
| Can an older save pay a ticket twice? | The [collection](scripts/core/scratch_ticket_collection.gd) tracks each copy. The [payout test](tests/test_money_roundtrip.gd) forces a failed write at Sal’s, retries the claim and checks that an older run cannot cash it again. |
| How does a room stay alive? | [Room rendering](scripts/ui/pixel_scene/) and the [idle animation check](scripts/tests/animation_liveness_without_pointer_check.gd) |

## Run from source

With **Godot 4.6** installed, import [`project.godot`](project.godot), wait
for the asset import to finish and press **F5**. The game starts in
[`scenes/main.tscn`](scenes/main.tscn). For local play, Coin Pusher
can use GDScript. [Distribution builds](#export) require its native extension.

On Windows, install Godot locally and launch the editor from the repository
root with PowerShell.

```powershell
.\tools\install_godot.ps1
.\tools\run_godot.ps1 -Editor
```

After import, use `.\tools\run_godot.ps1` to launch the game directly.
Set `GODOT_BIN` to the executable path to use an existing installation.

## Tests

The [Game tests workflow](.github/workflows/tests.yml) runs the core suite,
idle animation and Web reload checks on each push and pull request.
The [travel test](tests/test_travel.gd)
takes a trip, pays for a Slot spin and saves. The [runner](tests/run_all.gd)
starts a fresh process for Continue and checks the venue, bankroll, inventory
and settled spin.

For longer checks, open **Actions → Game tests → Run workflow**. Choose
the standalone checks or a seeded player route through First Night, Gold,
the Crew heist or Rourke. Each starts with its own save directory. Select
the baseline option to exercise `main` with the selected checks.

To reproduce the push checks in a disposable Linux checkout, run these
commands from its root with Godot 4.6 and Node.js on your PATH.

```sh
node --test tests/web_game_boot.test.mjs
godot --headless --path . --import
godot --headless --path . --script res://tests/run_all.gd
godot --headless --path . --script res://scripts/tests/animation_liveness_without_pointer_check.gd
```

<details>
<summary>Windows QA and packaged startup</summary>

The [Windows depot workflow](.github/workflows/windows-depot.yml) builds
and boots an isolated package. The local [guarded runner](tests/ending_solvers/tools/bth_qa_guarded_run.py)
requires separate Windows Job helpers on the maintainer’s machine. It uses
an isolated profile and scratch space under `D:\CodexQA\BTH`.

In that environment, set `BTH_TEST_TMPDIR` to the run’s temporary directory.
To check a specific extracted build, append
`-- --windows-exe 'D:\path\to\extracted\BeatTheHouse.exe'` to the
`run_all.gd` command. Keep the DLL beside the EXE. This checks the EXE’s
headless startup log and exit status. The gameplay cases use the source
checkout. Display placement and rendered gameplay still need a visual check.

</details>

### Watch a seeded solution on 0.7.2

After importing the project, use Python 3.10 or newer and Godot 4.6. Set
`GODOT_BIN` or pass `--godot` if the engine is not on your PATH. Use the
console executable on Windows. From the root of the checkout, run

```sh
python tests/ending_solvers/seeded/watch.py
```

Open [the local player](http://127.0.0.1:3000/), enter the exact seed text,
choose Linda, Rourke or Crew and select **Solve & play**. Use Space to pause,
the arrow keys to step, or the action log to jump to a decision. The player
animates the recorded choices and shows the state after each step. It skips
menu navigation, presentation delays and idle time. Close the server with
Ctrl+C. Keep it local.

The [batch runner](tests/ending_solvers/seeded/solver.py) starts one isolated
Godot worker per ending. Each receives the same literal seeds `1` through
`100` in order. For a single solution, specify a seed and one of `gold`,
`rourke` or `crew`. Choose a new directory outside this checkout for each run.

```powershell
python tests/ending_solvers/seeded/solver.py --output D:\CodexQA\BTH\all-endings
python tests/ending_solvers/seeded/solver.py --seed 25 --ending rourke --watch --output D:\CodexQA\BTH\duel-25
```

On Linux or macOS, use a path such as `../all-endings`. Open `replay.html`
offline, compare routes and wagers in `runs.csv`, or read the full actions and
state in `runs.jsonl`. To reuse results in the local player, pass that JSONL
file to `watch.py --runs`. To rebuild the files from the original worker logs,
repeat the batch command with `--from-logs OLD_DIRECTORY` and a new output path.

The solver starts a fresh standard run and uses the release's game rules,
settlements and terminal report. It can look ahead at copies of the seeded
dice stream and blackjack hands. It tries up to three openings and eight
showdown routes per opening. Rourke's solver prefers a clean cash-out and
keeps the first survival as a fallback. The grade distinguishes these two
wins. A win requires the requested ending, a winning report and the original
seed. A missed route returns a nonzero exit status.
An unsuccessful search doesn't prove a seed is unwinnable. A successful
search doesn't establish the shortest or most profitable route. Use the
UI checks above to test actual input and presentation.

## Export

<details>
<summary>Build Windows and Web packages</summary>

Use a clean Windows checkout with Git, Python 3 and Node.js on your PATH.
The editor loads the debug build of the [Coin Pusher solver](native/coin_pusher/).
The export script builds its release version for each requested platform.

```powershell
.\tools\install_godot.ps1
.\tools\install_export_templates.ps1
$env:GODOT_BIN = (Get-Item .\.tools\godot-4.6-stable\*_console.exe).FullName
.\tools\build_native_solver.ps1 -Platform Windows -Target template_debug -GodotPath $env:GODOT_BIN
.\tools\build_godot_web_release_template.ps1
.\tools\export_itch.ps1 -Target all -NoPackage
```

Use `-Target windows -NoPackage` or `-Target web -NoPackage` to stage one
platform. For development archives of both platforms, use `-Target all`.

For release ZIPs, use the `candidate_manifest.json` from the staging directory
printed after export. Replace the placeholders below. The packager verifies
the Windows executable version and writes versioned ZIPs to a new local directory.

```powershell
.\release\package.ps1 -CandidateManifest '.\builds\staging\<candidate-key>\candidate_manifest.json' -OutputDirectory '.\builds\release\<version>'
```

</details>

### Windows depot

<details>
<summary>Stage and verify the Windows files locally</summary>

Run the build steps above through the Windows debug solver. You can skip the
Web template and Node.js for this target. Use the candidate key printed by
export and a fresh destination outside the candidate.

```powershell
.\tools\export_itch.ps1 -Target windows -NoPackage
.\release\package.ps1 -SteamDepot -CandidateManifest '.\builds\staging\<candidate-key>\candidate_manifest.json' -OutputDirectory '.\builds\depot\<candidate-key>'
```

The packager compares the embedded game files with the checkout, checks the
version, build manifest and native extension, and prints the staged file hashes.
The [Windows depot workflow](.github/workflows/windows-depot.yml) boots
`BeatTheHouse.exe` and its matching x64 Coin Pusher DLL headlessly without
publishing them. In the game, open **Settings → Support** for the version,
revision and licenses.

</details>

## Content team

In **Actions → Content packages**, choose **check** to verify every package
manifest without creating or uploading an archive.

- [Bar artist handoff (ZIP)](branding/artist-handoffs/Beat-the-House-Bar-Artist-Handoff-Final.zip) includes seven PNGs, an HTML preview, palette swatches and a checklist.
- [Audio delivery contract](docs/design/audio_engineer_delivery_contract.md) specifies how to deliver loops, alternate instruments and one-shot cues.
- [Content packages](branding/content-packages/) contain promotional media, channel copy and production notes, with instructions for bundling a package.
- [Design library](docs/design/) includes the character, room, sound and gameplay references. The [audit plan](docs/design/codebase_audit_plan.md) preserves the historical baseline and verification criteria.
