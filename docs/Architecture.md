# Mini Battle | Technical architecture

Week 1 / Review draft 1.0

Two Android phones join by code and fight a third-person pistol duel in one small arena. The Linux Mint laptop runs the game rules. A player wins by reducing the opponent from 100 HP to zero.

## What runs where

- Phone A and phone B each draw the arena, read touch input and display the latest confirmed match state. They connect independently to the laptop.
- The Lenovo X395 runs one Godot 4 process without a window. Its lobby module handles codes and seats. Its match module simulates both players and decides hits, health and results.
- Use GDScript throughout. Keep rooms in memory. A restart clears them. A separate web backend, database and paid hosting would add setup without helping this two-phone test.

## Decisions for review

1. The laptop always runs the simulation. The owner of the entered code becomes lobby host and alone can press Start. Either player can join the other.
2. Both phones first select the same server address. The eight digits identify a room on that server. They cannot locate the laptop by themselves.
3. Start with one active duel per server. Use instant pistol hit tests against the current world, with no bullet travel time or historical rewind.
4. Pause on a lost connection for up to 15 seconds. Cancel without a winner if recovery fails. A deliberate exit also cancels an unfinished duel.
5. Require both players to choose Play Again. Return to Lobby takes priority. Keep the same pair and swap spawn sides for the next round.

## Approval boundary

Review these choices before implementation. The proposed timings and weapon values are starting points for testing. Success means a repeatable duel on two real phones. Public matchmaking, accounts, bots, other weapons, extra maps, inventory and progression are outside this release.

# Repository and dependencies

One Godot project keeps the client and server on the same collision geometry, movement rules and network message definitions. Only the documentation and an empty game directory are needed for review.

## Planned repository tree

    README.md
    docs/
      Architecture.md                 editable design
      Architecture.pdf                review copy
      Mini-Battle-Timeline.pdf        progress and test records
    game/
      project.godot                   inputs, layers and startup
      export_presets.cfg              sanitized export settings
      boot/                           role selection and configuration
      client/
        screens/                      connect, lobby, loading, results
        controls/                     touch and desktop input
        view/                         camera, HUD, audio and effects
        prediction/                   input history and interpolation
      shared/
        network/                      peer setup, messages and versions
        rules/                        movement, stance and pistol settings
        world/                        arena, collision and spawn markers
      server/
        sessions/                     peer identity, codes and seats
        match/                        loading, clock, score and replay
        simulation/                   physics, shots and health
      assets/                         models, animation, audio, licenses
      tests/                          rules, network and match scenarios
    builds/                           local APK and Linux output, ignored

## Boundaries

- Boot selects a phone client or dedicated server. Both mount the same network endpoint at the same scene path. Only the client loads controls and presentation. The server loads the collision world without a camera or audio.
- Shared rules take inputs and state. They never read touch events or modify the lobby. Only server modules commit outcomes. Keep generated imports, local addresses, signing keys, credentials and builds out of Git.
- Pin matching Godot versions and export templates. Commit the tested versions and run instructions to README during setup. Keep assets inside the Godot project and record their licenses.

# Connection and room lifecycle

An eight-digit code is a temporary invitation. It is separate from the network connection, the two-player room and each individual match.

## From launch to lobby

1. The phone loads the last server address or asks for the laptop IP and port. Connect, exchange protocol and build versions, then receive a temporary session ID, recovery token and a waiting room. Show the code and connection state.
2. The server randomly selects eight decimal digits, including leading zeros. Reserve an unused string in a lookup table before sending it. Retry collisions. After ten failed attempts report busy and retry later.
3. If A enters B's code, check that A is waiting alone and B has a free seat. Reserve B's second seat, remove A's invitation and attach A to B in one server operation. If any check fails, preserve A's original room.
4. Both screens show the same room revision, two player labels, host badge and connection status. Only B can start. If both join simultaneously, process the first valid request and send current state for the stale request.

## Code and seat rules

- Create is automatic. Create New replaces a solo invitation. Expire unused codes after five minutes and refresh connected solo players. Keep expired entries for five more minutes to distinguish expired from unknown codes.
- Mark the paired code occupied until the room closes. Reject malformed, self, unknown, expired and full requests with distinct feedback. A third connection can request entry but never occupies a third seat.
- Identify callers by their connection. Limit joins to five attempts per ten seconds per session. Deduplicate request IDs and reject stale room revisions. Codes are invitations on a trusted LAN, not proof of identity.
- Leave dissolves the pair and creates fresh solo invitations for connected players returning to the join screen. A solo disconnect retires its code. A paired disconnect follows the recovery rules on page 6.

