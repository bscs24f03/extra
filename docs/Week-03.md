# Week 3 · Android build verification

26 December 2026 | Physical device acceptance pending

The local debug APK is `game/builds/MiniBattle-debug.apk`. Run the [build and device checks](../README.md#android-debug-build) from the repository root. No signing keys or device identifiers belong in this report.

- Package `org.bscs24f03.minibattle`, version 0.3.0-dev (1), API 24–35 minimum/target.
- SHA-256 of tested APK: `c696723711a8aff7fcd09c4d30f5792f00bab030d26811f0d7251728a0e1c67a`.
- Signature verification passed. The debug flag, launcher, INTERNET permission and ARMv7, ARM64 and x86-64 binaries were present.
- Godot 4.5.1, Temurin 17.0.21.1, SDK Build Tools 35.0.0 and Platform Tools 37.0.3 on Linux Mint 22.3.
- Desktop loopback and floor collision regression passed on port 17432.

## Android results

| Device | OS | Screen and app viewport | Launch | After Home and resume |
| --- | --- | --- | --- | --- |
| AOSP x86-64 emulator, host GPU | Android 11 | 540 × 960, landscape 960 × 540 | 60.0 FPS | 60.0 FPS |
| Phone A · RMX3939 | Android 16 | 720 × 1600, landscape 1600 × 720 | 57.3 FPS | 57.2 FPS |
| Phone B | Pending | Pending | Pending | Pending |

On the host GPU, the debug app stayed in the same process, reported floor contact twice and logged no Godot runtime errors. The resumed screen showed the grid, cube and status text. These are five-second samples of a simple test scene.

The first run with the emulator's SwiftShader backend failed shader linking and displayed a blank scene. Use host GPU acceleration for this emulator. The device test now checks logs for runtime errors as well as tracking rendered frames. Confirm the image visually on each phone.

## Remaining acceptance check

Phone A passed with the matching APK hash, floor contact and landscape rendering after resume. The grid and cube were visible. Test Phone B with the same APK before checking the second Week 3 box.
