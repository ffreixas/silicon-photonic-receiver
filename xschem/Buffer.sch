v {xschem version=3.4.8RC file_version=1.3}
G {}
K {}
V {}
S {}
F {}
E {}
N -90 -200 -60 -200 {lab=Vin}
N -90 -60 -60 -60 {lab=Vin}
N -20 -200 0 -200 {lab=#net1}
N -20 -240 -20 -230 {lab=#net1}
N 0 -240 0 -200 {lab=#net1}
N -20 -240 0 -240 {lab=#net1}
N -20 -260 -20 -240 {lab=#net1}
N -20 -20 -20 0 {lab=0}
N -20 -60 0 -60 {lab=0}
N 0 -60 0 -20 {lab=0}
N -20 -20 0 -20 {lab=0}
N -20 -30 -20 -20 {lab=0}
N -20 -130 -20 -90 {lab=Vout}
N -110 -130 -90 -130 {lab=Vin}
N -20 -130 0 -130 {lab=Vout}
N -20 -170 -20 -130 {lab=Vout}
N -90 -130 -90 -60 {lab=Vin}
N -90 -200 -90 -130 {lab=Vin}
C {/foss/pdks/sky130A/libs.tech/xschem/sky130_fd_pr/nfet_01v8.sym} -40 -60 0 0 {name=M1
W=4
L=0.15
nf=1 
mult=1
ad="expr('int((@nf + 1)/2) * @W / @nf * 0.29')"
pd="expr('2*int((@nf + 1)/2) * (@W / @nf + 0.29)')"
as="expr('int((@nf + 2)/2) * @W / @nf * 0.29')"
ps="expr('2*int((@nf + 2)/2) * (@W / @nf + 0.29)')"
nrd="expr('0.29 / @W ')" nrs="expr('0.29 / @W ')"
sa=0 sb=0 sd=0
model=nfet_01v8
spiceprefix=X
}
C {/foss/pdks/sky130A/libs.tech/xschem/sky130_fd_pr/pfet_01v8.sym} -40 -200 0 0 {name=M2
W=12
L=0.15
nf=1
mult=1
ad="expr('int((@nf + 1)/2) * @W / @nf * 0.29')"
pd="expr('2*int((@nf + 1)/2) * (@W / @nf + 0.29)')"
as="expr('int((@nf + 2)/2) * @W / @nf * 0.29')"
ps="expr('2*int((@nf + 2)/2) * (@W / @nf + 0.29)')"
nrd="expr('0.29 / @W ')" nrs="expr('0.29 / @W ')"
sa=0 sb=0 sd=0
model=pfet_01v8
spiceprefix=X
}
C {gnd.sym} -20 0 0 0 {name=l1 lab=0}
C {vsource.sym} -20 -290 2 0 {name=Vdd value=\{vdd_val\} savecurrent=false}
C {opin.sym} 0 -130 0 0 {name=p1 lab=Vout}
C {gnd.sym} -20 -320 2 0 {name=l3 lab=0}
C {ipin.sym} -110 -130 0 0 {name=p2 lab=Vin}
