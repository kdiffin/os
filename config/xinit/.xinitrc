#!/bin/sh
case ":$PATH:" in *":$HOME/.local/bin:"*) ;; *) PATH="$HOME/.local/bin:$PATH" ;; esac
case ":$PATH:" in *":$HOME/os/bin:"*) ;; *) [ -d "$HOME/os/bin" ] && PATH="$HOME/os/bin:$PATH" ;; esac
export PATH
xset r rate 250 40
xset s 300 300
xset dpms 300 600 900
xsetroot -solid "#242424"
feh --no-fehbg --bg-fill "$HOME/.config/wallpaper/void-gray.png"
exec i3
