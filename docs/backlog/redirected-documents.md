# The PowerShell profile misses a redirected Documents folder

2026-09-15

krypt resolves `${DOCUMENTS}` to `Documents` under the home directory
(`Resolver` in krypt-core's `paths/resolve.rs`, read at v0.8.0). When Windows
redirects Documents, as OneDrive folder backup does, the profile is deployed
where PowerShell does not read it. It was not an issue on the machine in use
when this was raised.

- (a) Have krypt resolve the Documents known folder unless `HOME` is overridden,
  which keeps sandboxed runs working.
- (b) Set `[paths] DOCUMENTS` by hand on each machine that needs it.

Recommendation: (a), a suggestion and not an answer. (b) only helps someone who
has already noticed that the profile does not load.
