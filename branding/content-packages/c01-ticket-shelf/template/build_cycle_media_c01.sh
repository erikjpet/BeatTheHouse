#!/bin/bash
# cycle 01 v6 (final) media build: 3-minute walkthrough, reel/short, discord cut, gifs, stills, slides
set -euo pipefail
exec < /dev/null
RAW=/home/user/cap/raw; D=/home/user/work/c01v6/d; ST=/home/user/work/c01v6/st; TMP=/home/user/work/c01v6/seg
PLAN=/home/user/scripts/plan_c01_v6.json
MUS=/home/user/cap/mus_clean  # game music with the ~1.6 kHz ringing notched out (notch_music.py, same partials as trailer v8 / cycle 02)
OUT=/mnt/project-files/beat-the-house-content/cycles/c01-ticket-shelf
mkdir -p $TMP
ENC="-c:v libx264 -crf 18 -preset medium -pix_fmt yuv420p -an"

# seg <out> <base.png> <cap.png> <src> <ss> <t> <speed> <x> <y> <w> <h> [crop w:h:x:y]
seg() { local out=$1 base=$2 cap=$3 src=$4 ss=$5 t=$6 sp=$7 x=$8 y=$9 w=${10} h=${11} cr=${12:-none}
  local cf=""; [ "$cr" != none ] && cf="crop=$cr,"
  ffmpeg -nostdin -v error -y -loop 1 -i $base -ss $ss -t $t -i $RAW/$src.avi -loop 1 -i $cap -filter_complex "\
[1:v]setpts=(PTS-STARTPTS)/$sp,${cf}scale=$w:$h:flags=lanczos,setsar=1[b];[0:v][b]overlay=$x:$y:shortest=1[o];[o][2:v]overlay=0:0:shortest=1,fps=60,format=yuv420p[v]" \
   -map "[v]" $ENC $out; }
card() { ffmpeg -nostdin -v error -y -loop 1 -t $2 -i $1 -vf "fps=60,format=yuv420p" $ENC $3; }

