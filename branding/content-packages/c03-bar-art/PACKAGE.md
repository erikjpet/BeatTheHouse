# cycle 03 — a first look at the new bar

**theme:** a short first look at the new bar art, shown as a work in progress with more on the way. no specifics promised.
**core pieces:**
- youtube/c03_youtube_firstlook_1920x1080.mp4: 0:40. intro card → the view pans across the wider room → hover the exit door and it swings open → brush the shelf and the bottles rock → the taps, the register and the stools move → knock the pool lamp and it swings → flick the cue ball to break the rack → shutter drop and logo (same ending as the trailer and cycles 01 and 02). game music bed, -14 LUFS.
- core/c03_core_vertical_1080x1920.mp4: 22 s. the same room, every shot reframed tall to fill the screen, ending on the title card. copied to the youtube short, instagram reel and x video.
- discord/c03_discord_clip_1280x720.mp4: 25 s horizontal cut of the same clips, ending on the shutter drop and logo.
- 4 gifs (room pan, bottles, stools, pool break), shared by the itch devlog and the discord post; the bottles gif is also the x reply.
- bar collection graphic (the dive cold beer neon sign, bottles, pool table, card table and stool, from the game's own bar art) on the itch cover, youtube thumbnail, shorts thumbnail, first-look intro and instagram slide 1.
- music: the game's own bar track (07_bar.wav) with the ringing tone filtered out, the same fix as trailer v8.
**status:** v1 ready for review. nothing posted.

## before posting
- [ ] the bar is not in the live itch build or on main yet. post this only once you're happy to show it as a work in progress
- [ ] after the first look is up, paste its link into itch/devlog.md and discord/announcement.md
- [x] discord invite: XWw63fcac

## platforms
| platform | shared piece | unique piece | copy |
| --- | --- | --- | --- |
| itch devlog | cover + 4 gifs | devlog text | itch/devlog.md |
| discord | same gifs + 25 s clip | same text as the devlog | discord/announcement.md |
| youtube | short + shorts thumbnail | 0:40 first look + thumbnail | youtube/metadata.md |
| instagram | reel | 4-slide carousel | instagram/caption.md |
| x | vertical video | bottles gif + link reply | x/posts.md |

## post order
1. youtube first look (the others link to it)
2. itch devlog
3. discord announcement
4. youtube short
5. instagram reel, carousel after
6. x video, gif and link as replies

## feedback to watch this cycle
- replies to "what should the bar get next?"
- reel/short: does the room pan hold the first 2 s
- whether people ask when the bar is playable

## recipe
**game commit:** erikjpet/beatthehouse branch `codex/luke-artist-handoff`, commit 4b073262 ("Play Bar 8-ball against the House on the live room table", 2026-12-12). not on main (main was 0013eb6e at capture time).
**capture settings:** Godot 4.6.stable.official.89cea1439 Movie Maker, `--rendering-driver opengl3 --audio-driver Dummy --fixed-fps 60 --write-movie <seg>.avi`, under Xvfb, with template/override.cfg in the project root to set a 1920x1080 viewport. run `godot --headless --import` once first. template/bar.gd drives each segment (`-- --segment=pan|door|bottles|counter|lamp|roompool2`) with template/rec.sh. the bar is entered with seed BTH-C03-F (a calm night with no event), object labels are switched off, and only the room area below the HUD (y ≥ 145) is used, so no money or heat numbers show. ring.png and dot.png are the pointer marks drawn over the takes.
**door ending:** template/capture_door.gd with template/door_mod.gd at `--fixed-fps 30`, same as cycle 02.
**music:** branding/current_in_game_music_playlist/07_bar.wav through template/notch_music.py.
**graphics:** `python3 design_c03.py <out> <stills dir> plan_c03.json` (stills are frames from the raw takes; the crops are in plan_c03.json). reads assets/art/environments/bar_fixtures.png and the logo from the game repo.
**edit:** template/build_cycle_media_c03.sh (xfade 0.3 s, loudnorm -14 LUFS, door ending overlaid on the last frame).
**tools:** Godot 4.6.stable.official.89cea1439, ffmpeg 6.1.1, Python 3.13 with Pillow 13.0. the scripts use the capture workstation's absolute paths (/home/user/...); change them to re-render.
