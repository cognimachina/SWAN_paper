# clk input is from the 100 MHz oscillator on Boolean board
create_clock -period 10.000 -name gclk [get_ports {clk_i}]
set_property -dict {PACKAGE_PIN F14 IOSTANDARD LVCMOS33} [get_ports {clk_i}]

# On-board Slide Switches [node_id_xyz_sw] X[11:8],Y[7:4],Z[3:0]
set_property -dict {PACKAGE_PIN V2 IOSTANDARD LVCMOS33} [get_ports {node_id_xyz_sw[0]}]
set_property -dict {PACKAGE_PIN U2 IOSTANDARD LVCMOS33} [get_ports {node_id_xyz_sw[1]}]
set_property -dict {PACKAGE_PIN U1 IOSTANDARD LVCMOS33} [get_ports {node_id_xyz_sw[2]}]
set_property -dict {PACKAGE_PIN T2 IOSTANDARD LVCMOS33} [get_ports {node_id_xyz_sw[3]}]
set_property -dict {PACKAGE_PIN T1 IOSTANDARD LVCMOS33} [get_ports {node_id_xyz_sw[4]}]
set_property -dict {PACKAGE_PIN R2 IOSTANDARD LVCMOS33} [get_ports {node_id_xyz_sw[5]}]
set_property -dict {PACKAGE_PIN R1 IOSTANDARD LVCMOS33} [get_ports {node_id_xyz_sw[6]}]
set_property -dict {PACKAGE_PIN P2 IOSTANDARD LVCMOS33} [get_ports {node_id_xyz_sw[7]}]
set_property -dict {PACKAGE_PIN P1 IOSTANDARD LVCMOS33} [get_ports {node_id_xyz_sw[8]}]
set_property -dict {PACKAGE_PIN N2 IOSTANDARD LVCMOS33} [get_ports {node_id_xyz_sw[9]}]
set_property -dict {PACKAGE_PIN N1 IOSTANDARD LVCMOS33} [get_ports {node_id_xyz_sw[10]}]
set_property -dict {PACKAGE_PIN M2 IOSTANDARD LVCMOS33} [get_ports {node_id_xyz_sw[11]}]
#set_property -dict {PACKAGE_PIN M1 IOSTANDARD LVCMOS33} [get_ports {sw[12]}]
#set_property -dict {PACKAGE_PIN L1 IOSTANDARD LVCMOS33} [get_ports {sw[13]}]
set_property -dict {PACKAGE_PIN K2 IOSTANDARD LVCMOS33} [get_ports {page_sel7seg_sw[0]}]
set_property -dict {PACKAGE_PIN K1 IOSTANDARD LVCMOS33} [get_ports {page_sel7seg_sw[1]}]

# On-board LEDs RV_GPIO[15:0]
set_property -dict {PACKAGE_PIN G1 IOSTANDARD LVCMOS33} [get_ports {led_out[0]}]
set_property -dict {PACKAGE_PIN G2 IOSTANDARD LVCMOS33} [get_ports {led_out[1]}]
set_property -dict {PACKAGE_PIN F1 IOSTANDARD LVCMOS33} [get_ports {led_out[2]}]
set_property -dict {PACKAGE_PIN F2 IOSTANDARD LVCMOS33} [get_ports {led_out[3]}]
set_property -dict {PACKAGE_PIN E1 IOSTANDARD LVCMOS33} [get_ports {led_out[4]}]
set_property -dict {PACKAGE_PIN E2 IOSTANDARD LVCMOS33} [get_ports {led_out[5]}]
set_property -dict {PACKAGE_PIN E3 IOSTANDARD LVCMOS33} [get_ports {led_out[6]}]
set_property -dict {PACKAGE_PIN E5 IOSTANDARD LVCMOS33} [get_ports {led_out[7]}]
set_property -dict {PACKAGE_PIN E6 IOSTANDARD LVCMOS33} [get_ports {led_out[8]}]
set_property -dict {PACKAGE_PIN C3 IOSTANDARD LVCMOS33} [get_ports {led_out[9]}]
set_property -dict {PACKAGE_PIN B2 IOSTANDARD LVCMOS33} [get_ports {led_out[10]}]
set_property -dict {PACKAGE_PIN A2 IOSTANDARD LVCMOS33} [get_ports {led_out[11]}]
set_property -dict {PACKAGE_PIN B3 IOSTANDARD LVCMOS33} [get_ports {led_out[12]}]
set_property -dict {PACKAGE_PIN A3 IOSTANDARD LVCMOS33} [get_ports {led_out[13]}]
set_property -dict {PACKAGE_PIN B4 IOSTANDARD LVCMOS33} [get_ports {led_out[14]}]
set_property -dict {PACKAGE_PIN A4 IOSTANDARD LVCMOS33} [get_ports {led_out[15]}]

