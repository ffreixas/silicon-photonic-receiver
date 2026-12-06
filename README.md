# Silicon Photonic Optical Receiver: Ge PIN Photodiode + CMOS TIA (1.25 Gb/s, SKY130A)

End-to-end design and simulation of an integrated optical receiver front-end: from optical power at 1550 nm, through a germanium PIN photodiode, a CMOS transimpedance amplifier (TIA) and an output buffer, to eye diagrams and bit-error-rate (BER) estimates. Built with an open-source flow (Xschem, ngspice, GDSFactory, KLayout) plus MATLAB for system-level modelling.

**Status: simulation-only project.** Nothing was fabricated or measured. Results come from transistor-level SPICE simulation of the SKY130A design (tt corner, 27 C, VDD = 1.8 V); the optical channel and photodiode parameters are literature assumptions.

## TL;DR

- **Problem:** recover reliable bits from a very weak optical signal (tens of uW) at Gb/s rates. The photodiode capacitance forces a three-way trade-off between bandwidth, noise and stability.
- **Approach:** a self-biased inverter TIA with shunt feedback plus an inverter buffer in SKY130A, simulated from photocurrent to eye diagram and BER.
- **Result at 1.25 Gb/s** (PRBS7, Pavg = -14.96 dBm, ER = 8 dB): 907.3 MHz bandwidth, 3.28 kohm transimpedance, 131.4 mVpp output swing, 120.5 mV inner eye (+/-3 sigma), noise-limited sensitivity **-24.28 dBm at BER = 1e-12** and **+9.32 dB** net margin, with 0.541 mW DC power and a 97.4 deg loop phase margin.

## 1. Why this project

Fibre links and data centres carry information as light pulses. The receiver must turn a few tens of microwatts of optical power into a clean digital signal. Every dB of receiver sensitivity gained means less transmitter power, or a longer or cheaper link.

The TIA sits right after the photodiode, so its noise is added first and matters most. In silicon photonics the Ge detector and the electronics can share one chip. This repository does not claim a new result: it is a worked design of a known circuit, documented with its trade-offs and limitations.

## 2. System overview

```
NRZ-OOK light (1550 nm) -> coupler + waveguide loss -> Ge PIN photodiode -> TIA -> Buffer -> eye diagram / BER
        MATLAB                    MATLAB                Xschem/ngspice    Xschem/ngspice  Xschem/ngspice   MATLAB
```

| Stage | Model, justification and assumptions | Tool |
|---|---|---|
| Optical source | 1.25 Gb/s PRBS7, NRZ-OOK (Tb = 800 ps, 32 samples/bit in the stimulus, 4 cycles = 406.4 ns). PRBS7 (127 bits) exposes worst-case 7-bit run-length ISI patterns. Extinction ratio ER = 8 dB. | MATLAB |
| Photonic channel | Passive attenuation in dB: fibre-to-chip coupling loss and silicon waveguide loss (literature assumptions, not EM-simulated). | MATLAB |
| Photodiode and AC coupling | Iph = R*Popt + Idark, R = 0.8 A/W (Ge-on-Si, ideal 1.25 A/W at 1550 nm), Idark = 5 nA, Cj = 75 fF, Rs = 20 ohm, Rsh = 10 Mohm (typical small-area Ge PIN literature values). A 1 nF series Cac blocks the DC photocurrent. | Xschem + ngspice |
| Receiver front-end | Self-biased CMOS inverter TIA (`tia_cmos`) + CMOS inverter output buffer (`buffer_cmos`) in SKY130A. | Xschem + ngspice |
| Signal integrity | Transient resampled to 20 ps (40 samples/bit), bandwidth-matched Gaussian noise, eye height/swing at the best sampling phase, Q-factor BER (Q = 7.0345 at BER = 1e-12). | MATLAB |

MATLAB-ngspice co-simulation: MATLAB generates the photocurrent and writes it as a piecewise-linear source (`iph_pwl.inc`, node `Iph`). ngspice simulates the circuit and exports the output voltage (`vout_definitivo.txt`). MATLAB reads it back for eye and BER analysis.

The stimulus source must carry the **mean photocurrent as its DC value** (first line `I_ph 0 Iph DC 25.54u PWL(`), otherwise the `.op` biases the AC-coupled node at the first sample and the TIA sees a shifted signal (this was found and fixed during the project; with the fix the mean output sits at its idle point).

## 3. Circuit

