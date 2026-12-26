# Depot solo practice · 0.4.0-dev

The solo build runs offline on one phone. Week 3 now uses the first physical phone baseline. The original [Week 3 report](Week-03.md) records the earlier two-phone plan. A second device is deferred until multiplayer testing.

## Verified

- The desktop headless and graphical runs passed all 14 movement checks. The tests simulate touch input and verify spawn, walking, both peeks, running, takeoff, landing beyond the rail, crouch, prone, stand, blocked standing, wall and camera clearance, look input and pause handling.
- The desktop client and headless server still pass the independent ENet loopback test.
- The signed Android APK passed package, ABI, INTERNET permission and debug signature checks. Its SHA-256 is `13cd9802993f94470655cf7481bcead98b19489848d9c9ae4a736488615a03af`.

## Pending on RMX3939

The phone was unavailable during this build. The earlier 57 FPS measurement covers the old cube scene only. Run the [phone test](../README.md#solo-phone-test), check the rail and crawl passage, move and look together, then record the new launch and resume results. Confirm that releasing one finger leaves the other action active.
