# DynamicIslandOff

Live Dynamic Island suppression for `jinsb`, packaged in the same Theos source
layout as `tweak_sources/Cylinder`.

Copy this folder to `tweak_sources/DynamicIslandOff/`, then run:

```sh
tools/add_tweak.sh tweak_sources/DynamicIslandOff
```

The tweak hides the live `SBSystemAperture` container/window classes and checks
again after the system recreates them. `jinsb` restores
`setHidden:NO` and `setUserInteractionEnabled:YES` when its tweak session
ends, so the change is temporary and does not require a respring.

This replaces the old plist-only approach:
`SBSuppressDynamicIslandCompletely` was not a live tweak.
