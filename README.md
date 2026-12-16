# Silicon Photonic Optical Receiver: Ge PIN Photodiode + CMOS TIA (1.25 Gb/s, SKY130A)
 
End-to-end design and simulation of an integrated optical receiver front-end: from optical power at 1550 nm, through a germanium PIN photodiode, a CMOS transimpedance amplifier (TIA) and an output buffer, to eye diagrams and bit-error-rate (BER) estimates. Built with an open-source flow (Xschem, ngspice, GDSFactory, KLayout) plus MATLAB for system-level modelling.
 
**Status: simulation-only project.** Nothing was fabricated or measured. Results come from transistor-level SPICE simulation of the SKY130A design (tt corner, 27ºC, VDD = 1.8 V); the optical channel and photodiode parameters are literature assumptions.
 
## TL;DR
 
- **Problem:** recover reliable bits from a very weak optical signal (tens of uW) at Gb/s rates. The photodiode capacitance forces a three-way trade-off between bandwidth, noise and stability.
- **Approach:** a self-biased inverter TIA with shunt feedback plus an inverter buffer in SKY130A, simulated from photocurrent to eye diagram and BER. Rf and Cf were optimised in a two-dimensional sweep.
- **Result at 1.25 Gb/s** (PRBS7, Pavg = -14.96 dBm, ER = 8 dB, Rf = 2.5 kohm, Cf = 20 fF): 1169.2 MHz bandwidth, 10.26 kohm transimpedance, 474.1 mVpp output swing, 446.5 mV inner eye (+/-3 sigma, see Limitations), noise-limited sensitivity **-26.52 dBm at BER = 1e-12** and **+11.56 dB** net margin, with 0.541 mW DC power and an 88.9 deg loop phase margin. With the same noise band (10 MHz-5 GHz), this is 3.55 dB better than the initial sizing (Rf = 1 kohm, Cf = 125 fF, -22.97 dBm).
 
## 1. Why this project
 
Fibre links and data centres carry information as light pulses. The receiver must turn a few tens of microwatts of optical power into a clean digital signal. Every dB of receiver sensitivity gained means less transmitter power, or a longer or cheaper link.
 
The TIA sits right after the photodiode, so its noise is added first and matters most. In silicon photonics the Ge detector and the electronics can share one chip. This repository does not claim a new result: it is a worked design of a known circuit, documented with its trade-offs and limitations.
 
## 2. System overview

![System Architecture](docs/new_architecture.png)
 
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
 
The stimulus source must carry the **mean photocurrent as its DC value** (first line `I_ph 0 Iph DC 25.54u PWL(`), otherwise the `.op` biases the AC-coupled node at the first sample and the TIA sees a shifted signal (this was found and fixed during the project, twice). Check after regenerating the netlist: the `.op` must give 255.37 V on `Iph`, and the mean TIA voltage must match its idle 0.798 V.
 
## 3. Circuit
 
SkyWater SKY130A (130 nm CMOS, VDD = 1.8 V). The TIA is a self-biased inverter (nfet_01v8 / pfet_01v8, Wn = Wp = 10 um, L = 0.15 um) with shunt feedback Rf = 2.5 kohm || Cf = 20 fF, AC-coupled at the input through Cac = 1 nF. It is followed by a CMOS inverter output buffer (Wp = 12 um, Wn = 4 um) driving CL = 25 fF. Each subcircuit contains its own VDD source. The initial sizing (Rf = 1 kohm, Cf = 125 fF) is kept as a reference, and a symmetric 4/4 buffer (Wp = Wn = 4 um) was also evaluated to check DC threshold alignment.
 
## 4. Key results
 
All values: 10/10 + 12/4, Rf = 2.5 kohm, Cf = 20 fF, tt corner, 27ºC, VDD = 1.8 V, Pavg = -14.96 dBm unless stated. Reference values (Rf = 1 kohm, Cf = 125 fF) are given in the notes.
 
