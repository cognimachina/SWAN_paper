// PE-Router Interface (For connecting processing element with router of NoC) 
// Note: Make sure when increasing FifoSize if the count still fits 32 bit XBUS
module pe_router_interface #(
  parameter HW_nSIM = 0,                       // HW-FPGA/ASIC('1'), SIM/SYN('0')-default
  parameter PARAM_CLKGATE_EN = 1,
  parameter WIDTH_MAX_CCPB = 3,
  parameter PARAM_NUM_LANES = 7,                  // DUWSENL
  parameter PARAM_EXT_LANES = PARAM_NUM_LANES-1,
  parameter PARAM_PKT_SIZE = 44,                  // 4(X_Delta)+4(Y_Delta)+4(Z_Delta)+32(Payload)
  parameter CLOCK_FREQUENCY = 500000000,
  parameter PARAM_IFFIFO_ADDR_WIDTH = 3,                    
  parameter PARAM_ITFIFO_ADDR_WIDTH = 3,                    
  parameter PARAM_PFFIFO_ADDR_WIDTH = 3,                    
  parameter PARAM_PTFIFO_ADDR_WIDTH = 3,
  parameter PARAM_XYZ_SIZE = 4,                   // Bits_per_directions(x,y,z)
  parameter X_COORD = {PARAM_XYZ_SIZE{1'b0}},     // Default:X_COORD
  parameter Y_COORD = {PARAM_XYZ_SIZE{1'b0}},     // Default:Y_COORD
  parameter Z_COORD = {PARAM_XYZ_SIZE{1'b0}},     // Default:Z_COORD
  parameter IMEM_SIZE = 32*1024,                  // Must be pow of 2
  parameter DMEM_SIZE = 256*1024,                 // Must be pow of 2
  parameter IMEM_INITSRAM_BASESTR = "",
  parameter DMEM_INITSRAM_BASESTR = ""
)
(
  input rst_n,
  input clk,
  //
  input [PARAM_XYZ_SIZE*3-1:0] node_id_xyz_sw, //latched in top
  output [15:0] gpio_o_pin, //connected to LED(s)-lower 16
  //
  output reg [PARAM_EXT_LANES:0] clk_en_intf = {1'b1,{PARAM_EXT_LANES{1'b1}}}, //{CLK_FORCEENB_2FFSync,CLK_EN_Interface[PARAM_EXT_LANES-1:0]}
  output reg [WIDTH_MAX_CCPB-1:0] cc_per_bit = {WIDTH_MAX_CCPB{1'b1}}, //set from RV
  //PE connections with Router
  //Garbage FIFO/Deadlock signals to/from RV
  output reg ddlck_detect_en = 1'b0,
  output reg [2:0] ddlck_detect_msb_mux = 3'd0,
  output fifo_gbg_rd_en,
  input [PARAM_PKT_SIZE-1:0] fifo_gbg_rddata,
  input fifo_gbg_ready, //not_empty(1)
  //Merge Lane Error Flag to RV (1cc active only-latch it)
  input [PARAM_EXT_LANES-1:0] rxd_merge_err,
  //Inp/Out FIFO
  output reg [PARAM_PKT_SIZE-1:0] fifo_pf_wrdata= {PARAM_PKT_SIZE{1'b0}},
  output reg fifo_pf_wr_en = 1'b0, 
  input fifo_pf_ready,
  input [PARAM_PKT_SIZE-1:0] fifo_pt_rddata,
  output fifo_pt_rd_en,
  input fifo_pt_ready,
  //PE connections with RV(--Add later)
  //PE Router statistics
  input [(PARAM_PFFIFO_ADDR_WIDTH+1)-1:0] fifo_pf_count,
  input [((PARAM_IFFIFO_ADDR_WIDTH+1)*PARAM_EXT_LANES)-1:0] fifo_if_count,
  input [(PARAM_PTFIFO_ADDR_WIDTH+1)-1:0] fifo_pt_count,
  input [((PARAM_ITFIFO_ADDR_WIDTH+1)*PARAM_EXT_LANES)-1:0] fifo_it_count,
  input [(PARAM_ITFIFO_ADDR_WIDTH+1)-1:0] fifo_gbg_count,
  input router_stall
);
//--------------------------------------------------------------------------------------------------------------------------------------------
//
//RV Specific Addresses (Must be 4Byte/Word Aligned)
localparam RV_XBUS_BASEADDR = 32'h80040000; //Base Address
localparam OFFS_RD_ROUTERINPFIFO_STATUS = 32'h00001000; //Read input Fifo's of Router along with Local Fifo (ready Flag)
localparam OFFS_RD_PEINPFIFO_STATUS     = 32'h00002000; //Read PE Input Fifo's count & status (ready Flag)
localparam OFFS_RD_PEINPFIFO_DATA       = 32'h00003000; //Read PE Input Fifo's Data
localparam OFFS_WR_ROUTERINPFIFO_DATA   = 32'h00004000; //Write Local Output Fifo's Data 
localparam OFFS_WR_DELTAADDRPKT         = 32'h00005000; //Write to local register for delta_addr [Bit11:0]
localparam OFFS_WR_CLKENINTF            = 32'h00006000; //Write to local register for clock enable of interconnect [PARAM_EXT_LANES-1:0]
localparam OFFS_WR_CCPERBIT             = 32'h00007000; //Write to local register for cc_per_bit [WIDTH_MAX_CCPB-1:0]
localparam OFFS_RD_NODEID               = 32'h00008000; //Read Node ID(x,y,z)
localparam OFFS_WR_GBGCFG               = 32'h00009000; //Write to local register for garbagefifo/deadlock configurations
localparam OFFS_RD_GBGFIFO_STATUS       = 32'h0000A000; //Read Router Garbage Fifo's count & status (ready Flag)
localparam OFFS_RD_GBGFIFO_DATA0        = 32'h0000B000; //Read Router Garbage Fifo's Data [Delta Only]
localparam OFFS_RD_MERGEERRSTATUS       = 32'h0000C000; //Read Merge Error Status
//--------------------------------------------------------------------------------------------------------------------------------------------
wire [(PARAM_PFFIFO_ADDR_WIDTH+1)+((PARAM_IFFIFO_ADDR_WIDTH+1)*PARAM_EXT_LANES)-1:0] fifo_router_inp_cnt;
wire [(PARAM_PTFIFO_ADDR_WIDTH+1)+((PARAM_ITFIFO_ADDR_WIDTH+1)*PARAM_EXT_LANES)-1:0] fifo_router_out_cnt;
//--------------------------------------------------------------------------------------------------------------------------------------------
//RV Connections
wire [31:0] xbus_adr_o;
wire [31:0] xbus_dat_o;
wire xbus_we_o;
wire xbus_stb_o;
wire xbus_cyc_o;
reg [31:0] xbus_dat_i = 32'd0;
reg xbus_ack_i = 1'b0;
reg xbus_err_i = 1'b0;
//
wire mtime_irq_i = 1'b0;
wire msw_irq_i = 1'b0;
wire mext_irq_i;
//
reg [31:0] mux_xbus_out;
wire sel_rd_routerfifostat,sel_rd_pefifostat,sel_rd_pefifodata,sel_wr_routerfifodata,sel_wr_deltaaddr,sel_wr_clkenintf,sel_wr_ccperbit,sel_rd_nodeid,sel_wr_gbgcfg,sel_rd_gbgfifostat,sel_rd_gbgfifodata0,sel_rd_mergeerrstat;
//
wire [47:0] gpio_o; //unconnected-Not External
reg [63:0] gpio_i = 64'd0;
//--
wire [2:0] xbus_tag_o;
wire [3:0] xbus_sel_o;
//
wire [PARAM_EXT_LANES:0] clk_enintf_bits;
wire [WIDTH_MAX_CCPB-1:0] ccperbit_bits;
wire [11:0] delta_addr_bits;
reg [11:0] delta_addr_reg = 12'h888; //invalid at start
//
reg gbg_rd_en_force = 1'b0;
wire ddlck_detect_en_bits;
wire [2:0] ddlck_detect_msb_mux_bits;
wire gbg_rd_en_force_bits;
//
wire [PARAM_XYZ_SIZE*3-1:0] node_id_xyz;
//
reg [PARAM_EXT_LANES-1:0] rxd_merge_err_latch = {PARAM_EXT_LANES{1'b0}};
//
reg [32-3*PARAM_XYZ_SIZE-1:0] rv_pktinjection_delay = 0; //-------------TEMP(for Throughput SIM-Removed by Synth)-----------
//--------------------------------------------------------------------------------------------------------------------------------------------
//Node ID
generate 
  if(HW_nSIM) begin
    assign node_id_xyz = node_id_xyz_sw;
  end
  else begin
    assign node_id_xyz = {X_COORD[PARAM_XYZ_SIZE-1:0], Y_COORD[PARAM_XYZ_SIZE-1:0], Z_COORD[PARAM_XYZ_SIZE-1:0]}; //X[11:8],//Y[7:4],//Z[3:0]
  end
endgenerate
//
//--------------------------------------------------------------------------------------------------------------------------------------------
//XBUS Interconnect processing 

// Address Matching
assign sel_rd_routerfifostat  = ((xbus_adr_o & 32'hFFFFF000)==(RV_XBUS_BASEADDR+OFFS_RD_ROUTERINPFIFO_STATUS)); 
assign sel_rd_pefifostat      = ((xbus_adr_o & 32'hFFFFF000)==(RV_XBUS_BASEADDR+OFFS_RD_PEINPFIFO_STATUS)); 
assign sel_rd_pefifodata      = ((xbus_adr_o & 32'hFFFFF000)==(RV_XBUS_BASEADDR+OFFS_RD_PEINPFIFO_DATA));
assign sel_wr_routerfifodata  = ((xbus_adr_o & 32'hFFFFF000)==(RV_XBUS_BASEADDR+OFFS_WR_ROUTERINPFIFO_DATA));
assign sel_wr_deltaaddr       = ((xbus_adr_o & 32'hFFFFF000)==(RV_XBUS_BASEADDR+OFFS_WR_DELTAADDRPKT));
assign sel_wr_clkenintf       = ((xbus_adr_o & 32'hFFFFF000)==(RV_XBUS_BASEADDR+OFFS_WR_CLKENINTF));
assign sel_wr_ccperbit        = ((xbus_adr_o & 32'hFFFFF000)==(RV_XBUS_BASEADDR+OFFS_WR_CCPERBIT));
assign sel_rd_nodeid          = ((xbus_adr_o & 32'hFFFFF000)==(RV_XBUS_BASEADDR+OFFS_RD_NODEID));
assign sel_wr_gbgcfg          = ((xbus_adr_o & 32'hFFFFF000)==(RV_XBUS_BASEADDR+OFFS_WR_GBGCFG));
assign sel_rd_gbgfifostat     = ((xbus_adr_o & 32'hFFFFF000)==(RV_XBUS_BASEADDR+OFFS_RD_GBGFIFO_STATUS));
assign sel_rd_gbgfifodata0    = ((xbus_adr_o & 32'hFFFFF000)==(RV_XBUS_BASEADDR+OFFS_RD_GBGFIFO_DATA0));
assign sel_rd_mergeerrstat    = ((xbus_adr_o & 32'hFFFFF000)==(RV_XBUS_BASEADDR+OFFS_RD_MERGEERRSTATUS));
//
assign delta_addr_bits = xbus_dat_o[11:0];
assign clk_enintf_bits = xbus_dat_o[PARAM_EXT_LANES:0];
assign ccperbit_bits = xbus_dat_o[WIDTH_MAX_CCPB-1:0];
//
assign ddlck_detect_en_bits = xbus_dat_o[31];
assign gbg_rd_en_force_bits = xbus_dat_o[30];
assign ddlck_detect_msb_mux_bits = xbus_dat_o[2:0];
//

//Data to XBUS (read Transaction)
always@(posedge clk or negedge rst_n) begin
  if(~rst_n) begin
    xbus_dat_i <= 32'd0;  
  end
  else if(xbus_cyc_o && xbus_stb_o && (~xbus_we_o) && (sel_rd_routerfifostat || sel_rd_pefifostat || sel_rd_pefifodata || sel_rd_nodeid || sel_rd_gbgfifostat || sel_rd_gbgfifodata0 || sel_rd_mergeerrstat))begin
    xbus_dat_i <= mux_xbus_out;
  end
end

//
assign fifo_router_inp_cnt = {fifo_if_count, fifo_pf_count}; //monitor router input fifo(s)
assign fifo_router_out_cnt = {fifo_it_count, fifo_pt_count}; //monitor router output fifo(s)

//Data to XBUS (MUX)
always@(*) begin
  if(sel_rd_routerfifostat) begin //Router Status Read (Inp Fifo's)
    mux_xbus_out = {~(fifo_pf_ready),2'd0,router_stall,fifo_router_inp_cnt[27:0]}; //read lower 28 if exceed dim
  end
  else if(sel_rd_pefifostat) begin //PE Input Fifo Status Read
    mux_xbus_out = {~(fifo_pt_ready),3'd0,fifo_router_out_cnt[27:0]}; //read lower 28 if exceed dim
  end
  else if(sel_rd_pefifodata) begin //PE Data Output
    mux_xbus_out = fifo_pt_rddata[31:0]; //Discard zero addr_delta_bits
  end
  else if(sel_rd_nodeid) begin //Node ID (X,Y,Z)
    mux_xbus_out = {rv_pktinjection_delay,node_id_xyz};
  end
  else if(sel_rd_gbgfifostat) begin
    mux_xbus_out = {~(fifo_gbg_ready),27'd0,fifo_gbg_count[3:0]}; //
  end
  else if(sel_rd_gbgfifodata0) begin //PE Data Output
    mux_xbus_out = {{(32-12){1'b0}},fifo_gbg_rddata[PARAM_PKT_SIZE-1 -: 12]}; //Read addr_delta_bits (Lower 32 bits discarded-register for later use)
  end
  else if(sel_rd_mergeerrstat) begin
    mux_xbus_out = {{(32-PARAM_EXT_LANES){1'b0}},rxd_merge_err_latch}; //Read serial lane merge error
  end
  else begin
    mux_xbus_out = 32'd0;
  end
end

//Acknowledge XBUS Requests (Only for NOC Related signals)-Modify to connect multiple peripherals
always@(posedge clk or negedge rst_n) begin
  if(~rst_n) begin
    xbus_ack_i <= 1'b0;
  end
  else if(xbus_cyc_o && xbus_stb_o && (sel_rd_routerfifostat || sel_rd_pefifostat || sel_rd_pefifodata || sel_wr_routerfifodata || sel_wr_deltaaddr || sel_wr_clkenintf || sel_wr_ccperbit || sel_rd_nodeid || sel_wr_gbgcfg || sel_rd_gbgfifostat || sel_rd_gbgfifodata0 || sel_rd_mergeerrstat)) begin
    xbus_ack_i <= 1'b1;
  end
	else if((~xbus_cyc_o) && xbus_ack_i) begin //cover delay in CYC going low from RV
		xbus_ack_i <= 1'b0;
  end
end

//--------------------------------------------------------------------------------------------------------------------------------------------

//Write Delta Addr (DeltaX,DeltaY,DeltaZ) for packet
always@(posedge clk or negedge rst_n) begin
  if(~rst_n) begin
    delta_addr_reg <= 12'h888; 
  end
  else if(xbus_cyc_o && xbus_stb_o && xbus_we_o && sel_wr_deltaaddr) begin
    delta_addr_reg <= delta_addr_bits; 
  end
end

//Write CLK Enable for interconnect
always@(posedge clk or negedge rst_n) begin
  if(~rst_n) begin
    clk_en_intf <= {1'b1,{PARAM_EXT_LANES{1'b1}}}; //active by default {2FF_SYNC,{Down, Up, West, South, East, North}}
  end
  else if(xbus_cyc_o && xbus_stb_o && xbus_we_o && sel_wr_clkenintf) begin
    clk_en_intf <= clk_enintf_bits; 
  end
end

//Write cc_per_bit for interconnect
always@(posedge clk or negedge rst_n) begin
  if(~rst_n) begin
    cc_per_bit <= {WIDTH_MAX_CCPB{1'b1}}; //lowest by default
  end
  else if(xbus_cyc_o && xbus_stb_o && xbus_we_o && sel_wr_ccperbit) begin
    cc_per_bit <= ccperbit_bits;
  end
end

//Write ddlck_detect_en, ddlck_detect_msb_mux for router
always@(posedge clk or negedge rst_n) begin
  if(~rst_n) begin
    ddlck_detect_en <= 1'b0;        //Off by default
    gbg_rd_en_force <= 1'b0;        //Off by default
    ddlck_detect_msb_mux <= 3'd0;   //Largest counter width by default
  end
  else if(xbus_cyc_o && xbus_stb_o && xbus_we_o && sel_wr_gbgcfg) begin
    ddlck_detect_en <= ddlck_detect_en_bits;
    gbg_rd_en_force <= gbg_rd_en_force_bits;
    ddlck_detect_msb_mux <= ddlck_detect_msb_mux_bits;
  end
end

//--------------------------------------------------------------------------------------------------------------------------------------------
//Latch merge error (sticky)
always@(posedge clk or negedge rst_n) begin
  if(~rst_n) begin
    rxd_merge_err_latch <= {PARAM_EXT_LANES{1'b0}};
  end
  else begin
    rxd_merge_err_latch <= rxd_merge_err_latch | rxd_merge_err;
  end
end
//--------------------------------------------------------------------------------------------------------------------------------------------

//Data/Enable to Router
always@(posedge clk or negedge rst_n) begin
  if(~rst_n) begin
    fifo_pf_wrdata <= {PARAM_PKT_SIZE{1'b0}};
    fifo_pf_wr_en <= 1'b0; 
  end
  else if(fifo_pf_ready && xbus_cyc_o && xbus_stb_o && xbus_we_o && sel_wr_routerfifodata) begin
    fifo_pf_wrdata <= {delta_addr_reg, xbus_dat_o}; //44 bit packet {12-BitDeltaXYZfromRV,32-BitPayload}
    fifo_pf_wr_en <= 1'b1; 
  end
  else begin //clear on successful write to router
    fifo_pf_wr_en <= 1'b0; 
  end
end

//--------------------------------------------------------------------------------------------------------------------------------------------
//PE Input Fifo Read Enable
assign fifo_pt_rd_en = (xbus_cyc_o && xbus_stb_o && (~xbus_we_o) && sel_rd_pefifodata && fifo_pt_ready);
//
//interrupt on FIFO_to_PE Not Empty(Ready) (RV WakeUp)
assign mext_irq_i = fifo_pt_ready; 
//
//Garbage FIFO Read Enable
assign fifo_gbg_rd_en = ( (xbus_cyc_o && xbus_stb_o && (~xbus_we_o) && sel_rd_gbgfifodata0) || gbg_rd_en_force ) && fifo_gbg_ready; //either per packet read or force (drop packets)
//
//--------------------------------------------------------------------------------------------------------------------------------------------
//PE Instantiate (RV,MEM,ACCEL)
pe_top #(
	.CLOCK_FREQUENCY(CLOCK_FREQUENCY),
	.PARAM_CLKGATE_EN(PARAM_CLKGATE_EN),
  .IMEM_SIZE(IMEM_SIZE),
	.DMEM_SIZE(DMEM_SIZE),
	.IMEM_INITSRAM_BASESTR(IMEM_INITSRAM_BASESTR),
	.DMEM_INITSRAM_BASESTR(DMEM_INITSRAM_BASESTR)
) inst_pe
(
	.rstn_i(rst_n),
  .clk_i(clk),
	.gpio_o({gpio_o,gpio_o_pin}),
	.gpio_i(gpio_i),
	.xbus_adr_o(xbus_adr_o),
	.xbus_dat_o(xbus_dat_o),
	.xbus_tag_o(xbus_tag_o),
	.xbus_we_o(xbus_we_o),
	.xbus_sel_o(xbus_sel_o),
	.xbus_stb_o(xbus_stb_o),
	.xbus_cyc_o(xbus_cyc_o),
	.xbus_dat_i(xbus_dat_i),
	.xbus_ack_i(xbus_ack_i),
	.xbus_err_i(xbus_err_i),
	.mtime_irq_i(mtime_irq_i),
	.msw_irq_i(msw_irq_i),
	.mext_irq_i(mext_irq_i)
);

//--------------------------------------------------------------------------------------------------------------------------------------------

endmodule