# SSH logins to Windows are elevated

2026-11-27

Windows OpenSSH gives an admin account its full token, with no setting to log in
filtered, so every SSH session is elevated, and starship's `username` module
shows `Administrator` (its label for an elevated session; `whoami` is still the
user). Deferred by the owner on 2026-11-27, keeping the elevated login for now.

The planned fix is a normal-user shell with a `sudo`, built on gsudo (scoop
`main`): the profile of the elevated login starts
`gsudo --integrity Medium pwsh`, authorizes it with `gsudo cache on --pid <pid>`
(no UAC needed from an elevated parent, which matters as no UAC prompt can show
over SSH), and aliases `sudo` to `gsudo`. It is equivalent to NOPASSWD sudo: it
guards against accidents and is no security boundary.

Unverified: whether gsudo's Medium token drops Administrators or only lowers the
integrity level, and whether it can cross
[scoop's junctions](../windows.md#elevated-sessions-and-scoops-junctions), which
would make `shims-elevated` unneeded over SSH. A separate standard account for
SSH is no alternative: it cannot elevate over SSH at all, since UAC needs the
desktop.
