# Week 6 · Four-contact and stance checks

26 December 2026 · RMX3939 · Android 16 · 1600 × 720 landscape

The signed 0.4.1-dev APK (version code 3) updated the existing game. The installed SHA-256 matched the local APK, `15a2db7346e7d9afcc02c25897b5d23b1440d9ed7b878d410ef52bac7ebace86`. Signing keys and builds remain local.

## Stance results

On the open spawn pad, Android taps produced the following states. All nine transitions passed.

| Starting stance | Stand | Crouch | Prone |
| --- | --- | --- | --- |
| Standing | Standing | Crouching | Prone |
| Crouching | Standing | Standing | Prone |
| Prone | Standing | Crouching | Standing |

## Four simultaneous contacts

A temporary Android instrumentation test sent a single multi-pointer gesture to the installed game. These were software-generated Android touches on the real phone. The test did not measure the touch panel's ability to sense four human fingertips.

1. Hold the joystick forward, place a second pointer in the look area, hold left peek and press crouch with the fourth pointer.
2. Drag the look pointer right with all four down. The camera turned while the character moved, leaned and crouched.
3. Release crouch. The character stayed crouched, moving and leaning. Release peek. Lean stopped while movement continued.
4. Release the joystick. The stick centered while the remaining look pointer could still turn the camera. Release look. The character stayed crouched with no held actions.

The temporary test package was removed and the game reopened normally. The desktop movement suite also passed all 27 checks, including the low-clearance stance guard.

## Performance and remaining work

| Build | Launch FPS | Resume FPS |
| --- | ---: | ---: |
| 0.4.0-dev baseline | 30.3 | 30.4 |
| 0.4.1-dev first run | 21.6 | 21.1 |
| 0.4.1-dev repeat | 21.9 | 21.8 |

Both normal runs resumed with floor contact. These five-second samples are below the 30 FPS goal. Profile before attributing the drop to a specific change. Week 6 remains open for frame-rate recovery, camera clearance, pace and animation review and a full lap with manual touch input.

## Peek camera follow-up · 0.4.2-dev

Installed version code 4 on the same RMX3939. The installed APK matched SHA-256 `0c75900016d9e7109daea68709233027ab34698d320c7b640d19cf603abbd547`. Launch and resume passed at 1600 × 720 with floor contact. Five-second samples were 20.8 FPS on launch, 21.6 FPS after resume and 22.1 FPS on a second launch. These samples remain below the 30 FPS goal.

Android touch events exercised one held pointer per side on the physical phone. Game screenshots confirmed each step.

| Control | Horizontal drag | Vertical drag | Release |
| --- | --- | --- | --- |
| Left peek | Turned left while leaning left | Looked up without losing lean | Stood upright and retained the new view |
| Right peek | Turned right while leaning right | Looked down without losing lean | Stood upright and retained the new view |

All 31 desktop checks passed, including four peek-drag and release assertions. This follow-up covers same-finger camera control. The four-contact device test above was on 0.4.1-dev. The full lap and refinement work remain open.