## Example to verify

With A holding 01234567 and B holding 73519284, A enters 73519284. B becomes host. A's old invitation expires. A third phone entering B's code sees Room full. Repeat with roles reversed.

# Network contract

Use Godot multiplayer over ENet with a configurable UDP port, initially 7000. The server owns the clock. Both phones send requests and receive confirmed state. No phone sends a result to the other.

## Message groups

- Reliable control, ordered on channel 1. Phone sends Hello, Join, Leave, Start, Loaded, Resume and ReplayVote with a request ID and relevant room revision. Server replies with Welcome, RoomState, Load, Begin, Pause, Result or Error.
- Movement, unreliable ordered on channel 2. Send 30 input samples per second with match ID, sequence, movement axes, look angles, aim, stance and peek. Repeat recent jump edges with their IDs until acknowledged. Drop duplicates.
- Reliable actions on channel 3. Fire and Reload carry a unique action ID, match ID and input sequence. Include aim with Fire so a missing movement packet cannot stall a shot. Server confirms or rejects once and reports ammo, health and hit feedback.
- Snapshots, unreliable ordered on channel 4. Send 20 per second with server tick, match ID, last processed input and both players' position, velocity, orientation, stance, animation flags, HP and ammo. Each update stands alone.

## Timing and correction

Run server physics at 60 ticks per second initially. Apply the latest valid movement within speed and acceleration limits. Stop movement after 150 ms without fresh input. Never allow extra packets to advance simulation time.

The local phone moves immediately and keeps recent inputs. On a snapshot it restores confirmed movement and replays inputs newer than the acknowledged sequence. Smooth small differences and snap large errors or respawns. Draw the opponent about 100 ms behind the server using two snapshots to smooth motion.

## Ordering and diagnostics

Channels can arrive in different orders. Ignore old match IDs and older ticks. Use a monotonic state revision for durable events. A final result overrides late snapshots. On reconnect replace local history with a full state before resuming.

Record round-trip delay, dropped sequences, correction distances, server tick time and bytes per second. Tune the proposed rates after measurements. Keep codes and recovery tokens out of logs.

# Movement and combat

The player aims through a third-person camera. A shot must also have a clear path from the pistol, so moving the camera past a wall cannot make a bullet pass through cover.

## Controls and physical model

- Use a left movement joystick with an outer run zone. Reserve the right drag area for camera rotation. Track fingers separately for aim, fire, jump, reload, stance, stand and left or right peek. Clear held actions on focus loss.
- Use a grounded character controller. Walking, running, crouching and prone change speed and collision shape. Check overhead clearance before standing. Clamp lean against nearby walls and derive the hit shape and muzzle from the accepted pose.
- Place the camera on a collision-aware arm behind the shoulder. Shorten it near walls. Aim narrows the view without a scope. Limit sideways camera offset with the same cover checks used for peeking.

## One trigger press

1. The phone shows a local muzzle flash, sound and recoil. It sends a Fire request. Hit markers and damage wait for the server.
2. The server checks sender, active round, action ID, living state, ammo, reload and fire interval. Reject impossible angles or invalid values. Derive the origin from the server pose. Never accept a client target or damage value.
3. Trace the validated aim line to an intended point. Trace again from the muzzle to that point. The first solid surface stops the shot. Exclude the shooter. A valid miss still consumes ammunition.
4. Apply damage once, clamp health at zero and broadcast the confirmed state. Process same-tick shots in server receipt order. Once lethal damage commits, reject subsequent shots and issue one result.

## Initial tuning proposal

Use a semi-automatic pistol with 12 rounds per magazine, 36 reserve rounds, 25 damage per hit, a 250 ms shot interval and a 1.5 second reload. Four unobstructed hits eliminate a full-health opponent. Transfer only available rounds when reload completes. Test empty magazines, blocked shots, repeated requests and interrupted reloads.

# Match and recovery

The laptop owns each transition. A room lasts across rematches. Every loading attempt gets a fresh match ID so packets from a previous duel cannot affect the next one.

## Normal path

1. Waiting to lobby. Two connected seats enable Start for the host. Refuse duplicate starts, non-host starts and requests while another duel is active.
2. Lobby to loading. Send the map version, match ID and assigned spawn to both players. Show a loading screen. Wait up to 30 seconds for both Loaded replies. On mismatch or timeout, explain the failure and return to lobby.
3. Loading to live. Reset HP, ammunition, stance, velocity and action history. Broadcast a common start tick after a three-second countdown. Ignore gameplay before that tick.
4. Live to results. Freeze the simulation on elimination. Send winner, defeated player and final HP. Keep results available until both replay or either returns to lobby. Clear previous votes on every transition.

