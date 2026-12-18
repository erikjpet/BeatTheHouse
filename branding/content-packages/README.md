# Content packages

The content team's Beat the House packages live here. Each folder holds a
reviewable handoff with a preview page, finished media, copy, and any build recipes supplied
by the team. Godot skips `branding/` during import and game exports exclude it.

| Package | Preview source | Contents |
| --- | --- | --- |
| [C00 · Official Trailer](c00-trailer/PACKAGE.md) | [index.html](c00-trailer/preview/index.html) | The 0.7 trailer and vertical cuts, plus launch posts for YouTube, itch.io, Discord, Instagram, and X. See [C00 source notes](c00-trailer/SOURCES.md) for the supplied recipes. |
| [C01 · The Ticket Shelf](c01-ticket-shelf/PACKAGE.md) | [index.html](c01-ticket-shelf/preview/index.html) | Scratch-ticket collectibles devlog, Discord announcement, YouTube walkthrough and Short, Instagram carousel and Reel, and X posts. See [C01 source notes](c01-ticket-shelf/SOURCES.md) for the original capture and render inputs. |
| [C02 · Cheating](c02-cheating/PACKAGE.md) | Preview pending | **Review draft (v2).** A walkthrough of peek, late chip, and coin pusher cheats, with platform cuts and post copy. |
| [C03 · A First Look at the New Bar](c03-bar-art/PACKAGE.md) | [index.html](c03-bar-art/preview/index.html) | **Review draft (v1).** A first look at the bar art, with platform cuts, post copy, and capture recipes. See [C03 source notes](c03-bar-art/SOURCES.md) for the capture revision. |

## Add a package

1. Extract the handoff into a new folder here with a lowercase, hyphenated ID,
   such as `c02-night-bus`. Keep the channel folders and filenames used by the
   copy. When channels use the same cut, render one master and copy it to each
   delivery path. Match byte counts and SHA-256 before reusing a cut. Keep
   distinct edits such as the C00 X teaser. Leave the intake ZIP outside Git.
2. Add `PACKAGE.md` with the package title, posting copy locations, and review
   status. For media you expect to re-render, include the recipe, the exact game
   commit or build, capture settings, tool versions, and the required inputs.
   Link to any externally stored masters and record their SHA-256 so the same
   versions can be retrieved later.
3. Put the supplied review page at `preview/index.html`. Keep its local assets
   inside `preview/` and use relative URLs so the review bundle opens from disk.
   Include this anchor once. You can add a class to style it. The review build
   points the button to the full ZIP beside the preview.

   ```html
   <a data-package-download href="https://github.com/erikjpet/BeatTheHouse/actions/workflows/content-packages.yml">Download package</a>
   ```

4. Add a row to the table and generate the inventory with Python 3.11 or newer.
   Regenerate it whenever a package file is added, edited, or removed. Commit
   the generated `manifest.json` with the files in the same pull request.

```sh
python branding/content-packages/content_packages.py manifest c02-night-bus
python branding/content-packages/content_packages.py check c02-night-bus
```

To archive a draft while its preview is pending, generate the manifest with
`--draft` and choose **pack** in Actions. Once the supplied preview arrives,
regenerate the manifest without `--draft` and use **review** to build the bundle.

Keep large raw takes and project masters in durable team storage when they
would make routine checkouts unnecessarily large. GitHub's regular Git file
limit is 100 MiB. [GitHub's large-file guidance](https://docs.github.com/en/repositories/working-with-files/managing-large-files/about-large-files-on-github).

## Build a review bundle or package ZIP

In GitHub, open [Actions → Content packages](https://github.com/erikjpet/BeatTheHouse/actions/workflows/content-packages.yml),
select **Run workflow**, enter the package ID, and choose **review**. Download
and extract `<package>-review.zip`, then open `index.html` in a browser. Its
**Download package** button saves the full ZIP with every package file. Choose
**pack** instead to download the full ZIP directly from Actions. The workflow
checks the preview's local `src`, `poster`, and `href` references and verifies
the manifests on pull requests and pushes that touch this directory.

Use Python to build either ZIP locally, with `--output` pointing to a new file
in an existing output directory.

```sh
python branding/content-packages/content_packages.py review c01-ticket-shelf --output c01-ticket-shelf-review.zip
python branding/content-packages/content_packages.py pack c01-ticket-shelf --output c01-ticket-shelf.zip
```

The tool checks sizes and SHA-256 hashes before bundling. File order, timestamps,
permissions and compression are fixed, so the same commit yields the same ZIP.
Use the Git commit to retrieve the package after an Actions artifact expires.
