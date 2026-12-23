# `auto-power-profile` assumes a laptop

2026-11-05

`krypt system root` installs the script, its udev rule and the every-minute
`power-check.timer` everywhere. The script reads the fixed names
`/sys/class/power_supply/BAT0/capacity` and `AC/online`, so a battery or adapter
with another name is not read either. On the Arch desktop, which has no power
supply at all, each run logs errors from `cat` and `[`, then sets the `balanced`
profile and exits successfully (journal, 2026-12-24), so a profile chosen by
hand should not last past the next run.

Fix: have the script find supplies by their `type` file (`Battery`, leaving out
those whose `scope` is `Device`, as a mouse's is, and `Mains` for the adapter)
and exit early when there is no battery. Not enabling the timer in
`.local/bin/.root-configs` alone would leave the udev rule running the script.