# chain <out> <door 0|1> <files...>: video xfade 0.3 s, then a music bed (door=1 adds the shutter sound and fades the music under it)
DOOR=/home/user/cap/door; SFX=/home/user/cap/door_sfx.wav
chain() { local out=$1 door=$2; shift 2; local files=("$@") XF=0.3 inputs="" fc="" acc=0 last="0:v" n=${#files[@]}
  for f in "${files[@]}"; do inputs+=" -i $f"; done
  for ((k=1;k<n;k++)); do d=$(ffprobe -v error -show_entries format=duration -of csv=p=0 ${files[$((k-1))]})
    acc=$(python3 -I -c "print(round($acc+$d-$XF,3))")
    fc+="[$last][$k:v]xfade=transition=fade:duration=$XF:offset=$acc[x$k];"; last="x$k"; done
  ffmpeg -nostdin -v error -y $inputs -filter_complex "${fc%;}" -map "[$last]" $ENC $TMP/_chain.mp4
  local L=$(ffprobe -v error -show_entries format=duration -of csv=p=0 $TMP/_chain.mp4)
  if [ "$door" = 1 ]; then
    local ds=$(python3 -I -c "print(round($L-5.0,3))"); local ms=$(python3 -I -c "print(round($L-4.6,2))")
    ffmpeg -nostdin -v error -y -i $TMP/_chain.mp4 -i $MUS/10_jazz_club.wav -i $MUS/09_small_underground_casino.wav -i $SFX -filter_complex "\
[1:a][2:a]acrossfade=d=4,atrim=0:$L,afade=t=in:d=0.8,afade=t=out:st=$ms:d=3.6,aformat=channel_layouts=stereo,volume=0.55[m];\
[3:a]volume=11dB,adelay=$(python3 -I -c "print(int($ds*1000))")|$(python3 -I -c "print(int($ds*1000))"),aformat=channel_layouts=stereo[s];\
[m][s]amix=inputs=2:normalize=0:duration=first,loudnorm=I=-14:TP=-1.5:LRA=11[a]" \
     -map 0:v -map "[a]" -c:v copy -c:a aac -b:a 192k -ar 48000 -movflags +faststart -shortest $out
  else
  ffmpeg -nostdin -v error -y -i $TMP/_chain.mp4 -i $MUS/10_jazz_club.wav -i $MUS/09_small_underground_casino.wav -filter_complex "\
[1:a][2:a]acrossfade=d=4,atrim=0:$L,afade=t=in:d=0.8,afade=t=out:st=$(python3 -I -c "print(round($L-2.5,2))"):d=2.5,aformat=channel_layouts=stereo,loudnorm=I=-14:TP=-1.5:LRA=11[a]" \
   -map 0:v -map "[a]" -c:v copy -c:a aac -b:a 192k -ar 48000 -movflags +faststart -shortest $out
  fi; }
# door_end <prev clip> <out>: hold the last frame of the previous clip and drop the shutters with the logo plate over it
door_end() { ffmpeg -nostdin -v error -y -sseof -0.05 -i $1 -frames:v 1 -update 1 $TMP/_last.png
  ffmpeg -nostdin -v error -y -loop 1 -t 5 -i $TMP/_last.png -framerate 30 -i $DOOR/door_%03d.png -filter_complex "[0:v]fps=60[b];[1:v]fps=60,format=rgba[d];[b][d]overlay=0:0:shortest=1,fade=t=out:st=4.2:d=0.8,format=yuv420p[v]" -map "[v]" -t 5 $ENC $2; }

jq_list() { python3 -I -c "import json,sys;p=json.load(open('$PLAN'));[print(i,c['src'],c['ss'],c['t'],c.get('speed',1),c.get('crop','none'),c.get('vcrop',c.get('crop','none')),c.get('tall',0)) for i,c in enumerate(p['$1'])]"; }

# --- walkthrough (horizontal, ~3 min)
card $D/h_intro.png 3.5 $TMP/w_intro.mp4
W=($TMP/w_intro.mp4)
while read i src ss t sp cr vcr tall <&3; do n=$(printf %02d $i)
  seg $TMP/w$n.mp4 $D/h_base.png $D/w_cap$n.png $src $ss $t $sp 192 184 1536 864 $cr; W+=($TMP/w$n.mp4); done 3< <(jq_list walk)
door_end ${W[-1]} $TMP/w_door.mp4; W+=($TMP/w_door.mp4)
chain $OUT/youtube/c01_youtube_walkthrough_1920x1080.mp4 1 "${W[@]}"

# --- reel / short / x (vertical) and discord cut (horizontal), same clips
V=(); H=()
while read i src ss t sp cr vcr tall <&3; do n=$(printf %02d $i)
  if [ "$tall" = 1 ]; then seg $TMP/v$n.mp4 $D/v_base_tall.png $D/v_cap$n.png $src $ss $t $sp 40 700 1000 1125 $vcr
  else seg $TMP/v$n.mp4 $D/v_base.png $D/v_cap$n.png $src $ss $t $sp 40 700 1000 563 $vcr; fi; V+=($TMP/v$n.mp4)
  seg $TMP/h$n.mp4 $D/h_base.png $D/hr_cap$n.png $src $ss $t $sp 192 184 1536 864 $cr; H+=($TMP/h$n.mp4); done 3< <(jq_list reel)
card $D/v_end.png 2.4 $TMP/v_end.mp4; V+=($TMP/v_end.mp4)
door_end ${H[-1]} $TMP/h_door.mp4; H+=($TMP/h_door.mp4)
chain $OUT/core/c01_core_vertical_1080x1920.mp4 0 "${V[@]}"
chain $TMP/discord_full.mp4 1 "${H[@]}"
ffmpeg -nostdin -v error -y -i $TMP/discord_full.mp4 -vf scale=1280:-2:flags=lanczos -r 30 -c:v libx264 -crf 25 -preset slow -pix_fmt yuv420p -movflags +faststart -c:a aac -b:a 128k $OUT/discord/c01_discord_clip_1280x720.mp4
for d in youtube/c01_youtube_short instagram/c01_instagram_reel x/c01_x_video; do cp $OUT/core/c01_core_vertical_1080x1920.mp4 $OUT/${d}_1080x1920.mp4; done

# --- stills, slides, gifs
cp $D/bundles_boxes_1920x1080.png $OUT/itch/c01_itch_bundles_boxes_1920x1080.png
cp $D/bundles_boxes_1920x1080.png $OUT/discord/c01_discord_bundles_boxes_1920x1080.png
cp $D/cover_1920x1080.png $OUT/itch/c01_itch_cover_1920x1080.png
cp $D/thumb_1280x720.png $OUT/youtube/c01_youtube_thumbnail_1280x720.png
for k in $(seq 1 $(ls $D/ig_0*.png | wc -l)); do cp $D/ig_0$k.png $OUT/instagram/c01_instagram_slide_0${k}_1080x1350.png; done
# gifc <out.gif> <src:ss:t:crop|none> ...: pieces at 640x360, 15 fps, joined, one palette
gifc() { local out=$1; shift; local inputs="" fc="" k=0
  for p in "$@"; do IFS=: read src ss t cw ch cx cy <<< "$p"; local cf=""; [ -n "${cw:-}" ] && cf="crop=$cw:$ch:$cx:$cy,"
    inputs+=" -ss $ss -t $t -i $RAW/$src.avi"; fc+="[$k:v]setpts=PTS-STARTPTS,${cf}scale=640:360:flags=lanczos,setsar=1,fps=15[p$k];"; k=$((k+1)); done
  local cat=""; for ((j=0;j<k;j++)); do cat+="[p$j]"; done
  ffmpeg -nostdin -v error -y $inputs -filter_complex "${fc}${cat}concat=n=$k:v=1:a=0,split[a][b];[a]palettegen=max_colors=128:stats_mode=diff[p];[b][p]paletteuse=dither=bayer:bayer_scale=4:diff_mode=rectangle" $out; }
G=$TMP/gif; mkdir -p $G
gifc $G/01_booster.gif booster:3.4:8.0
gifc $G/02_series.gif p_road:3.3:3.6:1520:855:200:110 p_neon:3.3:3.6:1520:855:200:110 p_sun2:3.3:3.6:1520:855:200:110
gifc $G/03_scratch.gif vd3:33.0:4.6:1240:698:340:110 vd3:42.2:5.6:1240:698:340:110 scratch:7.6:4.8:1100:619:410:230
gifc $G/04_table.gif tb1:2.8:2.6:1564:880:180:200 tb1:7.2:2.6:1564:880:180:200 tb1:10.6:6.6:1564:880:180:200
gifc $G/05_binder.gif fill:2.4:4.4 fill_neon:11.5:3.2 fill_sun:14.5:4.6
for g in 01_booster 02_series 03_scratch 04_table 05_binder; do cp $G/$g.gif $OUT/itch/c01_itch_gif_${g}_640x360.gif; cp $G/$g.gif $OUT/discord/c01_discord_gif_${g}_640x360.gif; done
cp $G/04_table.gif $OUT/x/c01_x_table_640x360.gif
du -ah $OUT | sort -k2 | grep -v '\.md$'
