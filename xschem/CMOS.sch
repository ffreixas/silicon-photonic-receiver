v {xschem version=3.4.8RC file_version=1.3}
G {}
K {}
V {}
S {}
F {}
E {}
N -240 -170 -210 -170 {lab=Vin}
N -240 -30 -210 -30 {lab=Vin}
N -170 -170 -150 -170 {lab=#net1}
N -170 -210 -170 -200 {lab=#net1}
N -150 -210 -150 -170 {lab=#net1}
N -170 -210 -150 -210 {lab=#net1}
N -170 -230 -170 -210 {lab=#net1}
N -170 10 -170 30 {lab=0}
N -170 -30 -150 -30 {lab=0}
N -150 -30 -150 10 {lab=0}
N -170 10 -150 10 {lab=0}
N -170 0 -170 10 {lab=0}
N -240 -100 -240 -30 {lab=Vin}
N -170 -100 -170 -60 {lab=Vout}
N -260 -100 -240 -100 {lab=Vin}
N -240 -170 -240 -100 {lab=Vin}
N -170 -100 -150 -100 {lab=Vout}
N -170 -140 -170 -100 {lab=Vout}
C {/foss/pdks/sky130A/libs.tech/xschem/sky130_fd_pr/nfet_01v8.sym} -190 -30 0 0 {name=M1
W=10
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
C {/foss/pdks/sky130A/libs.tech/xschem/sky130_fd_pr/pfet_01v8.sym} -190 -170 0 0 {name=M2
W=10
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
C {gnd.sym} -170 30 0 0 {name=l1 lab=0}
C {vsource.sym} -170 -260 2 0 {name=Vdd value=\{vdd_val\} savecurrent=false}
C {gnd.sym} -170 -290 2 0 {name=l2 lab=0}
C {opin.sym} -150 -100 0 0 {name=p1 lab=Vout}
C {ipin.sym} -260 -100 0 0 {name=p2 lab=Vin}
