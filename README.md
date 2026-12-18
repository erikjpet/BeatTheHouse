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
  <a href="#run-from-source">Run from source</a>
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

[Version 0.6.2](https://github.com/erikjpet/BeatTheHouse/releases/tag/v0.6.2)
includes eleven games on Windows and Web. The [development lineup](data/games/games.json)
adds [Claw Machine](scripts/games/claw_machine.gd) as the twelfth. The trailer
and images show development builds. See the [changelog](CHANGELOG.md) for what shipped.

- **Windows** — Extract the entire ZIP. Run the game’s EXE with the accompanying DLL beside it.
- **Web** — Serve the extracted folder over HTTP with [cross-origin isolation headers](tools/serve_web_server.py)
  and open `index.html`. On Windows with Python 3, extract the Web files to
  `builds/web/` under this checkout and run `.\tools\serve_web.ps1`.

For a quick introduction, open **Games** to try a practice table without
affecting your career. Start a run to see how your choices carry across town.

## Project direction

As product owner, **Erik** sets the [design priorities](TODO.md) and decides
what ships. He directs AI coding agents on implementation, review and testing.
The December [design record](docs/design/game_design_record.md) connects game
rules to code. Its [feature assessment](docs/design/feature_completeness.md)
documents what players could do at the time of that review and where the team
still needed playtest evidence.

**One ticket, one payout.** You can collect a scratch ticket at Home, take it
into a run or trade it. The [collection](scripts/core/scratch_ticket_collection.gd)
tracks each copy. At Sal’s pawn shop, the [payout test](tests/test_money_roundtrip.gd)
forces a save failure, retries the claim and reloads. It checks that you get
the right amount of gold and that continuing an older run can’t pay you again.

**What should Heat sound like?** The [audio brief](docs/design/audio_engineer_delivery_contract.md)
asks musicians for separate instrument tracks that loop together every eight
or sixteen bars. As Heat rises, the [music player](scripts/ui/procedural_music_player.gd)
can add distortion to more instruments without interrupting the beat.

## Inside the code

[Follow a wager from click to saved balance](docs/architecture.md) or jump
directly to the [scene controllers](scripts/ui/foundation/),
[run rules](scripts/core/run/) and [room rendering](scripts/ui/pixel_scene/).

## Run from source

Open [`project.godot`](project.godot) in Godot 4.6. Let the editor import
the assets, then run the project with **F5**. It starts in [`scenes/main.tscn`](scenes/main.tscn).

On Windows, run these PowerShell commands from the repository root to install
a local copy of Godot and open the editor.

```powershell
.\tools\install_godot.ps1
.\tools\run_godot.ps1 -Editor
```

After import, use `.\tools\run_godot.ps1` to launch the game directly.
Set `GODOT_BIN` to the executable path to use an existing installation.

## Tests

Run these commands from the checkout with Godot 4.6 on your PATH, or substitute
the executable path printed by the installer. On Windows, use a disposable QA
shell with scratch space outside the checkout under `D:\CodexQA\BTH`. Set
`BTH_TEST_TMPDIR` to that run’s temporary directory.

```sh
godot --headless --path . --import
godot --headless --path . --script res://tests/run_all.gd
godot --headless --path . --script res://scripts/tests/animation_liveness_without_pointer_check.gd
```

[CI](.github/workflows/tests.yml) also checks Web reload and resource cleanup
on every push and pull request. Run that check separately with Node.js using
`node --test tests/web_game_boot.test.mjs`.

For longer checks, open **Actions → Game tests → Run workflow**. Choose
the standalone checks or a seeded player route through First Night, Gold,
the Crew heist or Rourke. Each starts with its own save directory. Select
the baseline option to exercise `main` with the same test scripts.

The [travel test](tests/test_travel.gd)
takes a trip, pays for a Slot spin and saves. A fresh process chooses Continue
and checks the venue, bankroll, inventory and settled spin. To run a focused
case, substitute its [test script](tests/) after `--script`.

<details>
<summary>Check startup of an extracted Windows package</summary>

Keep the DLL beside the executable. In a disposable PowerShell session with
the QA run’s `BTH_TEST_TMPDIR` set, isolate the runner’s profile and replace
the example executable path with the absolute path to your extracted build.

```powershell
$bthTestRoot = $env:BTH_TEST_TMPDIR
if (-not $bthTestRoot -or $bthTestRoot -like 'C:*') { throw 'Set BTH_TEST_TMPDIR to the QA scratch directory first.' }
$env:APPDATA = Join-Path $bthTestRoot 'runner-appdata'
$env:LOCALAPPDATA = Join-Path $bthTestRoot 'runner-localappdata'
$env:TEMP = $bthTestRoot
$env:TMP = $bthTestRoot
New-Item -ItemType Directory -Force -Path $env:APPDATA,$env:LOCALAPPDATA | Out-Null
godot --headless --path . --script res://tests/run_all.gd -- --windows-exe 'D:\path\to\extracted\BeatTheHouse.exe'
```

The extra check starts the packaged EXE headlessly and checks its startup log
and exit status. The gameplay and Continue cases use the source checkout.
Display placement and rendered gameplay still need a visual check.

</details>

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

- [Bar artist handoff (ZIP)](branding/artist-handoffs/Beat-the-House-Bar-Artist-Handoff-Final.zip) includes editable art, a preview, the palette and a checklist.
- [Content packages](branding/content-packages/) contain promotional media, channel copy and production notes, with instructions for bundling a package.
- [Design library](docs/design/) includes the character, room, sound and gameplay references. The [audit plan](docs/design/codebase_audit_plan.md) preserves the historical baseline and verification criteria.