# North-PMOD[C]
# TXD Port TX0:J2_1,TX1:J2_2,TX2:J2_3,TX3:J2_4 [TOP Line]
set_property -dict {PACKAGE_PIN T6 IOSTANDARD LVCMOS33 SLEW FAST DRIVE 12} [get_ports {intf_ser_txd[0]}]
# RXD Port RX0:J2_30,RX1:J2_29,RX2:J2_28,RX3:J2_27 [Bottom Line]
set_property -dict {PACKAGE_PIN R7 IOSTANDARD LVCMOS33 PULLUP true} [get_ports {intf_ser_rxd[0]}]

# East-PMOD[D]
# TXD Port TX0:J2_10,TX1:J2_11,TX2:J2_12,TX3:J2_13 [TOP Line]
set_property -dict {PACKAGE_PIN R4 IOSTANDARD LVCMOS33 SLEW FAST DRIVE 12} [get_ports {intf_ser_txd[1]}]
# RXD Port RX0:J2_21,RX1:J2_20,RX2:J2_19,RX3:J2_18 [Bottom Line]
set_property -dict {PACKAGE_PIN L5 IOSTANDARD LVCMOS33 PULLUP true} [get_ports {intf_ser_rxd[1]}]

# South-PMOD[A]
# TXD Port TX0:J1_1,TX1:J1_2,TX2:J1_3,TX3:J1_4 [TOP Line]
set_property -dict {PACKAGE_PIN B13 IOSTANDARD LVCMOS33 SLEW FAST DRIVE 12} [get_ports {intf_ser_txd[2]}]
# RXD Port RX0:J1_30,RX1:J1_29,RX2:J1_28,RX3:J1_27 [Bottom Line]
set_property -dict {PACKAGE_PIN E12 IOSTANDARD LVCMOS33 PULLUP true} [get_ports {intf_ser_rxd[2]}]

# West-PMOD[B]
# TXD Port TX0:J1_10,TX1:J1_11,TX2:J1_12,TX3:J1_13 [TOP Line]
set_property -dict {PACKAGE_PIN B15 IOSTANDARD LVCMOS33 SLEW FAST DRIVE 12} [get_ports {intf_ser_txd[3]}]
# RXD Port RX0:J1_21,RX1:J1_20,RX2:J1_19,RX3:J1_18 [Bottom Line]
set_property -dict {PACKAGE_PIN B16 IOSTANDARD LVCMOS33 PULLUP true} [get_ports {intf_ser_rxd[3]}]

# Up- Unconnected FPGA Bank 14
# TXD Port TX0,TX1,TX2,TX3
set_property -dict {PACKAGE_PIN M17 IOSTANDARD LVCMOS33 SLEW FAST DRIVE 12} [get_ports {intf_ser_txd[4]}]
# RXD Port RX0,RX1,RX2,RX3
set_property -dict {PACKAGE_PIN P18 IOSTANDARD LVCMOS33 PULLUP true} [get_ports {intf_ser_rxd[4]}]

# Down- Unconnected FPGA Bank 14
# TXD Port TX0,TX1,TX2,TX3
set_property -dict {PACKAGE_PIN U15 IOSTANDARD LVCMOS33 SLEW FAST DRIVE 12} [get_ports {intf_ser_txd[5]}]
# RXD Port RX0,RX1,RX2,RX3
set_property -dict {PACKAGE_PIN V14 IOSTANDARD LVCMOS33 PULLUP true} [get_ports {intf_ser_rxd[5]}]

#Optimize the rxd (dont optimize as clk) for all serial inputs
set_property CLOCK_DEDICATED_ROUTE FALSE [get_nets intf_ser_rxd_IBUF[0]]
set_property CLOCK_DEDICATED_ROUTE FALSE [get_nets intf_ser_rxd_IBUF[1]]
set_property CLOCK_DEDICATED_ROUTE FALSE [get_nets intf_ser_rxd_IBUF[2]]
set_property CLOCK_DEDICATED_ROUTE FALSE [get_nets intf_ser_rxd_IBUF[3]]
set_property CLOCK_DEDICATED_ROUTE FALSE [get_nets intf_ser_rxd_IBUF[4]]
set_property CLOCK_DEDICATED_ROUTE FALSE [get_nets intf_ser_rxd_IBUF[5]]

