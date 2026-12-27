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

## Foundry · 0.5.0-dev · build verification

[Map overview](Foundry.png) · [Controls and routes](../README.md#foundry-routes)

The new yard uses instanced boxes and drums with separate collision volumes. Both ramps reach the elevated decks. A complete crossing test confirmed that a standing player can walk between them without jumping. Walk or run against a low crate to mantle. The controller checks the 0.92 m limit, headroom and forward clearance before climbing.

All 45 headless checks passed. The graphical suite passed 44 checks before the final bridge opening adjustment. The final layout was rendered again and the crossing test was added to the headless suite. The separate client/server smoke test also passed.

Holding peek limits sprinting to walking speed. From prone all three controls request standing. Jump from crouch requests standing without a jump. The crouch center uses the reported screen DPI for a one-inch top and right inset, constrained on small screens.

Signed debug APK version code 5 passed signature, INTERNET permission, package and ABI checks. SHA-256: `496be88fb70aebc4d95b27b1dbf89040dc39029721b375f2f75271f8d0fc004f`.

## Foundry phone test · 27 December 2026

Installed version code 5 on the RMX3939 running Android 16. The installed APK matched the SHA-256 above. At 1600 × 720 the five-second samples reached 41.1 FPS on launch and 41.2 FPS after resume. Both reported floor contact. These samples exceed the 30 FPS target but do not measure sustained performance.

Android taps on the phone verified all nine transitions at spawn. These results supersede the earlier prone-to-crouch behavior.

| Starting stance | Jump | Crouch | Prone |
| --- | --- | --- | --- |
| Standing | Airborne | Crouching | Prone |
| Crouching | Standing | Standing | Prone |
| Prone | Standing | Standing | Standing |

A diagonal joystick hold triggered Climbing at a gold-strapped crate and ended standing on top. With sprint held via Android key input, touching each peek button changed Running to Walking and leaned the character toward that side. Each release restored Running. The center rail blocked forward movement. The phone check verified movement states, while the 45 passing local checks covered the speed cap and its release.

The player climbed the orange ramp, crossed the bridge to the teal deck without jumping and returned to ground level on the opposite side. Off-center approaches hit the parapet as expected. Week 6 remains open for a manual touch lap, physical button spacing, camera clearance and animation review.

## Camera, movement and graphics · 27 December 2026 · 0.5.1-dev

Installed version code 6 on the RMX3939, Android 16, Mali-G57 at 1600 × 720. The installed package matched the signed local APK (SHA-256 `ca6580bc295a7d2528195e099fd04c6c4cfbcb97788074ca4903907aa02b5e6a`). All 52 local checks passed in both graphical and headless runs. The phone used the default visual effects.

| Android input | Observed on the phone |
| --- | --- |
| Crouch, prone, then stand at spawn | The skyline and bridge stayed fixed as the body lowered and rose. |
| Joystick right and left | The character turned into each direction while the camera kept its heading. |
| Lower crouch, prone on its right, jump above prone | Each button activated the expected action. Jump showed Airborne followed by Standing. |
| Left and right peek | Each original button highlighted on hold and cleared on release. |

The five-second samples reached 38.1 FPS on launch and 38.2 after resume, with floor contact both times. During ten alternating lateral joystick holds, Android SurfaceFlinger reported 407 presented frames over 10.93 seconds (37.2 FPS). These samples exceeded the 30 FPS target. Launch and resume averaged about 3 FPS less than 0.5.0. No Godot runtime errors appeared in the sampled log.

These were scripted Android inputs on a physical phone. A manual lap for comfort, camera clearance around obstacles and sustained performance under heat remains open.
