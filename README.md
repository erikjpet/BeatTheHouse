# Beat the House

Beat the House is a single-player pixel-art casino roguelike for Windows and
Web. Play twelve simulated casino games, move through a town that changes
with each run, and build your bankroll while the house keeps an eye on you.

**No real money is wagered or paid out.** There are no cash prizes or purchases
that affect the odds.

## Download

Get the [latest release](https://github.com/erikjpet/BeatTheHouse/releases/latest).
On Windows, extract the entire Windows ZIP and open the game executable inside.
For the Web build, serve the extracted folder over HTTP and open `index.html`.

## Run from source

Install Godot 4.6 and open `project.godot`. The main scene is
`scenes/main.tscn`. Run it from the editor, or use these Windows commands:

```powershell
.\tools\install_godot.ps1
.\tools\run_godot.ps1
```

Use `-Editor` to open the editor instead. Set `GODOT_BIN` to select an existing
Godot installation.

## Export

On Windows, install the matching Godot export templates and build the
native Coin Pusher libraries for the export targets:

```powershell
.\tools\install_export_templates.ps1
.\tools\build_godot_web_release_template.ps1
.\tools\build_native_solver.ps1 -Platform Windows -Target template_release
.\tools\build_native_solver.ps1 -Platform Web -Target template_release
.\tools\export_itch.ps1 -Target all -NoPackage
```

For a release, use the `candidate_manifest.json` from the staging directory
printed after export. The packager verifies the Windows executable version and
writes versioned Windows and Web ZIPs to a new local output directory.

```powershell
.\release\package.ps1 -CandidateManifest '.\builds\staging\<candidate-key>\candidate_manifest.json' -OutputDirectory '.\builds\release\<version>'
```

For a single-platform staging export, use `-Target windows -NoPackage` or
`-Target web -NoPackage`. For development archives, use `-Target all`.

### Windows depot

Use a clean checkout with Godot 4.6 and its export templates. To prepare only
the Windows files, run the release export and select its printed candidate key.

```powershell
.\tools\export_itch.ps1 -Target windows -NoPackage
.\release\package.ps1 -SteamDepot -CandidateManifest '.\builds\staging\<candidate-key>\candidate_manifest.json' -OutputDirectory '.\builds\depot\<candidate-key>'
```

Use a fresh destination outside the candidate. The packager compares the
embedded game files with the checkout, checks the version, build manifest and
native extension, and prints the staged file hashes. The depot contains
`BeatTheHouse.exe` and its matching x64 Coin Pusher DLL. Keep them together.
The **Windows depot** workflow boots this pair headlessly without publishing it.
In the game, open Settings → Support for the version, revision and licenses.

## Tests

With Godot 4.6 installed, run these commands from the checkout:

```sh
godot --headless --path . --import
godot --headless --path . --script res://tests/run_all.gd
```

CI runs the core cases and a separate no-pointer animation check on
every push and pull request. Focused checks in `tests/` can also run
individually. The core runner uses disposable data outside the checkout. On Windows, if the system temporary directory is on
C:, point `BTH_TEST_TMPDIR` to a scratch directory on another drive.

The travel case uses the normal game actions to take one trip, settle one paid
Slot round and save. A second headless source process uses Continue and checks
that the same run, venue, bankroll, items and settled spin survived the quit.

To also check an extracted Windows package, keep its DLL alongside the EXE.
Use a disposable shell with a scratch directory outside the checkout and off C:.

```powershell
$bthTestRoot = 'D:\CodexQA\BTH\test-scratch'
$env:BTH_TEST_TMPDIR = $bthTestRoot
$env:APPDATA = Join-Path $bthTestRoot 'runner-appdata'
$env:LOCALAPPDATA = Join-Path $bthTestRoot 'runner-localappdata'
$env:TEMP = $bthTestRoot
$env:TMP = $bthTestRoot
New-Item -ItemType Directory -Force -Path $env:APPDATA,$env:LOCALAPPDATA | Out-Null
godot --headless --path . --script res://tests/run_all.gd -- --windows-exe 'D:\path\to\extracted\BeatTheHouse.exe'
```

The extra check starts the exact packaged EXE without a window and checks its
startup log and exit status. Gameplay and cold Continue run against the source
checkout. Headless checks do not verify physical display placement or rendered
gameplay.

## Content team

The [Bar artist handoff](branding/artist-handoffs/Beat-the-House-Bar-Artist-Handoff-Final.zip) contains the editable art, preview, palette and checklist.

Browse [content packages](branding/content-packages/) for promotional media,
posting copy, production notes, and instructions for adding and bundling packages.

The [feature completeness report](docs/design/feature_completeness.md) lists playable features, gaps, verification and worker assignments.
Use [TODO.md](TODO.md) for active work. The [game design record](docs/design/game_design_record.md)
documents the game’s rules and owner decisions. The [codebase audit plan](docs/design/codebase_audit_plan.md)
records the audit baseline, implementation order, and verification criteria.
See [docs/design](docs/design/) for detailed design references.
