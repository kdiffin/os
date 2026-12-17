#!/bin/sh
xset s 300 300
xset dpms 300 600 900
xsetroot -solid "#242424"
feh --no-fehbg --bg-fill "$HOME/.config/wallpaper/void-gray.png"
exec i3
