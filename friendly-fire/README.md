# Friendly Fire • Apple IIe

Two pilots. Four drones. Three shared shields. Cover the other pilot's side or steal the point before they do.

**[Boot disk](Friendly-Fire.dsk)** · [6502 source](fire.s) · [Original C64 game](https://github.com/k0adh/c64-lab/tree/main/games/friendly-fire)

## Play

Download the raw 140 KiB disk image. In an Apple II emulator select an Apple IIe with a 16-sector Disk II controller in slot 6, insert the disk in drive 1 and reboot at normal speed. This is a self-booting DOS-order disk with no filesystem. Use an NTSC IIe for the intended pace.

Press **Space** for a shared keyboard or **P** for two paddles.

| Pilot | Steer | Brake | Toggle automatic fire | Paddle mode |
| --- | --- | --- | --- | --- |
| P1 upper | A / D | S | W | Paddle 0, button 0 |
| P2 lower | J / L | K | I | Paddle 1, button 1 |

Tap W and I once each at the start to arm both ships. Each steering press lasts five simulation ticks, repeat to keep moving. The IIe keyboard latches one key at a time, so stagger presses. Paddles steer left below 80 and right at 176 or above, with a neutral zone between. Hold each button to shoot. R restarts in the current mode and Q goes back to the menu.

Ships cross freely and each gets one shot in flight. A drone kill scores one point. Simultaneous hits go to P2 on odd ticks and P1 on even ticks. Lose one shield per breach. The third ends the run. Speed increases through wave 17. Like the original PRG, wave 99 rolls to 01. Scores stop at 9999. This ports the local v0.1 rules, with no online leaderboard or network mode.

## Build and check

Run these commands in this folder with Python 3 and py65 installed.

```sh
python3 -m pip install py65
python3 build.py
python3 verify.py
# Optional byte-by-byte comparison with the C64 release
python3 verify.py ../c64-lab/games/friendly-fire/friendly-fire.prg
```

The small assembler in build.py accepts the dialect used in fire.s and expands a nine-line HGR drawing loop. The build emits Friendly-Fire.dsk, FIRE.bin (raw memory beginning at $0800, entry $0801) and monitor.txt. For direct loading, use a fresh IIe session, enter CALL -151 and paste monitor.txt into the monitor with line pacing. This overwrites the BASIC program area.

The simulation adapts the original 6502 code, replacing VIC-II, CIA and SID access with XOR-drawn high-resolution graphics, IIe keyboard and paddle inputs, and speaker clicks. Two display refreshes pace each step. Scores occupy the four mixed-mode text lines. PAL machines run slower. Input is adapted before the simulation, so the C64 replay comparison tests the game state independently from the new controls.

The optional test calls the original v0.1 PRG at its known init and tick addresses. Reference SHA-256 is 69a02218d8490b40387d2650271366c6ff009723d6c85cf38f31701f772b4246. With seed $B7, all 33 gameplay bytes must agree after every tick through wave 5 (288 ticks, 8 points each, 3 shields). The CPU harness stubs the ROM for menu and paddle tests. The disk check reconstructs the boot payload from sector order. Hardware timing and physical controls require separate playtesting.
