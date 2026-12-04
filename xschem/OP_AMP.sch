v {xschem version=3.4.8RC file_version=1.3}
G {}
K {}
V {}
S {}
F {}
E {}
N -190 -50 -110 -50 {lab=Vin+}
N -70 -120 -70 -80 {lab=#net1}
N -0 -190 80 -190 {lab=#net1}
N -70 -120 -0 -120 {lab=#net1}
N -0 -190 -0 -120 {lab=#net1}
N -70 -160 -70 -120 {lab=#net1}
N -30 -190 -0 -190 {lab=#net1}
N -160 -260 -160 -240 {lab=V+}
N -70 -260 120 -260 {lab=V+}
N 120 -260 120 -220 {lab=V+}
N 120 -120 120 -80 {lab=Vout}
N -70 -20 -70 -0 {lab=#net2}
N 20 0 120 -0 {lab=#net2}
N 120 -20 120 -0 {lab=#net2}
N 160 -50 220 -50 {lab=Vin-}
N 20 0 20 40 {lab=#net2}
N -70 -0 20 0 {lab=#net2}
N -160 10 -160 40 {lab=#net3}
N -90 70 -20 70 {lab=#net3}
N -160 10 -90 10 {lab=#net3}
N -90 10 -90 70 {lab=#net3}
N -160 -180 -160 10 {lab=#net3}
N -120 70 -90 70 {lab=#net3}
N 120 -120 160 -120 {lab=Vout}
N 120 -160 120 -120 {lab=Vout}
N -160 100 -160 120 {lab=V-}
N -70 120 20 120 {lab=V-}
N 20 100 20 120 {lab=V-}
N -70 120 -70 140 {lab=V-}
N -160 120 -70 120 {lab=V-}
N -70 -290 -70 -260 {lab=V+}
N -160 -260 -70 -260 {lab=V+}
N -70 -260 -70 -220 {lab=V+}
C {npn.sym} -90 -50 0 0 {name=Q3
model=MMBT2222
device=MMBT2222
footprint=SOT23
area=1
m=1}
C {npn.sym} 140 -50 0 1 {name=Q4
model=MMBT2222
device=MMBT2222
footprint=SOT23
area=1
m=1}
C {npn.sym} -140 70 0 1 {name=Q5
model=MMBT2222
device=MMBT2222
footprint=SOT23
area=1
m=1}
C {npn.sym} 0 70 0 0 {name=Q6
model=MMBT2222
device=MMBT2222
footprint=SOT23
area=1
m=1}
C {pnp.sym} -50 -190 0 1 {name=Q1
model=Q2N2907
device=2N2907
footprint=TO92
area=1
m=1}
C {pnp.sym} 100 -190 0 0 {name=Q2
model=Q2N2907
device=2N2907
footprint=TO92
area=1
m=1}
C {res.sym} -160 -210 0 0 {name=R1
value=10k
footprint=1206
device=resistor
m=1}
C {iopin.sym} -70 -290 3 0 {name=p1 lab=V+}
C {iopin.sym} -70 140 1 0 {name=p2 lab=V-}
C {opin.sym} 160 -120 0 0 {name=p3 lab=Vout}
C {ipin.sym} 220 -50 2 0 {name=p4 lab=Vin-}
C {ipin.sym} -190 -50 0 0 {name=p5 lab=Vin+}
C {code_shown.sym} 180 110 0 0 {name=s1 only_toplevel=false value="
.model MMBT2222 npn(Is = 1e-14 BF = 100 VAF = 100)
.model Q2N2907 pnp(Is = 1e-14 BF = 100 VAF = 100)
"}
