# Content packages

The content team's Beat the House packages live here. Each folder holds a
reviewable handoff with the finished media, copy, and any build recipes supplied
by the team. Godot skips `branding/` during import and game exports exclude it.

| Package | Contents |
| --- | --- |
| [C01 · The Ticket Shelf](c01-ticket-shelf/PACKAGE.md) | Scratch-ticket collectibles devlog, Discord announcement, YouTube walkthrough and Short, Instagram carousel and Reel, and X posts. See [C01 source notes](c01-ticket-shelf/SOURCES.md) for the original capture and render inputs. |

## Add a package

1. Extract the handoff into a new folder here with a lowercase, hyphenated ID,
   such as `c02-night-bus`. Keep the channel folders and filenames used by the
   copy. Commit the individual files and leave the intake ZIP outside Git.
2. Add `PACKAGE.md` with the package title, posting copy locations, and review
   status. For media you expect to re-render, include the recipe, the exact game
   commit or build, capture settings, tool versions, and the required inputs.
   Link to any externally stored masters and record their SHA-256 so the same
   versions can be retrieved later.
3. Add a row to the table and generate the inventory with Python 3.11 or newer.
   Regenerate it whenever a package file is added, edited, or removed. Commit
   the generated `manifest.json` with the files in the same pull request.

```sh
python branding/content-packages/content_packages.py manifest c02-night-bus
python branding/content-packages/content_packages.py check c02-night-bus
```

Keep large raw takes and project masters in durable team storage when they
would make routine checkouts unnecessarily large. GitHub's regular Git file
limit is 100 MiB. [GitHub's large-file guidance](https://docs.github.com/en/repositories/working-with-files/managing-large-files/about-large-files-on-github).

## Download or rebuild a package ZIP

In GitHub, open [Actions → Content packages](https://github.com/erikjpet/BeatTheHouse/actions/workflows/content-packages.yml),
select **Run workflow**, enter the package ID, and download the ZIP from the
completed run. The workflow also checks manifests on pull requests and pushes
that touch this directory.

To make the same bundle locally, run this from the checkout with `--output`
pointing to a new ZIP in an existing output directory.

```sh
python branding/content-packages/content_packages.py pack c01-ticket-shelf --output c01-ticket-shelf.zip
```

The tool checks sizes and SHA-256 hashes before bundling. File order, timestamps,
permissions and compression are fixed, so the same commit yields the same ZIP.
Use the Git commit to retrieve the package after an Actions artifact expires.
