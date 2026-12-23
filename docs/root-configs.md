# Root configs

`krypt system root` applies `.root/` on Arch; the README's "Fresh Arch install"
says what it does.

## TPM2 unlock after systemd 262

systemd 262 adds `systemd-pcrosseparator.service`, which runs in the initrd
before `cryptsetup.target` and extends PCRs 0-7, 9 and 12-14 with
`os-separator`. A `systemd-tpm2` token sealed to PCR 7 under an older systemd no
longer matches, so `systemd-cryptsetup` logs "TPM policy does not match current
system state" and falls back to the passphrase. Seen on the first boot after
upgrading systemd 261.2 to 262.2 (2026-11-27).

The fix is to re-enroll from the running system, whose PCR 7 already includes
the separator:

```sh
sudo systemd-cryptenroll --wipe-slot=tpm2 --tpm2-device=auto --tpm2-pcrs=7 <luks partition>
```

Any other machine unlocking through the TPM needs the same after its upgrade.
Nothing in this repo sets up TPM unlock; it is enrolled by hand per machine.

Considered and not done: binding to a signed PCR 11 policy (a `ukify`-signed
UKI), which would survive such changes but needs signing keys in the mkinitcpio
preset.

## Firewall

ufw opens SSH alone, by decision (2026-11-05). The old `.deps` script also
allowed http, https, mdns (5353), 42069, 9993/udp (zerotier), 11434 (ollama) and
Steam's 27031-27036/udp and 27040/tcp. `krypt system root` does not remove rules
a machine already has, so machines set up by the old script keep those ports
until `sudo ufw delete` removes them.

## Limits

- **Only the default clone path.** `krypt system root` runs
  `${XDG_CONFIG}/krypt/repo/.local/bin/.root-configs`, because krypt has no
  variable for its repo path and `krypt setup` runs hooks before the first
  `krypt link`. A repo placed elsewhere with `krypt init --repo-path` has to run
  its own copy of the script.
- **No drift report for `/`.** `krypt diff` covers only `[[link]]` destinations,
  and `krypt update` does not reapply `.root/`, so a machine's `/etc` can drift
  unnoticed: `slowassdell`'s `/etc/gai.conf` lacked the repo's
  `precedence ::ffff:0:0/96 100` (prefer IPv4) until it was reinstalled on
  2026-11-11.
- **No microcode package.** `mkinitcpio.conf` has the `microcode` hook, but no
  deps group installs `intel-ucode` or `amd-ucode`, since which one is right
  depends on the CPU; the hook adds nothing without one. Installing it is a
  manual step in the README.
