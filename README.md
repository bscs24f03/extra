# Mini Battle

**Solo practice · 0.5.11-dev** opens directly in Foundry, an outdoor industrial arena. No login, second player or network connection is needed. The character holds a pistol with both hands. Tap Fire for a single shot or hold it for six shots per second. The crosshair selects the intended target. The first solid object in the pistol’s path takes the hit, even when the camera sees over cover. Each magazine holds 40 rounds with unlimited practice reserves. Empty magazines reload automatically in 1.8 seconds. Holding Fire resumes shooting after the reload. The bottom bar shows health out of 100.

The upper-right minimap shows the full arena from above. The mint dot tracks your position. The map stays fixed as you turn.
The player uses an original 15-joint human rig. Foot placement follows the floor normal, the stride responds to travel speed and the knees flex on landing. Ground movement uses a single acceleration limit in every direction. Air steering is weaker.

## Play offline

After a fresh checkout, run `~/.local/bin/godot-4.5.1 --headless --editor --import --path game` once to import the control icons.

From the project root run `~/.local/bin/godot-4.5.1 --path game` or open Mini Battle on Android after installing the new APK.

| Action | Android | Desktop |
| --- | --- | --- |
| Fire pistol | Tap or hold the upper-left FIRE button | F, right mouse button or FIRE |
| Reload | Tap the circular arrow left of Crouch | R |
| Walk / run | Drag the left stick partway / to its edge | WASD / hold Shift |
| Auto-run | Tap RUN above the stick. Tap STOP or use the stick to cancel. | Click RUN / STOP |
| Turn and look | Swipe the open right side | Drag with left mouse button |
| Jump | Tap Jump while standing | Space |
| Crouch / prone / stand | Tap the stance icon | C / Z / X |

Move, look, fire and change stance together. Each finger keeps its action until release. Only a drag starting on the open right half rotates the shoulder camera. Backpedaling and diagonal movement keep the character facing forward. A sharp sideways push turns the body independently. Firing realigns the pistol with the crosshair.

| Current stance | Jump | Crouch | Prone |
| --- | --- | --- | --- |
| Standing | Jump | Crouch | Prone |
| Crouching | Stand | Stand | Prone |
| Prone | Stand | Stand | Stand |

The standing figure always requests standing. A low ceiling blocks any change that would not fit.

The Fire button matches the joystick in size and sits directly above it near the top edge. The center dot is separated from the four crosshair arms. The crosshair selects the first solid surface along the camera ray. Shots leave up to 16 impact marks.

![Pistol shooting in Foundry](docs/Shooting-056.png)

### Foundry routes

Foundry uses metallic and roughness materials, seeded foliage, simulated sparks, ray-marched vent vapor and screen-space reflections on wet concrete. Launch with `-- --lite` to skip vapor and reflections.

![Foundry overview](docs/Foundry.png)

Walk or run straight into a low wooden box with gold straps to climb automatically. A standing player can climb up to 0.92 m, half the character height. Tall boxes, barriers and obstructed landings reject the climb. Pressing Jump while standing still performs a normal jump.

Take either sloped ramp to the upper galleries and cross the bridge. The center lane has a jump rail and a low crawl passage. The outside lanes have staggered walls, barrels and crates for peeking.

Run `~/.local/bin/godot-4.5.1 --headless --path game --script practice-test.gd` for the movement checks. Use `shooting-test.gd` in the same command for firing checks. The network test below is a separate diagnostic.

To compare desktop builds, run `~/.local/bin/godot-4.5.1 --path game --disable-vsync --resolution 1600x720 --script movement-benchmark.gd`. Append `-- --fire` to measure held fire. The benchmark reports three four-second lateral movement samples after warmup. Compare on the same hardware with the same settings. Android performance requires a separate device run.

## Setup on Linux Mint 22.3 x86-64

Tested with Git 2.43.0 and standard Godot 4.5.1 stable (f62fdbde1), GDScript and the Compatibility renderer. No plugins required. The verified executable is already installed on the development laptop. For another Mint machine with Git, curl and unzip installed, run the following in a new temporary directory.

```sh
set -e
base=https://github.com/godotengine/godot/releases/download/4.5.1-stable
file=Godot_v4.5.1-stable_linux.x86_64
curl -fsSLO "$base/$file.zip"
curl -fsSLO "$base/SHA512-SUMS.txt"
grep -F "$file.zip" SHA512-SUMS.txt | sha512sum -c -
unzip "$file.zip"
install -Dm755 "$file" "$HOME/.local/bin/godot-4.5.1"
```

## Fresh checkout

```sh
git clone https://github.com/bscs24f03/extra.git
cd extra
sh game/test.sh
```

Expect CONNECTED, a PEER ID and PASS for both floor checks. The test launches two headless processes, checking that a falling cube rests at 0.5 m above the floor. It stops the server on exit. Set PORT to override 17432 or GODOT to point to another copy of the same engine.

## Network diagnostic

From the repository root, start the server in one terminal.

```sh
~/.local/bin/godot-4.5.1 --headless --path game -- --server --address=127.0.0.1 --port=7000
```

From the same directory in a second terminal, launch the graphical client.

```sh
~/.local/bin/godot-4.5.1 --path game -- --network --address=127.0.0.1 --port=7000
```

Look for CONNECTED above the grid. Close the window and press Ctrl+C in the server terminal to stop. Both roles default to 127.0.0.1 and UDP 7000. For a trusted LAN use the laptop interface IPv4 address on both sides. On a port conflict, choose another free port on both sides. After a disconnect restart the client.

## Files

- [Boot and connection](game/boot.gd) selects the role and validates settings.
- [Test arena](game/arena.gd) shares collision geometry between roles. Only the client draws it.
- [Technical architecture](docs/Architecture.md) · [PDF](docs/Architecture.pdf) · [Progress tracker](docs/Mini-Battle-Timeline.pdf)

## Android debug build

Use Godot 4.5.1 standard with the matching Android export templates. On this laptop, Temurin JDK 17 is in `~/.local/opt/mb-jdk17` and the Android SDK is in `~/Android/Sdk` (Build Tools 35.0.0 and Platform Tools 37.0.3). For another computer follow the [Godot Android setup guide](https://docs.godotengine.org/en/4.5/tutorials/export/exporting_for_android.html). Set both paths in Editor Settings → Export → Android. Set JAVA_HOME, ANDROID_HOME and GODOT for non-default paths. Keep debug signing keys local.

```sh
sh game/android-build.sh
~/Android/Sdk/platform-tools/adb devices -l
```

The build produces `game/builds/MiniBattle-debug.apk` and checks its signature, package, network permission and ABIs. The preset targets API 35 with minimum API 24. The generated APK and signing files stay outside Git history.

### Solo phone test

Connect the unlocked phone over USB and authorize debugging. Replace SERIAL with the device ID from ADB. The test updates the existing package, launches the game, presses Home and reopens it. Leave the phone untouched until the measurements finish.

```sh
python3 game/android-test.py SERIAL
```

Verify that the avatar and yard appear in landscape, then try the controls above. The test records two five-second frame samples and checks floor contact and process continuity. Record physical movement testing separately in the [tracker](docs/Mini-Battle-Timeline.pdf).

The solo schedule supersedes the original two-phone sequencing in the [architecture](docs/Architecture.md). Keep two-phone acceptance for multiplayer. See [solo test notes](docs/Week-04.md).
