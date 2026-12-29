# Lara-f2 → NewTerm follow-up

## Current state

The `temp/newterm-beta` branch now contains:

- the upstream NewTerm source pinned at `cf74efb27e65a5cc7021c317c18d26b3e5cc6cb3`;
- an Ubuntu 24.04 validation job;
- a macOS 26 / Xcode 26.4 NewTerm archive job;
- unsigned IPA packaging and bundle-resource verification;
- documentation for producing the upstream rootless `.deb` with Theos.

## What is not part of this branch

Lara-f2's kernel read/write offsets, sandbox patches, RemoteCall/process injection, persistence, private entitlements, or hidden privilege path are not merged into NewTerm. I cannot provide a porting recipe for those mechanisms.

## Safe next step

If you want to continue yourself, build a user-space adapter only:

1. Keep NewTerm's `SubProcess`, PTY, terminal renderer, `libiosexec`, and login-helper code unchanged.
2. Add Lara-derived UI or capability-status code as a separate module under `App/UI/Lara/`.
3. Expose only documented, user-approved file operations through a small protocol.
4. Keep the adapter limited to app-container files and security-scoped files the user explicitly selected.
5. Test the adapter independently before connecting it to a NewTerm screen.

The detailed checklist and sample protocol are in [LARA_TO_NEWTERM_SAFE_INTEGRATION.md](LARA_TO_NEWTERM_SAFE_INTEGRATION.md).
