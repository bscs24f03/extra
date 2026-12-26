# Mini Battle

**Week 3 · Android debug build** — A 3D collision test scene and a dedicated ENet server. The orange cube falls onto a 16 × 12 metre floor. Each process simulates the test independently. The connection indicator verifies transport only. Player synchronization comes later.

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

## Manual launch

From the repository root, start the server in one terminal.

```sh
~/.local/bin/godot-4.5.1 --headless --path game -- --server --address=127.0.0.1 --port=7000
```

From the same directory in a second terminal, launch the graphical client.

```sh
~/.local/bin/godot-4.5.1 --path game -- --address=127.0.0.1 --port=7000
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

### Two-phone acceptance test

Connect both unlocked phones over USB, authorize debugging and replace SERIAL_A and SERIAL_B with their ADB identifiers. Each must appear as `device`. The test installs or updates the debug package, restarts Mini Battle, presses Home and reopens the same app on each phone in turn. Leave the screens unlocked.

```sh
python3 game/android-test.py SERIAL_A SERIAL_B
```

Confirm the orange cube and grid are visible before and after returning. Record the model, OS, physical resolution, landscape viewport and frame rate in the test notes. Each sample counts frames for five seconds after two seconds of warmup. This measures the test scene, not gameplay. The local connection label can show OFFLINE during Week 3.

For a running Android emulator use `python3 game/android-test.py --emulator emulator-5562`, substituting its ADB ID. Emulator results are separate from two-phone acceptance.