SkyWater SKY130A (130 nm CMOS, VDD = 1.8 V). The TIA is a self-biased inverter (nfet_01v8 / pfet_01v8, Wn = Wp = 10 um, L = 0.15 um) with shunt feedback Rf = 1 kohm || Cf = 125 fF, AC-coupled at the input through Cac = 1 nF. It is followed by a CMOS inverter output buffer (Wp = 12 um, Wn = 4 um) driving CL = 25 fF. Each subcircuit contains its own VDD source. A symmetric 4/4 buffer (Wp = Wn = 4 um) was also evaluated to check DC threshold alignment.

## 4. Key results

All values: 10/10 + 12/4, tt corner, 27 C, VDD = 1.8 V, Pavg = -14.96 dBm unless stated.

| Category | Parameter | Value | Notes |
|---|---|---|---|
| Operating point | Photodiode DC current | 25.54 uA | Includes Idark = 5 nA |
| | DC voltage at photodiode node | 255.37 V | Numerical artefact: Rsh is the only DC path and the capacitors are open at DC; blocked by Cac, no device sees it |
| | TIA output (vtia) | 0.798 V | Self-bias of the 10/10 inverter |
| | Buffer output (vout) | 1.628 V | Idle point of the 12/4 inverter |
| Power | TIA / buffer / total | 0.360 / 0.180 / 0.541 mW | IDD = 200.16 uA and 100.15 uA |
| Frequency response (.ac) | ZT at 10 MHz | 70.32 dBohm (3.28 kohm) | Mid-band; ZT/Rf = 3.3 |
| | Peak gain | 70.32 dBohm | No peaking (0.00 dB) |
| | -3 dB bandwidth | 907.34 MHz | Target >= 0.7 x 1.25 Gb/s = 875 MHz |
| Stability (Tian, dual injection) | Loop gain at DC | 22.1 dB | |
| | Unity-gain frequency | 3.52 GHz | Phase at crossover -82.57 deg |
| | Phase margin | 97.43 deg | No peaking in ZT |
| Noise (10-900 MHz) | Output-integrated noise | 1.012 mVrms | |
| | Input-referred noise | 308.35 nArms | Referred with ZT(10 MHz) = 3.282 kohm |
| Transient and eye (1.25 Gb/s) | Mean TIA voltage | 0.798 V | At its `.op` point, no DC shift |
| | Mean output voltage | 1.614 V | Output spans 1.542-1.675 V (idle 1.628 V) |
| | Output swing | 131.39 mVpp | Best sample 6/40 (20 ps grid) |
| | Inner eye height (+/-3 sigma) | 120.50 mV | Gaussian noise filtered at 907.34 MHz |
| Sensitivity and BER | Q at nominal power | 60.15 (BER ~ 0) | Error-free at -14.96 dBm |
| | Sensitivity at BER 1e-12 | **-24.28 dBm** | Noise-limited, Q linear in optical power (Q = 7.0345), ideal levels, no ISI penalty |
| | Net link margin over sensitivity | **+9.32 dB** | In addition to the 3 dB engineering margin below |
| Monte Carlo (100 runs, tt_mm) | ZT | 70.59 +/- 2.94 dBohm | mean +/- sigma |
| | -3 dB bandwidth | 888.04 +/- 97.48 MHz | +/-3 sigma range 595.6-1180.5 MHz |

The measured swing (131.4 mVpp) is within about 8% of the linear estimate (2*Iavg*(ER-1)/(ER+1) x ZT = 37.1 uA x 3.28 kohm = 122 mV), so the residual nonlinearity is mild once the stimulus DC is correct.

### Rf sweep (Rf*Cf = 125 ps constant)

| Rf (kohm) | Cf (fF) | ZT (dBohm) | ZT (kohm) | BW (MHz) | Input noise (nArms) | DC power (mW) | BW >= 875 MHz |
|---|---|---|---|---|---|---|---|
| 1.0 | 125.00 | 70.32 | 3.28 | 907.34 | 308.35 | 0.541 | Yes (selected) |
| 2.0 | 62.50 | 77.99 | 7.94 | 829.82 | 145.09 | 0.541 | No |
| 3.0 | 41.67 | 82.00 | 12.59 | 801.00 | 101.72 | 0.541 | No |
| 4.0 | 31.25 | 84.73 | 17.24 | 776.78 | 81.29 | 0.541 | No |
| 5.0 | 25.00 | 86.81 | 21.90 | 753.96 | 69.22 | 0.541 | No |

The output noise (input noise x ZT) only grows from 1.01 to 1.52 mV across the sweep, so the input-referred noise falls almost as 1/Rf: the noise is dominated by the amplifier and buffer, not by Rf. Taking the noise-limited sensitivity as proportional to the input noise, Rf = 2 kohm would improve it by about 3.3 dB and Rf = 5 kohm by about 6.5 dB, at the cost of bandwidth below the 875 MHz rule of thumb. That estimate ignores ISI, so it has to be confirmed with the transient eye before changing the selected design.

