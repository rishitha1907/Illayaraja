## ============================================================
## 50 MHz onboard clock
## ============================================================

set_property -dict { PACKAGE_PIN N11 IOSTANDARD LVCMOS33 } [get_ports clk]

create_clock -period 20.000 -name sys_clk [get_ports clk]


## ============================================================
## Bluetooth UART RX
## ============================================================

set_property -dict { PACKAGE_PIN J16 IOSTANDARD LVCMOS33 } [get_ports bt_rxd]


## ============================================================
## 7-SEGMENT DISPLAY
## Cathodes: a b c d e f g
## Active LOW
## ============================================================

set_property -dict { PACKAGE_PIN G2 IOSTANDARD LVCMOS33 } [get_ports {seg[0]}]
set_property -dict { PACKAGE_PIN G1 IOSTANDARD LVCMOS33 } [get_ports {seg[1]}]
set_property -dict { PACKAGE_PIN H5 IOSTANDARD LVCMOS33 } [get_ports {seg[2]}]
set_property -dict { PACKAGE_PIN H4 IOSTANDARD LVCMOS33 } [get_ports {seg[3]}]
set_property -dict { PACKAGE_PIN J5 IOSTANDARD LVCMOS33 } [get_ports {seg[4]}]
set_property -dict { PACKAGE_PIN J4 IOSTANDARD LVCMOS33 } [get_ports {seg[5]}]
set_property -dict { PACKAGE_PIN H2 IOSTANDARD LVCMOS33 } [get_ports {seg[6]}]


## ============================================================
## 7-SEGMENT DIGIT ENABLES
## Active LOW
## ============================================================

set_property -dict { PACKAGE_PIN F2 IOSTANDARD LVCMOS33 } [get_ports {digit_sel[0]}]
set_property -dict { PACKAGE_PIN E1 IOSTANDARD LVCMOS33 } [get_ports {digit_sel[1]}]
set_property -dict { PACKAGE_PIN G5 IOSTANDARD LVCMOS33 } [get_ports {digit_sel[2]}]
set_property -dict { PACKAGE_PIN G4 IOSTANDARD LVCMOS33 } [get_ports {digit_sel[3]}]


## ============================================================
## PCM5102A I2S AUDIO
## ============================================================

## LRCK / LCK
set_property -dict { PACKAGE_PIN M16 IOSTANDARD LVCMOS33 } [get_ports i2s_lck]

## DATA / DIN
set_property -dict { PACKAGE_PIN N16 IOSTANDARD LVCMOS33 } [get_ports i2s_din]

## BCLK / BCK
set_property -dict { PACKAGE_PIN P15 IOSTANDARD LVCMOS33 } [get_ports i2s_bck]