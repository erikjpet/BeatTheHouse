#!/bin/bash
# cycle 03 bar art: first-look video + discord cut with the shutter and logo ending, reel/short, gifs, slides
# raw takes = bar.gd segments recorded with rec.sh on codex/luke-artist-handoff (4b073262); room area only (y>=145), no HUD
set -euo pipefail
exec < /dev/null
RAW=/home/user/cap/raw; D=/home/user/work/c03/d; TMP=/home/user/work/c03/seg
PLAN=/home/user/scripts/plan_c03.json
MUS=/home/user/cap/mus_bar.wav  # the game's 07_bar.wav with the ringing notched out (notch_music.py)
OUT=/mnt/project-files/beat-the-house-content/cycles/c03-bar-art
mkdir -p $TMP
ENC="-c:v libx264 -crf 18 -preset medium -pix_fmt yuv420p -an"

# seg <out> <base.png> <cap.png> <src> <ss> <t> <x> <y> <w> <h> [crop w:h:x:y] [heat 0|1]
# heat=1 copies the enlarged heat bar from the top left of the trailer frame into the corner of a cropped (tall) shot
seg() { local out=$1 base=$2 cap=$3 src=$4 ss=$5 t=$6 x=$7 y=$8 w=$9 h=${10} cr=${11:-none} heat=${12:-0}
  local cf=""; [ "$cr" != none ] && cf="crop=$cr,"
  local fc="[1:v]setpts=PTS-STARTPTS,split[s][hs];[s]${cf}scale=$w:$h:flags=lanczos,setsar=1[b];[0:v][b]overlay=$x:$y:shortest=1[o0];"
  if [ "$heat" = 1 ]; then fc+="[hs]crop=490:205:45:45[hb];[o0][hb]overlay=$((x+20)):$((y+20)):shortest=1[o1];"
  else fc+="[hs]nullsink;[o0]null[o1];"; fi
  ffmpeg -nostdin -v error -y -loop 1 -i $base -ss $ss -t $t -i $RAW/$src.avi -loop 1 -i $cap -filter_complex "${fc}[o1][2:v]overlay=0:0:shortest=1,fps=60,format=yuv420p[v]" \
   -map "[v]" $ENC $out; }
card() { ffmpeg -nostdin -v error -y -loop 1 -t $2 -i $1 -vf "fps=60,format=yuv420p" $ENC $3; }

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
    ffmpeg -nostdin -v error -y -i $TMP/_chain.mp4 -stream_loop 2 -i $MUS -i $SFX -filter_complex "\
[1:a]atrim=0:$L,afade=t=in:d=0.8,afade=t=out:st=$ms:d=3.6,aformat=channel_layouts=stereo,volume=0.55[m];\
[2:a]volume=11dB,adelay=$(python3 -I -c "print(int($ds*1000))")|$(python3 -I -c "print(int($ds*1000))"),aformat=channel_layouts=stereo[s];\
[m][s]amix=inputs=2:normalize=0:duration=first,loudnorm=I=-14:TP=-1.5:LRA=11[a]" \
     -map 0:v -map "[a]" -c:v copy -c:a aac -b:a 192k -ar 48000 -movflags +faststart -shortest $out
  else
  ffmpeg -nostdin -v error -y -i $TMP/_chain.mp4 -stream_loop 2 -i $MUS -filter_complex "\
[1:a]atrim=0:$L,afade=t=in:d=0.8,afade=t=out:st=$(python3 -I -c "print(round($L-2.5,2))"):d=2.5,aformat=channel_layouts=stereo,loudnorm=I=-14:TP=-1.5:LRA=11[a]" \
   -map 0:v -map "[a]" -c:v copy -c:a aac -b:a 192k -ar 48000 -movflags +faststart -shortest $out
  fi; }
door_end() { ffmpeg -nostdin -v error -y -sseof -0.05 -i $1 -frames:v 1 -update 1 $TMP/_last.png
  ffmpeg -nostdin -v error -y -loop 1 -t 5 -i $TMP/_last.png -framerate 30 -i $DOOR/door_%03d.png -filter_complex "[0:v]fps=60[b];[1:v]fps=60,format=rgba[d];[b][d]overlay=0:0:shortest=1,fade=t=out:st=4.2:d=0.8,format=yuv420p[v]" -map "[v]" -t 5 $ENC $2; }

jq_list() { python3 -I -c "import json,sys;p=json.load(open('$PLAN'));[print(i,c['src'],c['ss'],c['t'],c.get('crop','none'),c.get('vcrop',c.get('crop','none')),c.get('tall',0),c.get('heat',0)) for i,c in enumerate(p['$1'])]"; }

