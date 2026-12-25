Balatro Hand Advisor is an unofficial GPL-3.0 project.
The build incorporates Divvy C.'s Divvy Simulation (GPL-3.0),
https://github.com/DivvyCr/Balatro-Simulation at 271fa1bba35815fcd9b2cad4cb35976fe07376c6.
Original Lua sources and license are included with the archive. The generated
advisor.lua wraps them in a private scope, supplies isolated state and a
non-game random placeholder, and adds a search and display layer. Only
the min/max channels are used. No game code or Lovely binary is distributed.

The integration uses a private Joker lookup, bypasses duplicate state backups within isolated snapshots, and passes the hand classification table to the blind check.