| Category | Parameter | Value | Notes |
|---|---|---|---|
| Operating point | Photodiode DC current | 25.54 uA | Includes Idark = 5 nA |
| | DC voltage at photodiode node | 255.37 V | Numerical artefact: Rsh is the only DC path and the capacitors are open at DC; blocked by Cac, no device sees it |
| | TIA output (vtia) | 0.798 V | Self-bias of the 10/10 inverter |
| | Buffer output (vout) | 1.628 V | Idle point of the 12/4 inverter |
| Power | TIA / buffer / total | 0.360 / 0.180 / 0.541 mW | IDD = 200.16 uA and 100.15 uA; ~0.43 pJ/bit |
| Frequency response (.ac) | ZT at 10 MHz | 80.23 dBohm (10.26 kohm) | Mid-band; ZT/Rf = 4.1. Reference: 70.32 dBohm (3.28 kohm) |
| | Peak gain | 80.23 dBohm | No peaking (0.0003 dB above the 10 MHz value) |
| | -3 dB bandwidth | 1169.18 MHz | Target >= 0.7 x 1.25 Gb/s = 875 MHz. Reference: 907.34 MHz |
| Stability (Tian, dual injection) | Loop gain at DC | 22.17 dB | |
| | Unity-gain frequency | 2.15 GHz | Phase at crossover -91.12 deg. Reference: 3.52 GHz |
| | Phase margin | 88.88 deg | Single crossover, no peaking in ZT. Reference: 97.43 deg; the testbench reproduces it |
| Noise (10 MHz-5 GHz) | Output-integrated noise | 1.890 mVrms | Reference: 1.368 mVrms |
| | Input-referred noise | 184.18 nArms | Referred with ZT(10 MHz) = 10.264 kohm. Reference: 416.66 nArms. Over 10-900 MHz (superseded): 121.5 / 308.35 nArms |
| Transient and eye (1.25 Gb/s) | Mean TIA voltage | 0.797 V | At its `.op` point, no DC shift; swings symmetrically 0.759-0.836 V |
| | Mean output voltage | 1.515 V | Output spans 1.255-1.729 V (idle 1.628 V, i.e. +101 / -373 mV). Reference: 1.614 V |
| | Output swing | 474.1 mVpp | Asymmetric, buffer nonlinearity. Reference: 131.39 mVpp |
| | Inner eye height (+/-3 sigma) | 446.51 mV | Gaussian noise of 121.5 nArms (10-900 MHz) filtered at 1169.18 MHz; to be re-run with 184.18 nArms. Reference: 120.50 mV |
| Sensitivity and BER | Q at nominal power | ~100.7 (BER ~ 0) | Calculated as ki*P/i_n with 184.18 nArms; not yet extracted from the eye |
| | Sensitivity at BER 1e-12 | **-26.52 dBm** | Noise-limited over 10 MHz-5 GHz, Q linear in optical power (Q = 7.0345), ideal levels, no ISI penalty. Reference: -22.97 dBm |
| | Net link margin over sensitivity | **+11.56 dB** | In addition to the 3 dB engineering margin below. Reference: +8.01 dB |
| Monte Carlo (100 runs, tt_mm) | ZT | 80.11 +/- 2.63 dBohm | mean +/- sigma, mismatch only |
| | -3 dB bandwidth | 1163.6 +/- 140.7 MHz | +/-3 sigma range 741.5-1585.7 MHz; maximum peaking over all samples 6.2e-4 dB |
 
The measured swing (474.1 mVpp) is 24% above the linear estimate (2*Iavg*(ER-1)/(ER+1) x ZT = 37.1 uA x 10.26 kohm = 381 mV) and asymmetric: the TIA output moves +/-38 mV around its idle point, but the buffer turns that into +101 mV and -373 mV. The buffer input rests below its ~0.891 V threshold (see Limitations). At the reference sizing the deviation was only +8%.
 
### Rf and Cf sweep
 
| Rf (kohm) | Cf (fF) | ZT (dBohm) | ZT (kohm) | BW (MHz) | Input noise, 10-900 MHz (nArms) | BW >= 875 MHz |
|---|---|---|---|---|---|---|
| 1.0 | 125.0 | 70.32 | 3.28 | 907.3 | 308.4 | Yes (reference sizing) |
| 2.0 | 62.5 | 77.99 | 7.94 | 829.8 | 145.1 | No (Rf*Cf = 125 ps) |
| 2.0 | 25.0 | 77.99 | 7.94 | 1186.1 | 148.0 | Yes |
| 2.5 | 40.0 | 80.23 | 10.26 | 908.8 | 119.7 | Yes |
| 2.5 | 25.0 | 80.23 | 10.26 | 1092.8 | 121.2 | Yes |
| 2.5 | 20.0 | 80.23 | 10.26 | 1169.2 | 121.5 | Yes (selected) |
| 2.5 | 10.0 | 80.23 | 10.26 | 1351.9 | 122.0 | Yes |
 
The first sweep kept Rf*Cf = 125 ps, so the bandwidth was limited by the feedback pole and fell as Rf grew. Sweeping Cf independently shows that ZT does not depend on Cf and that the noise changes by less than 2% across it, so Cf only trades bandwidth. The input-referred noise falls almost as 1/Rf because the output noise barely grows with Rf: the noise is dominated by the amplifier and buffer, not by Rf. Rf = 2.5 kohm with Cf = 20 fF was chosen as the point with the lowest noise that still keeps bandwidth margin against mismatch (Monte Carlo mean 1164 MHz); Rf = 2 kohm gives more bandwidth, but about 17% more input noise.
 
