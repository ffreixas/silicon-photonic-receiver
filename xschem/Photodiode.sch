v {xschem version=3.4.8RC file_version=1.3}
G {}
K {}
V {}
S {}
F {}
E {}
N 170 -380 250 -380 {lab=0}
N 250 -410 250 -380 {lab=0}
N 170 -410 170 -380 {lab=0}
N 330 -410 330 -350 {lab=#net1}
N 450 -430 570 -430 {lab=#net2}
N 450 -490 570 -490 {lab=#net2}
N 450 -490 450 -430 {lab=#net2}
N 750 -490 750 -430 {lab=vtia}
N 330 -350 360 -350 {lab=#net1}
N 420 -350 450 -350 {lab=#net2}
N 450 -350 450 -310 {lab=#net2}
N 450 -310 540 -310 {lab=#net2}
N 450 -430 450 -350 {lab=#net2}
N 630 -430 750 -430 {lab=vtia}
N 630 -490 750 -490 {lab=vtia}
N 750 -310 790 -310 {lab=vtia}
N 880 -310 930 -310 {lab=Vout}
N 170 -470 330 -470 {lab=Iph}
N 750 -430 750 -310 {lab=vtia}
N 650 -310 750 -310 {lab=vtia}
C {code_shown.sym} -90 30 0 0 {name=s1 only_toplevel=false value="
.lib /foss/pdks/ciel/sky130/versions/1689ac3f2dc763876eaf967227c7dfe831b031ae/sky130A/libs.tech/ngspice/sky130.lib.spice tt
.include /foss/designs/iph_pwl.inc
.param vdd_val = 1.8

.control
.endc
.save all

"}
C {capa.sym} 250 -440 0 0 {name=C_j
m=1
value=75f
footprint=1206
device="ceramic capacitor"}
C {res.sym} 170 -440 0 0 {name=R_sh
value=10Meg
footprint=1206
device=resistor
m=1
}
C {res.sym} 330 -440 0 0 {name=R_s
value=20
footprint=1206
device=resistor
m=1}
C {gnd.sym} 170 -380 0 0 {name=l1 lab=0}
C {res.sym} 600 -430 3 0 {name=Rf
value=2.5k
footprint=1206
device=resistor
m=1}
C {opin.sym} 930 -310 0 0 {name=p2 lab=Vout}
C {capa.sym} 600 -490 3 0 {name=Cf
m=1
value=20f
footprint=1206
device="ceramic capacitor"}
C {capa.sym} 920 -280 0 0 {name=C_L
m=1
value=25f
footprint=1206
device="ceramic capacitor"}
C {gnd.sym} 920 -250 0 0 {name=l6 lab=0}
C {capa.sym} 390 -350 3 0 {name=C_ac
m=1
value=1n
footprint=1206
device="ceramic capacitor"}
C {cmos.sym} 420 -160 0 0 {name="xTIA"}
C {buffer.sym} 790 -200 0 0 {name=xbuffer}
C {lab_pin.sym} 750 -310 0 0 {name=p1 sig_type=std_logic lab=vtia}
C {lab_wire.sym} 170 -470 0 0 {name=p3 sig_type=std_logic lab=Iph}
