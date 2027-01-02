# `.swap` can leave a machine without working swap

2027-01-02

Found while reviewing the laptop/desktop split of `.local/bin/.swap`; none of it
is new there.

- A failed `swapoff -a` is ignored and `/swap` is deleted anyway, so the old
  swap stays active on a file that no longer has a name.
- The old file is removed before the new one is created, so a full disk leaves
  no swap at all.
- The fstab check matches any text containing `/swap`, such as `/swapfile` or a
  comment. No entry is then added, `swapon -a` does not activate `/swap`, and
  the script still reports success.
- Hibernate mode replaces `/etc/cmdline.d/root.conf` with `/proc/cmdline`, which
  loses edits made since the last boot.

Separately, `.local/bin/.menu-power` and ly's F4 key (`.root/etc/ly/config.ini`)
still offer Hibernate on machines where `.swap` turned it off, and there it
fails.
