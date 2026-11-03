#!/usr/bin/env nu
swaymsg 'output DP-1 disable'
swaymsg 'output DP-2 disable'
swaymsg 'output DP-3 disable'
swaymsg 'output HDMI-A-2 disable'
swaymsg 'output eDP-1 enable mode 1920x1080 pos 0 0 transform normal scale 1'
