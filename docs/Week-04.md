# Depot solo practice · 0.4.0-dev

The solo build runs offline on one phone. Week 3 now uses the first physical phone baseline. The original [Week 3 report](Week-03.md) records the earlier two-phone plan. A second device is deferred until multiplayer testing.

## Verified

- The desktop headless and graphical runs passed all 14 movement checks. The tests simulate touch input and verify spawn, walking, both peeks, running, takeoff, landing beyond the rail, crouch, prone, stand, blocked standing, wall and camera clearance, look input and pause handling.
- The desktop client and headless server still pass the independent ENet loopback test.
- The signed Android APK passed package, ABI, INTERNET permission and debug signature checks. Its SHA-256 is `13cd9802993f94470655cf7481bcead98b19489848d9c9ae4a736488615a03af`.

## Week 5 · RMX3939 playtest passed on 26 December 2026

Installed the signed solo update on the Android 16 phone and matched its installed SHA-256 to the build above. Landscape resolution was 1600 × 720. The five-second samples measured 30.3 FPS at launch and 30.4 FPS after Home and resume, with floor contact in both samples. These are scene baselines, not sustained movement averages.

- Android touch events exercised walking, running, stopping, jump, crouch, prone, stand, both peeks and camera drag. The character stopped at the rail before jumping over it.
- Under the yellow beam, tapping Stand left the character prone. After crawling through, the same input restored standing.
- For combined inputs, the run used the touch joystick with a Space key event for the rail jump and held W with a camera swipe for moving turns. Walking continued after the swipe ended and stopped on key release.

Week 6 should check independent two-finger gestures and refine camera clearance. The camera came very close under the beam and the avatar was briefly obscured near the perimeter.
