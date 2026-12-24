# `krypt update` resets a machine's own desktop look

2026-12-24

The `dconf-load` hook runs `dconf load /` from the deployed `dconf/user.ini` on
every `krypt update`, so a Linux machine with a look of its own (light or dark,
fonts, icon theme) loses it each time. One machine reported this on 2026-12-24.
It also keeps its own `gtk-3.0/settings.ini`, `gtk-4.0/settings.ini`,
`xsettingsd.conf` and `.gtkrc-2.0`: krypt counts those as skipped conflicts, so
`krypt diff` is never clean there and `krypt update` exits 1.

- (a) Make the five files `[[template]]` entries instead of `[[link]]`s. krypt
  keeps a template that was edited on a machine and reports no problem, and an
  unedited one still follows the repo. The machine then puts its look into its
  own `~/.config/dconf/user.ini` once, and the hook loads that.
- (b) Give every machine the repo's look, and overwrite the local files.
- (c) Leave it: such a machine runs `krypt update --skip-hooks`, which also
  skips the plugin updates.

Recommendation: (a). It needs no change in krypt (read in `narrow_conflicts`,
not tried). The cost: a later change to the repo's look has to be copied by hand
to a machine that edited its copy.
