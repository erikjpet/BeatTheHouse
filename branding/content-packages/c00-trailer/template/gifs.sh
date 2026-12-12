#!/bin/bash
# gifs from trailer v8: name start dur crop(w:h:x:y)
V=$1; O=$2; mkdir -p $O
g(){ ffmpeg -loglevel error -y -ss $2 -t $3 -i $V -vf "crop=$4,fps=15,scale=640:360:flags=lanczos,split[a][b];[a]palettegen=max_colors=128:stats_mode=diff[p];[b][p]paletteuse=dither=bayer:bayer_scale=4:diff_mode=rectangle" $O/$1; }
g gif_01_packs.gif 16.4 3.4 1920:1080:0:0
g gif_02_peek.gif 22.5 5.1 1680:945:240:0
g gif_03_late_chip.gif 30.2 5.4 1920:1080:0:0
g gif_04_heat.gif 36.2 5.4 1480:832:40:30
g gif_05_grand_casino.gif 42.2 3.6 1920:1080:0:0