# --- walkthrough (horizontal)
card $D/h_intro.png 3.5 $TMP/w_intro.mp4
W=($TMP/w_intro.mp4)
while read i src ss t cr vcr tall heat <&3; do n=$(printf %02d $i)
  seg $TMP/w$n.mp4 $D/h_base.png $D/w_cap$n.png $src $ss $t 192 184 1536 864 $cr; W+=($TMP/w$n.mp4); done 3< <(jq_list walk)
door_end ${W[-1]} $TMP/w_door.mp4; W+=($TMP/w_door.mp4)
chain $OUT/youtube/c03_youtube_firstlook_1920x1080.mp4 1 "${W[@]}"

# --- reel / short / x (vertical) and discord cut (horizontal), same clips
V=(); H=()
while read i src ss t cr vcr tall heat <&3; do n=$(printf %02d $i)
  if [ "$tall" = 1 ]; then seg $TMP/v$n.mp4 $D/v_base_tall.png $D/v_cap$n.png $src $ss $t 40 700 1000 1125 $vcr $heat
  else seg $TMP/v$n.mp4 $D/v_base.png $D/v_cap$n.png $src $ss $t 40 700 1000 563 $vcr; fi; V+=($TMP/v$n.mp4)
  seg $TMP/h$n.mp4 $D/h_base.png $D/hr_cap$n.png $src $ss $t 192 184 1536 864 $cr; H+=($TMP/h$n.mp4); done 3< <(jq_list reel)
card $D/v_end.png 2.4 $TMP/v_end.mp4; V+=($TMP/v_end.mp4)
door_end ${H[-1]} $TMP/h_door.mp4; H+=($TMP/h_door.mp4)
chain $OUT/core/c03_core_vertical_1080x1920.mp4 0 "${V[@]}"
chain $TMP/discord_full.mp4 1 "${H[@]}"
ffmpeg -nostdin -v error -y -i $TMP/discord_full.mp4 -vf scale=1280:-2:flags=lanczos -r 30 -c:v libx264 -crf 25 -preset slow -pix_fmt yuv420p -movflags +faststart -c:a aac -b:a 128k $OUT/discord/c03_discord_clip_1280x720.mp4
for d in youtube/c03_youtube_short instagram/c03_instagram_reel x/c03_x_video; do cp $OUT/core/c03_core_vertical_1080x1920.mp4 $OUT/${d}_1080x1920.mp4; done

# --- cover, thumbnail, slides, gifs
cp $D/cover_1920x1080.png $OUT/itch/c03_itch_cover_1920x1080.png
cp $D/thumb_1280x720.png $OUT/youtube/c03_youtube_thumbnail_1280x720.png
cp $D/short_thumb_1080x1920.png $OUT/youtube/c03_youtube_short_thumbnail_1080x1920.png
for k in $(seq 1 $(ls $D/ig_0*.png | wc -l)); do cp $D/ig_0$k.png $OUT/instagram/c03_instagram_slide_0${k}_1080x1350.png; done
gifc() { local out=$1; shift; local inputs="" fc="" k=0
  for p in "$@"; do IFS=: read src ss t cw ch cx cy <<< "$p"; local cf=""; [ -n "${cw:-}" ] && cf="crop=$cw:$ch:$cx:$cy,"
    inputs+=" -ss $ss -t $t -i $RAW/$src.avi"; fc+="[$k:v]setpts=PTS-STARTPTS,${cf}scale=640:360:flags=lanczos,setsar=1,fps=15[p$k];"; k=$((k+1)); done
  local cat=""; for ((j=0;j<k;j++)); do cat+="[p$j]"; done
  ffmpeg -nostdin -v error -y $inputs -filter_complex "${fc}${cat}concat=n=$k:v=1:a=0,split[a][b];[a]palettegen=max_colors=128:stats_mode=diff[p];[b][p]paletteuse=dither=bayer:bayer_scale=4:diff_mode=rectangle" $out; }
G=$TMP/gif; mkdir -p $G
gifc $G/01_room.gif pan:5.0:4.0:1662:935:129:145
gifc $G/02_bottles.gif bottles:1.9:4.6:1280:720:340:150
gifc $G/03_stools.gif counter:2.4:3.6:1440:810:280:200
gifc $G/04_pool.gif roompool2:1.9:3.8:1120:630:715:375
for g in 01_room 02_bottles 03_stools 04_pool; do cp $G/$g.gif $OUT/itch/c03_itch_gif_${g}_640x360.gif; cp $G/$g.gif $OUT/discord/c03_discord_gif_${g}_640x360.gif; done
cp $G/02_bottles.gif $OUT/x/c03_x_bottles_640x360.gif
du -ah $OUT | sort -k2 | grep -v '\.md$'
