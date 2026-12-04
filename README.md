# Silicon Photonic Optical Receiver: Ge PIN Photodiode + CMOS TIA (1.25 Gb/s, SKY130A)

End-to-end design and simulation of an integrated optical receiver front-end: from optical power at 1550 nm, through a germanium PIN photodiode and a transimpedance amplifier (TIA), to eye diagrams and bit-error-rate (BER) estimates. Built entirely with an open-source flow (**Xschem**, **ngspice**, **GDSFactory**, **KLayout**) plus **MATLAB** for system-level modelling.

> **Status:** simulation-only project. Nothing was fabricated or measured. Results come from behavioural and transistor-level models; the macro-model is validated against analytical theory, while the CMOS implementation is partially cross-checked against analytical small-signal and operating-point models (see [Validation](#5-validation)).

## TL;DR

- **Problem:** recover reliable bits from a very weak optical signal (tens of µW) at Gb/s rates. The photodiode capacitance forces a three-way trade-off between **bandwidth, noise and stability**.
- **Approach:** build a reference receiver with an ideal amplifier, validate it against theory, then replace the amplifier with a transistor-level CMOS TIA + Buffer and quantify what changes (bandwidth, noise, nonlinear large-signal swing, PVT sensitivity).
- **Result at 1.25 Gb/s (PRBS7, $P_{avg} = -14.96\text{ dBm}$):** CMOS TIA + Buffer (`10/10 + 12/4`) achieves **907.2 MHz** bandwidth, **201.1 mV** inner eye height (**224.85 mV pp** outer swing), and a sensitivity of **-24.14 dBm** at $\text{BER} = 10^{-12}$ (**+9.18 dB** net link margin).

---

## 1. Why this project

Fibre links and data centres carry information as light pulses. The receiver must turn a few tens of microwatts of optical power into a clean digital signal. Every dB of receiver sensitivity gained means less transmitter power, or a longer or cheaper link.

The TIA sits right after the photodiode, so its noise is added first and matters most. In silicon photonics the Ge detector and the electronics can share one chip, which is why this front-end is a relevant design problem. This repository does **not** claim a new result: it is a worked, validated design of a known circuit, documented with its trade-offs and limitations.

## 2. System overview

![System architecture](docs/architecture.png)

```
NRZ-OOK light (1550 nm)  ->  coupler + waveguide loss  ->  Ge PIN photodiode  ->      TIA      ->     Buffer    ->  eye diagram / BER
        MATLAB                        MATLAB                Xschem / ngspice     Xschem/ngspice   Xschem/ngspice          MATLAB
```

| Stage | Model, Justification & Assumptions | Tool |
| :--- | :--- | :--- |
| **Optical Source** | **1.25 Gb/s PRBS7, NRZ-OOK** ($T_b = 800\text{ ps}$, $T_s = 25\text{ ps}$, 32 samples/bit, 4 cycles = $406.4\text{ ns}$). PRBS7 (127 bits) exposes worst-case 7-bit run-length ISI patterns. Parameterized by $P_{avg}$ and finite Extinction Ratio ($ER$). | MATLAB |
| **Photonic Channel** | Passive attenuation in dB: fibre-to-chip coupling loss and silicon waveguide propagation loss *(literature assumptions, not EM-simulated)*. | MATLAB |
| **Photodiode & AC Coupling** | $I_{ph} = R \cdot P_{opt} + I_{dark}$, with **Responsivity $R = 0.8\text{ A/W}$** (justified by Ge-on-Si $\eta_q \approx 64\%$ at $\lambda = 1550\text{ nm}$, where ideal $R = 1.25\text{ A/W}$), **$C_j = 75\text{ fF}$**, **$R_s = 20\ \Omega$**, **$R_{sh} = 10\text{ M}\Omega$** *(typical small-area Ge PIN literature assumptions)*. Includes a **$C_{ac} = 1\text{ nF}$** series capacitor in the CMOS version to block DC photocurrent. | Xschem + ngspice |
| **Receiver Front-End** | **Level 1:** Behavioural differential amplifier (`tia_ideal`). **Level 2:** Full-CMOS self-biased inverter TIA (`tia_cmos`) + CMOS output buffer (`buffer_cmos`) in **SKY130A**. | Xschem + ngspice |
| **Signal Integrity** | Transient linearization (`25 ps` grid), bandwidth-matched Gaussian noise filtering (`butter`), eye height/width/jitter extraction, and $Q$-factor BER estimation ($Q = 7.0345$ at $\text{BER} = 10^{-12}$). | MATLAB |

**MATLAB-ngspice co-simulation:** MATLAB generates the photocurrent and writes it as a piecewise-linear source (`iph_pwl.inc`). ngspice simulates the circuit and exports the output voltage. MATLAB reads it back for eye and BER analysis. 

## 3. Design methodology: two abstraction levels

**Level 1: behavioural macro-model TIA (`tia_ideal`)**
A finite-gain BJT differential amplifier macro-model ($A_0 \approx 4.6$, DC-only `.model` parameters without internal junction capacitances) configured with shunt feedback ($R_f = 1\text{ k}\Omega \parallel C_f$) and equivalent photodiode parasitics ($C_j = 75\text{ fF}$ assumed, $R_s = 20\ \Omega$, $R_{sh} = 10\text{ M}\Omega$, $I_{dark} = 0$).
*Purpose:* isolate analytical feedback equations from MOSFET parasitics. Two compensation points were evaluated: $C_f = 31.75\text{ fF}$ (Butterworth criterion for $C_j = 75\text{ fF}$ alone) and $C_f = 88.96\text{ fF}$ (calibrated by adding explicit lumped capacitors $C_{in,ext} = 35\text{ fF}$ for a total $C_{in} = 110\text{ fF}$ and load $C_L = 700\text{ fF}$ to establish a ~1.2 GHz baseline).

**Level 2: transistor-level CMOS TIA + Buffer (`tia_cmos` + `buffer_cmos`)**
Implemented in **SkyWater SKY130A** (130 nm CMOS, $V_{DD} = 1.8\text{ V}$): a self-biased CMOS inverter (`nfet_01v8` / `pfet_01v8`) with shunt feedback ($R_f = 1\text{ k}\Omega \parallel C_f$), AC-coupled at the input ($C_{ac} = 1\text{ nF}$), and followed by a CMOS inverter output buffer (`buffer_cmos`, sized with `W_p = 3·W_n`) driving $C_L = 25\text{ fF}$.

## 4. Key results

> Two CMOS sizing points are reported using **$R_f = 1\text{ k}\Omega \parallel C_f = 125\text{ fF}$**: the **initial nominal sizing** (`nom`, used for PVT corners and Monte Carlo) and the **selected sizing** (`10/10 + 12/4`: TIA `W_p = W_n = 10 µm`, Buffer `W_p = 12 µm`, `W_n = 4 µm`, used for final eye and low-power BER extraction). An auxiliary symmetric `4/4` buffer (`W_p = W_n = 4 µm`) was also evaluated to verify DC threshold alignment.

| Parameter | Macro-Model TIA (`tia_ideal`) | CMOS TIA + Buffer (`tia_cmos`, SKY130A) | Justification & Notes |
| :--- | :---: | :---: | :--- |
| **Technology & Sizing** | BJT macro-model ($A_0 \approx 4.6$) | SKY130A (`L=0.15µm`; `10/10 + 12/4`) | $V_{DD} = 1.8\text{ V}$; `1:1` TIA self-biases at $0.798\text{ V}$; `10 µm` sits at the upper boundary of the exploratory `W = 4–10 µm` sweep (wider sizes untested) |
| **Feedback Network ($R_f \parallel C_f$)** | $1\text{ k}\Omega \parallel 88.96\text{ fF}$ *(31.75 fF uncalibrated)* | **$R_f = 1\text{ k}\Omega \parallel C_f = 125\text{ fF}$** | Total $Z_T$ includes voltage gain of `buffer_cmos` ($\approx 10\times$ nom, $\approx 3.3\times$ in `10/10 + 12/4` at idle `.op`) |
| **Output Swing / Eye Height** | **31.46 mV<sub>pp</sub>** | **201.1 mV** inner eye *(207.7 mV mean; 224.85 mV<sub>pp</sub> outer)* | At $P_{avg} = -14.96\text{ dBm}$, eye spans `1.404–1.628 V` (`1.529 V` avg): the `12/4` (`3:1`) buffer has a higher switching threshold (`~0.89 V`) than the `1:1` TIA output (`0.798 V`), biasing idle output near `1.628 V` (`3.28 kΩ` small-signal) while large-signal rectification shifts the mean output down by -100 mV (1.529 V avg). At low power (`-24 dBm`), swing scales linearly (`16.07 mV` inner eye) with `3.28 kΩ`. Using a symmetric `4/4` buffer centers DC at `0.939 V` (`329.3 mV pp`) but drops BW to `441.2 MHz` |
| **Mid-Band Transimpedance ($Z_T$)** | **823 Ω (`58.31 dBΩ`)** | **3.28 kΩ (`70.32 dBΩ`)** (`10/10 + 12/4`) · **9.81 kΩ (`79.84 dBΩ`)** (nom) | Calculated from `.ac` small-signal gain ($10^{\text{dB}\Omega/20}$) at idle DC bias point |
| **-3 dB Bandwidth** | **1.197 GHz** *(4.34 GHz @ C<sub>f</sub> = 31.75 fF)* | **907.2 MHz** (`10/10 + 12/4`) · **881.6 MHz** (nom) | Exceeds target ≥ 0.7 × 1.25 Gb/s = 875 MHz |
| **Input-Referred Noise** | **230.5 nA<sub>rms</sub>** (5.72 pA/√Hz floor) | **308.3 nA<sub>rms</sub>** (`10/10 + 12/4`) · **287.3 nA<sub>rms</sub>** (nom) | Integrated over `1 kHz–1.33 GHz` (Ideal) vs `10–900 MHz` (CMOS, AC-coupled); *note: wider ideal integration band makes the 1.29 dB noise difference a lower bound* |
| **Sensitivity @ BER 10⁻¹²** | **-25.57 dBm** | **-24.14 dBm** *(interpolated from low-power runs)* | Obtained via linear dBm interpolation/extrapolation ($Q = 7.0345$) between direct SPICE runs at `-24.0 dBm` ($Q = 7.48$, `16.07 mV` inner eye) and `-22.0 dBm` ($Q = 13.64$, `26.75 mV` inner eye): **1.43 dB total penalty** vs `-25.57 dBm` ideal ($\ge 1.29\text{ dB}$ from higher CMOS noise, operating near the noise-limited floor `-24.28 dBm` with near-zero low-level ISI) |
| **DC Power Consumption** | n/a | **0.541 mW** (`10/10 + 12/4`) · **0.335 mW** (nom) | Exact `10/10 + 12/4` split: TIA $360.3\ \mu\text{W}$ + Buffer $180.3\ \mu\text{W}$ |
| **PVT Worst-Case Corners** *(on `nom`)* | n/a | **Slow (`ss`, 125°C): 293.3 MHz** | **Not PVT-robust:** `ss` fails 1.25 Gb/s BW; `ff` (-40°C) shows $+19.8\text{ dB}$ peaking |
| **Monte Carlo ($N = 100$)** *(on `nom`)* | n/a | **889.6 ± 75.1 MHz** | Gain: $79.74 \pm 0.84\text{ dB}\Omega$ ($\pm 3\sigma$ BW: $664 - 1115\text{ MHz}$) |

### Photonic link budget

The detector power is the chosen operating point (-14.96 dBm); the transmitter power is derived from it by adding the channel losses.

| Link Item | Value | Type / Justification |
| :--- | :---: | :--- |
| **Average Power at Detector ($P_{avg}$)** | **31.93 µW (-14.96 dBm)** | **Simulated / Derived:** $P_{avg} = I_{avg} / R$, with $I_{avg} = 25.54\ \mu\text{A}$ and $R = 0.8\text{ A/W}$ |
| **Fibre-to-Chip Coupling Loss** | **2.00 dB** | **Assumption:** Mid-range value for a silicon grating coupler (typical: $1 - 3\text{ dB}$) |
| **Waveguide Propagation Loss** | **1.00 dB** | **Assumption:** $2.0\text{ dB/cm}$ (typical: $1 - 3\text{ dB/cm}$) over an assumed $0.5\text{ cm}$ routing length |
| **System Link Margin** | **3.00 dB** | **Assumption:** Standard engineering allowance for process, temperature, and ageing |
| **Required Transmitter Power ($P_{TX}$)** | **127.1 µW (-8.96 dBm)** | **Calculated:** $P_{avg}\text{ [dBm]} + 6.0\text{ dB}$ total channel loss |
| **CMOS Sensitivity @ BER 10⁻¹²** | **-24.14 dBm** | **Simulated + Interpolated:** Linear dBm interpolation ($Q = 7.0345$) from direct `-24 dBm` / `-22 dBm` SPICE runs |
| **Net Power Margin over Sensitivity** | **+9.18 dB** *(+10.61 dB ideal)* | **Calculated:** $P_{avg}$ (`-14.96 dBm`) minus CMOS sensitivity (`-24.14 dBm`) — **link closes with margin** |

Coupler, waveguide, and margin values are typical literature figures used as assumptions, not extracted or measured. The last two rows confirm that the link closes with **+9.18 dB** of net power margin.

## 5. Validation

| Verification Check | Expected (Theory) | Obtained (Simulation) | Notes & Physical Explanation |
| :--- | :---: | :---: | :--- |
| **PRBS7 Bit Balance** | $I_{avg} = R \cdot P_{avg} = 25.54\ \mu\text{A}$ | **25.54 µA** | Verifies PRBS7 sequence balance (64 ones / 63 zeros, <0.8% offset) |
| **Mid-Band Transimpedance (Macro-Model)** | $R_f = 1000\ \Omega$ (`60.0 dBΩ`) | **823 Ω (`58.31 dBΩ`)** | $1.67\text{ dB}$ drop matches $Z_T = R_f / (1 + 1/A_0)$ for $A_0 \approx 4.6$ |
| **-3 dB Bandwidth (Macro-Model)** | **5.01 GHz** (@ *C*<sub>f</sub> = 31.75 fF) | **4.34 GHz** *(1.197 GHz @ C<sub>f</sub> = 88.96 fF)* | 13% deviation due to photodiode *R*<sub>s</sub> = 20 Ω & finite amplifier output resistance |
| **CMOS Inverter Thresholds & Unit Gain** | $V_{DD}/2 \approx 0.90\text{ V}$ (`1:3` ratio) | **$V_{bias} = 0.891\text{ V}$, $A_0 \approx 11.05$** | Unit `1:3` inverter (`W_n=1µm, W_p=3µm`: $g_m = 504.5\ \mu\text{S}$, $C_{in} = 7.56\text{ fF}$); `1:1` TIA (`10/10`) self-biases at `0.798 V` |
| **CMOS Bandwidth Target ($\ge 0.7 \cdot R_b$)** | $\ge 875\text{ MHz}$ | **907.2 MHz** (`10/10 + 12/4`) | Meets 1.25 Gb/s target; compared against the $1.197\text{ GHz}$ macro-model reference baseline |
| **Input-Referred Noise (Macro-Model)** | $194.8\text{ nA}_{\text{rms}}$ | **230.5 nA<sub>rms</sub>** | BJT base/collector shot noise exceeds simplified $e_n = 2\text{ nV}/\sqrt{\text{Hz}}$ model |
| **BER Sensitivity & Noise-Limit Consistency** | `-26.30 dBm` (ideal) / `-24.28 dBm` (CMOS noise limit) | **`-25.57 dBm` (ideal) / `-24.14 dBm` (CMOS)** | <0.75 dB ideal error; CMOS `-24.14 dBm` is consistent with the `-24.28 dBm` noise-limited floor and ~`0.14 dB` vertical eye closure |

## 6. Visual highlights

### Eye diagram and BER: ideal vs CMOS TIA

![Eye diagram](results/eye_diagram.png)

### Illustrative photonic link layout (GDSFactory + KLayout)
Grating coupler, silicon waveguide (drawn at 200 µm for visual clarity; 0.5 cm assumed in the link budget) and Ge-on-Si photodetector. This layout is an **illustration** of the link, not a verified photonic design: no electromagnetic simulation was done.

![KLayout layout](results/klayout_layout.png)

## 7. Key design decisions

- **Topology:** inverter-based shunt-feedback TIA. It self-biases, needs few devices and has a well-known behaviour to compare against.
- **Sizing (`10/10 + 12/4`):** chosen from parametric width sweeps (`W = 4–10 µm`); `W_tia = 10 µm` sits at the upper boundary of the exploratory sweep (wider devices untested) as a practical trade-off between bandwidth (`907.2 MHz`), noise (`308.3 nA_rms`), and power (`0.541 mW`).
- **$R_f$ and $C_f$:** $R_f$ trades noise against bandwidth; $C_f$ is set for a well-damped response and checked with phase margin.
- **Output buffer (`buffer_cmos`, `12/4`):** isolates the TIA feedback node from $C_L = 25\text{ fF}$ and provides $\approx 3.3\times$ small-signal voltage gain. The asymmetric `12/4` ratio was retained despite its `93 mV` DC threshold mismatch because widening the PMOS (`12 µm`) lowers output resistance to keep overall bandwidth above `900 MHz` (`907.2 MHz`), whereas a symmetric `4/4` buffer centers DC at `0.939 V` but drops bandwidth to `441.2 MHz`.
- **AC coupling (`1 nF`):** blocks the DC average photocurrent ($25.54\ \mu\text{A}$) at the TIA input so the self-biased TIA inverter stays centered near $0.8\text{ V}$ regardless of optical input power (note: `buffer_cmos` is DC-coupled to the TIA output).
- **SKY130A instead of a SiGe process:** SKY130A is open, well documented and runs in ngspice. It has no photonic devices and no HBTs, so its speed limits this design.

## 8. Repository structure

```text
silicon-photonic-receiver/
├── README.md
├── LICENSE
├── .gitignore
├── matlab/
│   ├── data.m                      # PRBS7 NRZ-OOK generator & PWL export
│   ├── iph_pwl.inc                 # Exported 1.25 Gb/s PWL stimulus (406.4 ns)
│   ├── eye_diagram.m               # Eye diagram & BER curve plotting
│   └── ber_analysis.m              # Low-power Q-factor sensitivity interpolation
├── xschem/
│   ├── Photodiode.sch              # Top-level receiver schematic
│   ├── CMOS.sch                    # Self-biased CMOS TIA core (10/10)
│   ├── Buffer.sch                  # Inverter output buffer (12/4)
│   └── OP_AMP.sch                  # Behavioural BJT macro-model
├── ngspice/
│   ├── ideal/
│   │   ├── tia_ideal_ac_noise.spice
│   │   └── tia_ideal_tran.spice
│   └── cmos/
│       ├── tia_cmos_ac_noise_power.spice
│       ├── tia_cmos_montecarlo.spice
│       ├── tia_cmos_rf_sweep.spice
│       ├── tia_cmos_stability.spice
│       └── tia_cmos_tran.spice
├── photonics/
│   ├── link.py                     # GDSFactory script (40 µm WG + Ge PD)
│   └── link.gds                    # Layout viewed in KLayout
├── results/
│   ├── eye_diagram.png
│   ├── ber_curve.png
│   └── klayout_layout.png
└── docs/
    ├── architecture.png
    ├── validation.md
    └── logbook.md
```

## 9. Quick start

| Tool | Version tested |
| :--- | :--- |
| **MATLAB** | `R2026b Update 2` (`26.2.0.3468271`) |
| **ngspice** | `ngspice-47` |
| **Xschem** | `XSCHEM V3.4.8RC` |
| **SKY130A PDK** | `sky130A` (`open_pdks 1.0.608`, commit `1689ac3f2d`) |
| **GDSFactory / KLayout** | `gdsfactory 9.51.0` / `KLayout 0.30.12` |
| **OS / Container** | Ubuntu 24.04.5 LTS (`IIC-OSIC-TOOLS 2026.10`) |

1. **Generate the PRBS7 optical stimulus (MATLAB):**
   Run `matlab/data.m` to generate `matlab/iph_pwl.inc` (1.25 Gb/s NRZ-OOK, 4 cycles of PRBS7 = 406.4 ns, 32 samples/bit).

2. **Run SPICE simulations (`ngspice` inside `IIC-OSIC-TOOLS`):**
   - **Macro-model baseline:**
     ```bash
     cd ngspice/ideal
     ngspice tia_ideal_ac_noise.spice
     ngspice tia_ideal_tran.spice
     ```
   - **CMOS receiver (`10/10` + `12/4`):**
     ```bash
     cd ngspice/cmos
     ngspice tia_cmos_ac_noise_power.spice
     ngspice tia_cmos_tran.spice
     ngspice tia_cmos_rf_sweep.spice
     ngspice tia_cmos_stability.spice
     ngspice tia_cmos_montecarlo.spice
     ```

3. **Post-process eye diagram & BER sensitivity (MATLAB):**
   Save the linearised transient output (`vout_10_4.txt`) into `matlab/`, then run `matlab/eye_diagram.m` (plots the noisy eye diagram and BER curves) and `matlab/ber_analysis.m` (interpolates `-24.14 dBm` sensitivity at `BER = 1e-12`).

4. **Generate and inspect the photonic link layout (GDSFactory + KLayout):**
   ```bash
   cd photonics
   PDK="" python3 link.py && PDK="" klayout -l link.lyp link.gds
   ```


## 10. Limitations

- **Simulation & Pre-Layout Only:** No silicon fabrication, lab measurements, post-layout parasitic extraction (R/C), or bond-wire/pad models are included.
- **PVT Fragility:** PVT corners and Monte Carlo ($N = 100$) were evaluated on the initial nominal (`nom`) sizing rather than `10/10 + 12/4`; on `nom`, bandwidth drops to `293.3 MHz` in `ss` (125 °C) and `ff` (-40 °C) exhibits `+19.8 dB` peaking, showing that the uncompensated inverter topology is not PVT-robust.
- **TIA-to-Buffer DC Offset (`~93 mV`) & Post-Transient Noise:** The `1:1` TIA (`0.798 V`) and `1:3` buffer (`~0.891 V` threshold) have a `93 mV` DC mismatch that shifts idle output to `1.628 V` and introduces large-signal nonlinearity at `-14.96 dBm` (`224.85 mV` swing vs `3.28 kΩ` small-signal gain). Additionally, Gaussian noise is injected post-transient in MATLAB rather than propagated through the nonlinear devices (valid near sensitivity where the `16.07 mV` swing is small-signal).
- **Noise & Photodiode Assumptions:** Shot/thermal noise are modelled (laser RIN and $1/f$ noise excluded), noise integration bands differ between ideal (`1 kHz–1.33 GHz`) and CMOS (`10–900 MHz`) models, and photodiode parameters ($C_j = 75\text{ fF}$, $I_{dark} = 0$) plus passive optical losses (`2 dB` coupler, `2 dB/cm` waveguide) are literature assumptions rather than EM-simulated.
- **Process & Sweep Boundaries:** Verified at **1.25 Gb/s**; higher rates (e.g., 2.5 Gb/s) are limited by the input pole ($C_j = 75\text{ fF}$ + SKY130A gate capacitances) and exploratory width sweep boundary (`W_tia <= 10 µm`).

## 11. Future work

- Evaluate wider symmetric `1:1` buffers (e.g., `8/8` or `10/10`) or AC-coupled self-biasing between TIA and buffer to align DC thresholds at `0.80 V`, improve large-signal linearity, and determine whether `>900 MHz` bandwidth can be preserved (since `4/4` dropped to `441.2 MHz`).
- Re-run PVT corners and Monte Carlo ($N = 100$) on the final buffer-aligned sizing, followed by post-layout parasitic extraction in Magic/KLayout.
- Port the TIA core to a SiGe BiCMOS process (e.g., the open **IHP SG13G2** PDK) to target 5–10 Gb/s operation, and integrate a Verilog Clock-and-Data Recovery (CDR) back-end.

## 12. References

1. E. Säckinger, *Analysis and Design of Transimpedance Amplifiers for Optical Receivers*, Wiley (bandwidth and noise equations).
2. B. Razavi, *Design of Integrated Circuits for Optical Communications*, Wiley (CMOS TIA benchmark and eye/BER methodology).
3. S. M. Sze & K. K. Ng, *Physics of Semiconductor Devices*, Wiley (Ge-on-Si PIN photodetector responsivity and junction capacitance).
4. SkyWater Open-Source PDK (`sky130A`) Documentation & BSIM4 Device Models.

## License

MIT. See [`LICENSE`](LICENSE).

## Author

Ferran Freixas Carbó · ferranfreixas7@gmail.com