### Photonic link budget

| Link item | Value | Type / justification |
|---|---|---|
| Average power at detector (Pavg) | 31.93 uW (-14.96 dBm) | Derived: Pavg = Iavg / R, Iavg = 25.54 uA, R = 0.8 A/W |
| Fibre-to-chip coupling loss | 2.00 dB | Assumption (grating coupler, typical 1-3 dB) |
| Waveguide propagation loss | 1.00 dB | Assumption: 2.0 dB/cm x 0.5 cm |
| Engineering margin | 3.00 dB | Assumption (process, temperature, ageing). Added to the transmitter power. |
| Required transmitter power | 127.1 uW (-8.96 dBm) | Pavg + 3 dB (channel) + 3 dB (margin) |
| Sensitivity at BER 1e-12 | -24.28 dBm | Noise-limited |
| Net power margin over sensitivity | **+9.32 dB** | Pavg minus sensitivity, in addition to the engineering margin |

Coupler, waveguide and margin values are typical literature figures used as assumptions.

## 5. Validation

| Check | Expected | Obtained | Notes |
|---|---|---|---|
| PRBS7 bit balance | Iavg = R x Pavg = 25.54 uA | 25.54 uA | 64 ones / 63 zeros, <0.8% offset |
| CMOS inverter thresholds | VDD/2 ~ 0.90 V (1:3) | Vbias = 0.891 V, A0 ~ 11.05 | Unit 1:3 inverter (Wn = 1 um, Wp = 3 um: gm = 504.5 uS, Cin = 7.56 fF); 1:1 TIA (10/10) self-biases at 0.798 V |
| DC bias after fix | Mean output ~ idle point | vtia 0.7975 V vs 0.7977 V; vout 1.614 V vs 1.628 V | Mean shift only -15 mV |
| Output noise vs input noise | 1.012 mV / 3.282 kohm | 308.35 nA | Consistent |
| Swing vs linear estimate | ~122 mV | 131.4 mV | +8%, mild buffer-gain variation |
| Q at nominal power | ki*P/in_rms = 60.1 | 60.15 | ki = R(ER-1)/(ER+1) |
| Bandwidth target | >= 875 MHz | 907.34 MHz | Met in tt; see Monte Carlo below |

Analytical cross-checks of bandwidth and noise (Sackinger-style equations with Rf, Cj, gm and Cin) are still pending and would be the independent validation of the SPICE results.

## 6. Visual highlights

Eye diagram and BER curve (`results/eye_diagram.png`, `results/ber_curve.png`) and the illustrative GDSFactory/KLayout photonic layout (`results/klayout_layout.png`; not a verified photonic design: waveguide drawn at 200 um for clarity vs 0.5 cm assumed in the budget; no EM simulation).

## 7. Key design decisions

- **Topology:** inverter-based shunt-feedback TIA. It self-biases, needs few devices and has well-known behaviour.
- **Sizing (10/10 + 12/4):** chosen from width sweeps (W = 4-10 um); W_tia = 10 um is at the sweep boundary (wider devices untested). Trade-off between bandwidth (907 MHz), noise (308 nArms) and power (0.541 mW).
- **Rf = 1 kohm, Cf = 125 fF:** the only point of the Rf sweep that meets the 875 MHz bandwidth rule; phase margin 97.4 deg (Tian). Larger Rf lowers input noise strongly (see sweep) and is the main candidate for future optimisation.
- **Output buffer (Wp = 12 um, Wn = 4 um):** isolates the TIA feedback node from CL and gives ~3.3x idle gain. The asymmetric buffer has a ~93 mV threshold mismatch with the 1:1 TIA but keeps BW above 900 MHz, while a symmetric 4/4 buffer centres DC at 0.939 V (329.3 mVpp) but drops BW to 441.2 MHz.
- **AC coupling (1 nF):** blocks the average photocurrent so the self-biased TIA stays at 0.798 V.
- **SKY130A:** open, documented and runs in ngspice; no photonic devices or HBTs, so its speed limits the design.

## 8. Limitations

