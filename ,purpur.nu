#!/usr/bin/env nu
swaymsg 'output eDP-1 disable'
swaymsg 'output DP-3 enable mode 3840x2160 pos 2560 0 transform normal scale 1.5'
swaymsg 'output DP-2 enable mode 3840x2160 pos 0 0 transform normal scale 1.5'