## Disconnect walkthrough

- If A drops during combat, freeze simulation timers and input for both players. Show B a 15-second countdown. Preserve the two seats. Start the grace period when the server detects the disconnect.
- A reconnects to the same address with the server-issued random session token held in memory. Verify the seat and deadline, replace the old peer binding, rotate the token and send a full state. Resume after both acknowledge readiness.
- If the deadline passes, cancel the unfinished match, release the seats and issue a fresh invitation to the remaining player. If both leave, discard the room. A server restart requires new connections and new codes.
- During loading, cancel the load and recover into the lobby. In the lobby or results, hold the seat for the same grace period. Preserve a completed result. A deliberate Leave skips the grace period.

## Arena acceptance

Use one low-poly arena with two separated spawns, blocked opening sightlines, comparable routes to cover and at least two ways around central cover. Test both sides for trapped spawns, wall clipping and unfair peek angles. Share collision geometry between the phone and laptop.

# Build and local testing

The first release is a debug build for two Android phones on the laptop hotspot. Internet hosting is unnecessary for the play test.

## Setup checklist

- Linux Mint on the X395 needs Git, the standard Godot 4 editor, matching export templates and a terminal. Use the Android SDK, platform tools including adb, build tools and the JDK supported by the selected Godot release. Record exact versions before installation.
- Configure the SDK and Java paths, a landscape Android preset, network permission (INTERNET), a debug signing identity and compatible device architectures. Start with the Compatibility renderer and simple materials. Check both phone models before locking the preset.
- Export the same debug APK to both devices. Prepare a Linux dedicated server export using the shared project and server boot role. Keep collision shapes when stripping visual resources. Document the exact launch command after setup testing.

## Two-phone test procedure

1. Start a password-protected Wi-Fi hotspot on Linux Mint. Use ip -4 addr to read the hotspot interface address. Connect both phones to this network and disable mobile data for the test.
2. Start the headless server bound to that interface. Confirm the configured UDP port with ss -lun. If needed, allow inbound traffic only from the hotspot subnet on that port. Leave the rest of the firewall in place.
3. Install the APK on both phones. Enter the laptop address and port on each. Confirm two different session labels and invitations. If connection fails, check the subnet, hotspot isolation, server binding and matching build versions.
4. Join in both directions in separate runs. Start as host, check both spawns, move behind cover, reload and land four hits using the proposed settings. Compare both result screens.
5. Replay, return to lobby and test a brief Wi-Fi drop followed by a longer drop. Record the build ID, phone models, server log times, observed result and any steps needed to reproduce a failure.

## Later hosting

Keep the endpoint configurable. Before any public test, separately review transport protection, authentication, abuse controls, latency and server capacity. The trusted hotspot design is limited to local testing.

# Verification and milestones

Record evidence in the timeline after each weekly test. Keep the commit ID and date with the result. If a check fails, describe the blocker and repeat the check before building dependent features.

## Delivery sequence

- Weeks 1-4 / Foundation. Approve this design, initialize Godot, export to both phones and prove that two separate connections reach the laptop. Repeat setup from the README.
- Weeks 5-8 / Local play. Check movement, camera, stance changes, touch combinations and pistol rules against static targets before testing network behavior.
- Weeks 9-12 / Multiplayer. Compare both views, verify server decisions and exercise both joining directions. Use a desktop test client to try a third seat.
- Weeks 13-16 / Release. Complete the arena, match flow and recovery. Profile both phones, fix blocking defects and package a tested build with launch instructions.

## Failure tests and responses

- Room race. Submit two joins for the same seat, duplicate Start and a delayed Loaded from an old round. Expect one accepted seat, one start and no stale transition.
- Diverging state. Drop movement updates and delay action messages. Check that movement stops, the next snapshot corrects both views and repeated actions never spend ammo twice.
- Cover and latency. Compare the camera view with the server hit line at corners. Log disputed hits and round-trip time. Fix pose or collision mismatches before considering historical hit tests.
- Device limits. Measure frame time, server tick duration, network usage and heat for 20 minutes. Target at least 30 FPS on both phones. Reduce shadows, effects and geometry first if performance drops.

## Prototype acceptance

Complete ten consecutive duels across both host roles using the same two phones. Require no crashes, matching winners, clean resets and no damage through solid cover. Verify short reconnects and timeout cancellation separately. Save the tested commit, APK, server package, setup notes and unresolved limitations.

Week 1 ends with review of the five proposed decisions on page 1. No game code or device test results are included in this draft.