- **Simulation and pre-layout only:** no fabrication, measurement, parasitic extraction or pad/bond-wire models.
- **Mismatch sensitivity:** with Monte Carlo mismatch (tt_mm), bandwidth is 888 +/- 97 MHz. If the distribution is Gaussian, roughly 45% of samples fall below the 875 MHz target (595.6 MHz at -3 sigma), so the design has no bandwidth margin against mismatch.
- **PVT corners:** ss/ff corners (previously run on an earlier sizing: ss/125 C gave 293 MHz and ff/-40 C showed ~20 dB peaking) have **not yet been re-run** on 10/10 + 12/4 and are not reported here.
- **TIA-to-buffer DC offset (~93 mV):** the 1:1 TIA (0.798 V) and the 1:3 buffer (~0.891 V threshold) are mismatched, which causes the +8% swing deviation. Noise is injected post-transient in MATLAB instead of being propagated through the nonlinear devices.
- **Sensitivity definition:** -24.28 dBm is noise-limited and uses ideal levels; the ISI penalty is not included (the eye is almost fully open at -14.96 dBm, but it was not measured near sensitivity in this final run).
- **Unphysical DC node:** the photodiode node sits at 255 V in the `.op` because only Rsh provides a DC path; a realistic bias path is not modelled.
- **Noise and photodiode assumptions:** shot and thermal noise are modelled (no RIN, no 1/f); Cj = 75 fF, Idark = 5 nA and passive optical losses are literature assumptions.
- **Process and sweep boundaries:** verified at 1.25 Gb/s; 2.5 Gb/s is limited by the input pole (Cj + gate capacitances) and by W_tia <= 10 um.

## 9. Future work

- Re-run ss/ff corners on the final sizing and add a script to the repository.
- Evaluate Rf = 2-3 kohm in the transient (ISI and eye closure) to check whether the predicted 3-5 dB sensitivity gain survives the lower bandwidth.
- Add an analytical bandwidth/noise cross-check of the CMOS TIA.
- Evaluate wider symmetric 1:1 buffers (8/8, 10/10) or AC-coupled self-biasing between TIA and buffer to align thresholds at ~0.8 V.
- Add post-layout extraction in Magic/KLayout.
- Port the TIA core to a SiGe BiCMOS process (open IHP SG13G2 PDK) for 5-10 Gb/s and add a CDR back-end.

## 10. Repository structure

```
silicon-photonic-receiver/
├── README.md
├── LICENSE
├── matlab/        data.m, iph_pwl.inc, eye_diagram.m  (eye + sensitivity + BER curve)
├── xschem/        Photodiode.sch, CMOS.sch, Buffer.sch
├── ngspice/       tia_cmos_ac_noise_power.spice, tia_cmos_montecarlo.spice,
│                  tia_cmos_rf_sweep.spice, tia_cmos_stability.spice, tia_cmos_tran.spice
├── photonics/     link.py, link.gds, code_gds.txt
├── results/       eye_diagram.png, ber_curve.png, klayout_layout.png, final_signal.png
└── docs/          architecture.png, validation.md, logbook.md
```

## 11. Quick start

| Tool | Version tested |
|---|---|
| MATLAB | R2026b Update 2 (26.2.0.3468271) |
| ngspice | ngspice-47 |
| Xschem | XSCHEM V3.4.8RC |
| SKY130A PDK | sky130A (open_pdks 1.0.608, commit 1689ac3f2d) |
| GDSFactory / KLayout | gdsfactory 9.51.0 / KLayout 0.30.12 |
| OS / container | Ubuntu 24.04.5 LTS (IIC-OSIC-TOOLS 2026.10) |

1. Generate the stimulus: run `matlab/data.m` to create `iph_pwl.inc` (1.25 Gb/s NRZ-OOK, 4 PRBS7 cycles = 406.4 ns). The first line must be `I_ph 0 Iph DC <mean> PWL(` with `<mean>` the average of the samples (25.54u at -14.96 dBm).
2. Run ngspice from `ngspice/cmos` (all netlists use node `Iph` for the photodiode).
3. `tia_cmos_tran.spice` writes `vout_definitivo.txt`; copy it next to `matlab/eye_diagram.m` and run it (needs the Communications Toolbox for `eyediagram`).
4. Layout: `cd photonics && PDK="" python3 link.py && PDK="" klayout -l link.lyp link.gds`.

## 12. References

- E. Sackinger, *Analysis and Design of Transimpedance Amplifiers for Optical Receivers*, Wiley.
- B. Razavi, *Design of Integrated Circuits for Optical Communications*, Wiley.
- S. M. Sze and K. K. Ng, *Physics of Semiconductor Devices*, Wiley.
- SkyWater Open-Source PDK (sky130A) documentation and BSIM4 device models.

## License

MIT. See LICENSE.

## Author

Ferran Freixas Carbo - ferranfreixas7@gmail.com