#7 Segment Display 
# === Display 0 === (Sağda)
set_property -dict {PACKAGE_PIN D5 IOSTANDARD LVCMOS33} [get_ports {D0_AN[0]}]
set_property -dict {PACKAGE_PIN C4 IOSTANDARD LVCMOS33} [get_ports {D0_AN[1]}]
set_property -dict {PACKAGE_PIN C7 IOSTANDARD LVCMOS33} [get_ports {D0_AN[2]}]
set_property -dict {PACKAGE_PIN A8 IOSTANDARD LVCMOS33} [get_ports {D0_AN[3]}]
set_property -dict {PACKAGE_PIN D7 IOSTANDARD LVCMOS33} [get_ports {D0_SEG[0]}]
set_property -dict {PACKAGE_PIN C5 IOSTANDARD LVCMOS33} [get_ports {D0_SEG[1]}]
set_property -dict {PACKAGE_PIN A5 IOSTANDARD LVCMOS33} [get_ports {D0_SEG[2]}]
set_property -dict {PACKAGE_PIN B7 IOSTANDARD LVCMOS33} [get_ports {D0_SEG[3]}]
set_property -dict {PACKAGE_PIN A7 IOSTANDARD LVCMOS33} [get_ports {D0_SEG[4]}]
set_property -dict {PACKAGE_PIN D6 IOSTANDARD LVCMOS33} [get_ports {D0_SEG[5]}]
set_property -dict {PACKAGE_PIN B5 IOSTANDARD LVCMOS33} [get_ports {D0_SEG[6]}]
set_property -dict {PACKAGE_PIN A6 IOSTANDARD LVCMOS33} [get_ports {D0_SEG[7]}] 
# === Display 1 === (Solda)
set_property -dict {PACKAGE_PIN H3 IOSTANDARD LVCMOS33} [get_ports {D1_AN[0]}]
set_property -dict {PACKAGE_PIN J4 IOSTANDARD LVCMOS33} [get_ports {D1_AN[1]}]
set_property -dict {PACKAGE_PIN F3 IOSTANDARD LVCMOS33} [get_ports {D1_AN[2]}]
set_property -dict {PACKAGE_PIN E4 IOSTANDARD LVCMOS33} [get_ports {D1_AN[3]}]
set_property -dict {PACKAGE_PIN F4 IOSTANDARD LVCMOS33} [get_ports {D1_SEG[0]}]
set_property -dict {PACKAGE_PIN J3 IOSTANDARD LVCMOS33} [get_ports {D1_SEG[1]}]
set_property -dict {PACKAGE_PIN D2 IOSTANDARD LVCMOS33} [get_ports {D1_SEG[2]}]
set_property -dict {PACKAGE_PIN C2 IOSTANDARD LVCMOS33} [get_ports {D1_SEG[3]}]
set_property -dict {PACKAGE_PIN B1 IOSTANDARD LVCMOS33} [get_ports {D1_SEG[4]}]
set_property -dict {PACKAGE_PIN H4 IOSTANDARD LVCMOS33} [get_ports {D1_SEG[5]}]
set_property -dict {PACKAGE_PIN D1 IOSTANDARD LVCMOS33} [get_ports {D1_SEG[6]}]
set_property -dict {PACKAGE_PIN C1 IOSTANDARD LVCMOS33} [get_ports {D1_SEG[7]}] 

# UART
# set_property -dict {PACKAGE_PIN V12 IOSTANDARD LVCMOS33} [get_ports {rx}]
# set_property -dict {PACKAGE_PIN U11 IOSTANDARD LVCMOS33} [get_ports {tx}]

# Servomotor signals
#set_property -dict {PACKAGE_PIN M14 IOSTANDARD LVCMOS33} [get_ports {servo0}]
#set_property -dict {PACKAGE_PIN M16 IOSTANDARD LVCMOS33} [get_ports {servo1}]
#set_property -dict {PACKAGE_PIN L15 IOSTANDARD LVCMOS33} [get_ports {servo2}]
#set_property -dict {PACKAGE_PIN L16 IOSTANDARD LVCMOS33} [get_ports {servo3}]

#CFG SPI 
set_property CFGBVS VCCO [current_design]
set_property CONFIG_VOLTAGE 3.3 [current_design]
set_property CONFIG_MODE SPIx4 [current_design]
set_property BITSTREAM.CONFIG.CONFIGRATE 22 [current_design]