The sweep noise column uses the 10-900 MHz band. Over the full 10 MHz-5 GHz band the selected design has 184.18 nArms and the reference 416.66 nArms. The improvement is 3.55 dB at 5 GHz and at 10 GHz (the noise grows 2.7% and 2.9% between 5 and 10 GHz), against 4.04 dB when the integration stops at 900 MHz, which truncates the band of the wider design.
 
### Photonic link budget
 
| Link item | Value | Type / justification |
|---|---|---|
| Average power at detector (Pavg) | 31.93 uW (-14.96 dBm) | Derived: Pavg = Iavg / R, Iavg = 25.54 uA, R = 0.8 A/W |
| Fibre-to-chip coupling loss | 2.00 dB | Assumption (grating coupler, typical 1-3 dB) |
| Waveguide propagation loss | 1.00 dB | Assumption: 2.0 dB/cm x 0.5 cm |
| Engineering margin | 3.00 dB | Assumption (process, temperature, ageing). Added to the transmitter power. |
| Required transmitter power | 127.1 uW (-8.96 dBm) | Pavg + 3 dB (channel) + 3 dB (margin) |
| Sensitivity at BER 1e-12 | -26.52 dBm | Noise-limited, 10 MHz-5 GHz |
| Net power margin over sensitivity | **+11.56 dB** | Pavg minus sensitivity, in addition to the engineering margin |
 
Coupler, waveguide and margin values are typical literature figures used as assumptions.
 
## 5. Validation
 
| Check | Expected | Obtained | Notes |
|---|---|---|---|
| PRBS7 bit balance | Iavg = R x Pavg = 25.54 uA | 25.54 uA | 64 ones / 63 zeros, <0.8% offset |
| CMOS inverter thresholds | VDD/2 ~ 0.90 V (1:3) | Vbias = 0.891 V, A0 ~ 11.05 | Unit 1:3 inverter (Wn = 1 um, Wp = 3 um: gm = 504.5 uS, Cin = 7.56 fF); 1:1 TIA (10/10) self-biases at 0.798 V |
| DC bias after fix | Mean TIA voltage ~ idle point | vtia 0.7973 V vs 0.7977 V | The stimulus DC fix works; the mean output (1.515 V vs 1.628 V idle) is lower because of the buffer asymmetry |
| Output noise vs input noise | 1.890 mV / 10.264 kohm | 184.18 nA | Consistent |
| Swing vs linear estimate | ~381 mV | 474.1 mV | +24%, unequal buffer gain on the two levels |
| Noise integration limit | Improvement independent of the upper limit | 3.55 dB at 5 and at 10 GHz | Noise converged (+2.7% from 5 to 10 GHz) |
| Tian testbench | Reference sizing: 97.43 deg at 3.52 GHz | 97.43 deg at 3.518 GHz | Testbench validated before use on the final sizing |
| Bandwidth target | >= 875 MHz | 1169.18 MHz | Met in tt; see Monte Carlo below |
 
Analytical cross-checks of bandwidth and noise (Sackinger-style equations with Rf, Cj, gm and Cin) are still pending and would be the independent validation of the SPICE results.
 
## 6. Visual highlights
 
Eye diagram and BER curve (`results/eye_diagram.png`, `results/ber_curve.png`) and the illustrative GDSFactory/KLayout photonic layout (`results/klayout_layout.png`; not a verified photonic design: waveguide drawn at 200 um for clarity vs 0.5 cm assumed in the budget; no EM simulation).
 
## 7. Key design decisions
 
- **Topology:** inverter-based shunt-feedback TIA. It self-biases, needs few devices and has well-known behaviour.
- **Sizing (10/10 + 12/4):** chosen from width sweeps (W = 4-10 um); W_tia = 10 um is at the sweep boundary (wider devices untested). Trade-off between bandwidth (1169 MHz), noise (184 nArms over 10 MHz-5 GHz) and power (0.541 mW).
- **Rf = 2.5 kohm, Cf = 20 fF:** chosen from the two-dimensional Rf x Cf sweep. A larger Rf lowers the input noise strongly, and a small Cf recovers the bandwidth that a fixed Rf*Cf product would lose; the phase margin stays at 88.9 deg (Tian). The initial sizing (Rf = 1 kohm, Cf = 125 fF) was limited by its feedback pole.
- **Output buffer (Wp = 12 um, Wn = 4 um):** isolates the TIA feedback node from CL and adds gain. The asymmetric buffer has a ~93 mV threshold mismatch with the 1:1 TIA, which makes the output swing asymmetric but keeps the bandwidth high, while a symmetric 4/4 buffer centres DC at 0.939 V (329.3 mVpp, measured at the reference sizing) but drops the bandwidth to 441.2 MHz.
- **AC coupling (1 nF):** blocks the average photocurrent so the self-biased TIA stays at 0.798 V.
- **SKY130A:** open, documented and runs in ngspice; no photonic devices or HBTs, so its speed limits the design.
 
