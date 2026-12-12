#!/bin/bash
cd /home/user/barwt
for s in "$@"; do
  DISPLAY=:99 timeout 900 /home/user/godot/godot --rendering-driver opengl3 --audio-driver Dummy --fixed-fps 60 --write-movie /home/user/cap/raw/$s.avi --path . --script /home/user/capwork/bar.gd -- --segment=$s > /home/user/cap/raw/$s.log 2>&1
  echo "$s $(grep -c 'SCRIPT ERROR' /home/user/cap/raw/$s.log) errs $(grep CAP_DONE /home/user/cap/raw/$s.log) $(ls -la /home/user/cap/raw/$s.avi 2>/dev/null| awk '{print $5}')"
done
