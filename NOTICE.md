# NOTICE

## Attribution

This repository is a **research fork** of the Hermes off-chip load prediction
framework developed by the SAFARI Research Group (ETH Zurich / CMU).

- **Upstream project:** Hermes — https://github.com/CMU-SAFARI/Hermes
- **Upstream license:** MIT License, Copyright (c) 2022 SAFARI Research Group
  at ETH Zurich University (see [`LICENSE`](LICENSE)).
- **Bundled simulator:** ChampSim, Copyright (c) 2017 Jinchun Kim, licensed
  under the GNU General Public License v2 (see [`LICENSE.ChampSim`](LICENSE.ChampSim)).

All original copyright and license notices have been preserved. Modifications
in this fork are distributed under terms compatible with the above licenses.

## Research-Use Disclaimer

This fork extends the Hermes framework to study **microarchitectural covert
channels** for academic and educational purposes.

- All attack and analysis code in this repository is designed to run **inside
  the ChampSim software simulator**. It models processor behavior numerically
  and does **not** target, probe, or exfiltrate data from any real system.
- This work is intended **solely for security research and education** —
  understanding, measuring, and ultimately defending against
  microarchitectural information leakage.
- Nothing here is to be deployed against hardware or systems the user does not
  own or does not have explicit written authorization to test.

The authors provide this software "as is", without warranty of any kind, and
accept no liability for misuse.