## 8. Limitations
 
- **Simulation and pre-layout only:** no fabrication, measurement, parasitic extraction or pad/bond-wire models.
- **Mismatch sensitivity:** with Monte Carlo mismatch (tt_mm, 100 runs), bandwidth is 1164 +/- 141 MHz. If the distribution is Gaussian, about 2% of samples fall below the 875 MHz target (-2.05 sigma); the direct count has not been done. The -3 sigma value (741.5 MHz) is below the target, so this is a statistical yield and not a guarantee. The run covers mismatch only, not global process variation.
- **PVT corners and stability:** ss/ff corners, temperature and supply variation have **not yet been run** on the final sizing (earlier runs on a previous sizing: ss/125 C gave 293 MHz and ff/-40 C showed ~20 dB peaking). The 88.9 deg phase margin is nominal only.
- **TIA-to-buffer DC offset (~93 mV):** the 1:1 TIA (0.798 V) and the 1:3 buffer (~0.891 V threshold) are mismatched. The buffer input therefore sits at the low-gain edge of its transition: the swing is asymmetric (+101 / -373 mV from idle) and 24% above the linear estimate. This is attributed to the threshold mismatch, consistent with the 4/4 buffer test; a dedicated DC sweep of the buffer has not been run. MATLAB injects the noise after the transient, using the small-signal ZT, so it does not capture the different buffer gain on the two levels.
- **Sensitivity definition:** -26.52 dBm is noise-limited, integrated over 10 MHz-5 GHz (an upper limit chosen for both sizings), with ideal levels and no ISI penalty. The eye was only measured at -14.96 dBm, not near sensitivity. The inner eye height (446.5 mV) was computed with the 10-900 MHz noise and has to be re-run with 184.18 nArms. A 900 MHz noise cut gave -28.32 dBm; it truncates the noise of the 1.17 GHz receiver and was dropped.
- **Unphysical DC node:** the photodiode node sits at 255 V in the `.op` because only Rsh provides a DC path; a realistic bias path is not modelled.
- **Noise and photodiode assumptions:** shot and thermal noise are modelled (no RIN, no 1/f); Cj = 75 fF, Idark = 5 nA and passive optical losses are literature assumptions.
- **Process and sweep boundaries:** verified at 1.25 Gb/s; 2.5 Gb/s is limited by the input pole (Cj + gate capacitances) and by W_tia <= 10 um.
 
## 9. Future work
 
- Run ss/ff corners, temperature (-40 and 125 C) and supply (+/-10 %) on the final sizing, with bandwidth, noise, phase margin and power in each case, and add the script to the repository.
- Repeat the Monte Carlo with 500 runs and count the yield directly (`sum(bw_vec > 875)`).
- Re-run the eye with the 184.18 nArms noise, extract Q from it, and simulate the transient near sensitivity (-26.5 dBm) to measure the ISI penalty.
- Add an analytical bandwidth/noise cross-check of the CMOS TIA.
- Run a DC sweep of the buffer and align the TIA and buffer thresholds (symmetric 1:1 buffer, e.g. 8/8 or 10/10, or AC-coupled self-biasing between stages) at ~0.8 V.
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
2. Run ngspice from `ngspice/cmos` (all netlists use node `Iph` for the photodiode). In xschem, press Netlist again after every edit of the schematic or the `.inc` file before simulating.
3. `tia_cmos_tran.spice` writes `vout_definitivo.txt`; copy it next to `matlab/eye_diagram.m` and run it (needs the Communications Toolbox for `eyediagram`). Set `f3dB`, `in_rms` and `zt` in the script to the values of the sizing being simulated (1169.18e6, 184.18e-9 and 10263.8 for the final one).
4. Layout: `cd photonics && PDK="" python3 link.py && PDK="" klayout -l link.lyp link.gds`.
 
## License
 
MIT. See LICENSE.
 
## Author
 
Ferran Freixas Carbo - ferranfreixas7@gmail.com
