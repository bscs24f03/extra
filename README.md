# Mini Battle

**Week 2 · Godot foundation** — A 3D collision test scene and a dedicated ENet server. The orange cube falls onto a 16 × 12 metre floor. Each process simulates the test independently. The connection indicator verifies transport only. Player synchronization and Android builds come later.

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
