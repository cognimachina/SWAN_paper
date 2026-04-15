//Top module for SparkRV FPGA usage (Extend Further)
//Target FPGA: Boolean board (Spartan 7)
module sparkrv_fpga_top #(
  parameter CLK_FREQ_HZ           = 100000000,
  parameter NUM_SER_LANES         = 4,                                                      
  parameter PARAM_NUM_LANES       = 7,                                                      // DUWSENL
  parameter PARAM_EXT_LANES       = PARAM_NUM_LANES-1,                                      // DUWSEN
  parameter PARAM_XYZ_SIZE        = 4,
  parameter IMEM_SIZE             = 32*1024,   			                                        // 256 KBit = 32 KByte //Must be a power of 2
  parameter DMEM_SIZE             = 256*1024,  			                                        // 2048 MBit = 256 KByte (1Kbyte for Linker) //Must be a power of 2
  parameter IMEM_INITSRAM_BASESTR = "sparkrv_imem.mem",
  parameter DMEM_INITSRAM_BASESTR = "sparkrv_dmem.mem"
)
(
  input clk_i,
  //
  input  [PARAM_EXT_LANES*NUM_SER_LANES-1:0] intf_ser_rxd,  //DUWSEN
  output [PARAM_EXT_LANES*NUM_SER_LANES-1:0] intf_ser_txd,  //DUWSEN 
  //
  input  [PARAM_XYZ_SIZE*3-1:0] node_id_xyz_sw,
  output [15:0] led_out,
  //
  input  [1:0] page_sel7seg_sw,
  output [3:0] D0_AN,
  output [7:0] D0_SEG,
  output [3:0] D1_AN,
  output [7:0] D1_SEG
);

//--------------------------------------------------------------------------------------------------------------------------------------------
//
localparam PARAM_CLKGATE_EN = 0;                  //Clock Gating [OFF] for FPGA
localparam PARAM_CLKINTF_OFF_EN = 0;              //Clock always goes to all interconnects
localparam PARAM_PKT_SIZE = 44;
localparam PARAM_IFFIFO_ADDR_WIDTH = 3;                    
localparam PARAM_ITFIFO_ADDR_WIDTH = 3;                    
localparam PARAM_PFFIFO_ADDR_WIDTH = 3;                    
localparam PARAM_PTFIFO_ADDR_WIDTH = 3;                    
localparam PARAM_IFFIFO_DEPTH = 5;                         
localparam PARAM_ITFIFO_DEPTH = 4;                         
localparam PARAM_PFFIFO_DEPTH = 5;                         
localparam PARAM_PTFIFO_DEPTH = 4;
localparam PARAM_XYZ_DELTASIZE = 4;
localparam PARAM_DYNAMIC_EN = 1;
localparam WIDTH_MAX_CCPB = 3;
localparam PARAM_SERPAYLOAD_FULL = 32'hAAAAAAAA;
localparam PARAM_SERPAYLOAD_EMPTY = 32'h55555555;
//
//--------------------------------------------------------------------------------------------------------------------------------------------
//
wire rst_n;
//
wire [PARAM_EXT_LANES:0] clk_en_intf; //{1'b1,PARAM_EXT_LANES{1'b1}}
wire [WIDTH_MAX_CCPB-1:0] cc_per_bit;
wire [PARAM_PKT_SIZE-1:0] fifo_pf_wrdata;
wire fifo_pf_wr_en; 
wire fifo_pf_ready;
wire [PARAM_PKT_SIZE-1:0] fifo_pt_rddata;
wire fifo_pt_rd_en;
wire fifo_pt_ready;
wire [(PARAM_PFFIFO_ADDR_WIDTH+1)-1:0] fifo_pf_count;
wire [((PARAM_IFFIFO_ADDR_WIDTH+1)*PARAM_EXT_LANES)-1:0] fifo_if_count;
wire [(PARAM_PTFIFO_ADDR_WIDTH+1)-1:0] fifo_pt_count;
wire [((PARAM_ITFIFO_ADDR_WIDTH+1)*PARAM_EXT_LANES)-1:0] fifo_it_count;
//
wire ddlck_detect_en;
wire [2:0] ddlck_detect_msb_mux;
wire fifo_gbg_rd_en;
wire [PARAM_PKT_SIZE-1:0] fifo_gbg_rddata;
wire fifo_gbg_ready;
wire [(PARAM_ITFIFO_ADDR_WIDTH+1)-1:0] fifo_gbg_count;
//
wire [PARAM_EXT_LANES-1:0] rxd_merge_err;
wire stall_router;
//Latching Node ID from wires
reg [PARAM_XYZ_SIZE*3-1:0] node_id_ff1 = {PARAM_XYZ_SIZE*3{1'b0}};
reg [PARAM_XYZ_SIZE*3-1:0] node_id_ff2 = {PARAM_XYZ_SIZE*3{1'b0}};
reg latched = 0;
reg [PARAM_XYZ_SIZE*3-1:0] node_id_xyz_latched = {PARAM_XYZ_SIZE*3{1'b0}};
//
//
wire [15:0] led_out_pe;
//--------------------------------------------------------------------------------------------------------------------------------------------

//Reset generator - specified CC
rst_gen #(
  .CC_ACTIVE(100)
) rst_clk (
  .clk(clk_i),
  .rst(),
  .rst_n(rst_n) //active low
);

//Router instance
router_top #(
  .PARAM_CLKGATE_EN(PARAM_CLKGATE_EN),
  .PARAM_CLKINTF_OFF_EN(PARAM_CLKINTF_OFF_EN),
  .PARAM_NUM_LANES(PARAM_NUM_LANES),
  .PARAM_EXT_LANES(PARAM_EXT_LANES),
  .PARAM_PKT_SIZE(PARAM_PKT_SIZE),
  .PARAM_IFFIFO_ADDR_WIDTH(PARAM_IFFIFO_ADDR_WIDTH),
  .PARAM_ITFIFO_ADDR_WIDTH(PARAM_ITFIFO_ADDR_WIDTH),
  .PARAM_PFFIFO_ADDR_WIDTH(PARAM_PFFIFO_ADDR_WIDTH),
  .PARAM_PTFIFO_ADDR_WIDTH(PARAM_PTFIFO_ADDR_WIDTH),
  .PARAM_IFFIFO_DEPTH(PARAM_IFFIFO_DEPTH),
  .PARAM_ITFIFO_DEPTH(PARAM_ITFIFO_DEPTH),
  .PARAM_PFFIFO_DEPTH(PARAM_PFFIFO_DEPTH),
  .PARAM_PTFIFO_DEPTH(PARAM_PTFIFO_DEPTH),
  .PARAM_XYZ_SIZE(PARAM_XYZ_SIZE),
  .PARAM_XYZ_DELTASIZE(PARAM_XYZ_DELTASIZE),
  .PARAM_VALID_ROUTE({PARAM_NUM_LANES{1'b1}}),// All ROUTES Allowed--DUWSENL
  .PARAM_DYNAMIC_EN(PARAM_DYNAMIC_EN),
  .X_COORD(),//unused
  .Y_COORD(),
  .Z_COORD(),
  .WIDTH_MAX_CCPB(WIDTH_MAX_CCPB),
  .NUM_SER_LANES(NUM_SER_LANES),
  .PARAM_SERPAYLOAD_FULL(PARAM_SERPAYLOAD_FULL),
  .PARAM_SERPAYLOAD_EMPTY(PARAM_SERPAYLOAD_EMPTY)
) u_router_top (
  .rst_n(rst_n),
  .clk(clk_i),
  .clk_en_intf(clk_en_intf),  //all interconnects clock ON at power up(reset)
  .cc_per_bit(cc_per_bit),    //set from RV (Default(Power up/reset): 7)
  .ddlck_detect_en(ddlck_detect_en),
  .ddlck_detect_msb_mux(ddlck_detect_msb_mux),
  .fifo_gbg_rd_en(fifo_gbg_rd_en),
  .fifo_gbg_rddata(fifo_gbg_rddata),
  .fifo_gbg_ready(fifo_gbg_ready),
  .rxd_merge_err(rxd_merge_err),
  .intf_ser_rxd(intf_ser_rxd),
  .intf_ser_txd(intf_ser_txd),
  .fifo_pf_wrdata(fifo_pf_wrdata),
  .fifo_pf_wr_en(fifo_pf_wr_en),
  .fifo_pf_ready(fifo_pf_ready),
  .fifo_pt_rddata(fifo_pt_rddata),
  .fifo_pt_rd_en(fifo_pt_rd_en),
  .fifo_pt_ready(fifo_pt_ready),
  .fifo_pf_count(fifo_pf_count),
  .fifo_if_count(fifo_if_count),
  .fifo_pt_count(fifo_pt_count),
  .fifo_it_count(fifo_it_count),
  .fifo_gbg_count(fifo_gbg_count),
  .stall_router(stall_router)
);
        
//-----PE(RV+MEM+ACCEL) interface with Router
pe_router_interface #(
  .HW_nSIM(1'b1),
  .PARAM_CLKGATE_EN(PARAM_CLKGATE_EN),
  .WIDTH_MAX_CCPB(WIDTH_MAX_CCPB),
  .PARAM_NUM_LANES(PARAM_NUM_LANES),
  .PARAM_EXT_LANES(PARAM_EXT_LANES),
  .PARAM_PKT_SIZE(PARAM_PKT_SIZE),   //4(X_Delta)+4(Y_Delta)+4(Z_Delta)+32(Payload)
  .CLOCK_FREQUENCY(CLK_FREQ_HZ),
  .PARAM_IFFIFO_ADDR_WIDTH(PARAM_IFFIFO_ADDR_WIDTH),
  .PARAM_ITFIFO_ADDR_WIDTH(PARAM_ITFIFO_ADDR_WIDTH),
  .PARAM_PFFIFO_ADDR_WIDTH(PARAM_PFFIFO_ADDR_WIDTH),
  .PARAM_PTFIFO_ADDR_WIDTH(PARAM_PTFIFO_ADDR_WIDTH),
  .PARAM_XYZ_SIZE(PARAM_XYZ_SIZE),
  .X_COORD(),
  .Y_COORD(),
  .Z_COORD(),
  .IMEM_SIZE(IMEM_SIZE),
  .DMEM_SIZE(DMEM_SIZE),
  .IMEM_INITSRAM_BASESTR(IMEM_INITSRAM_BASESTR),
  .DMEM_INITSRAM_BASESTR(DMEM_INITSRAM_BASESTR)
) u_pe_top
(
  .rst_n(rst_n),
  .clk(clk_i),
  .node_id_xyz_sw(node_id_xyz_latched),
  .gpio_o_pin(led_out_pe),
  .clk_en_intf(clk_en_intf),
  .cc_per_bit(cc_per_bit),
  .ddlck_detect_en(ddlck_detect_en),
  .ddlck_detect_msb_mux(ddlck_detect_msb_mux),
  .fifo_gbg_rd_en(fifo_gbg_rd_en),
  .fifo_gbg_rddata(fifo_gbg_rddata),
  .fifo_gbg_ready(fifo_gbg_ready),
  .rxd_merge_err(rxd_merge_err),
  .fifo_pf_wrdata(fifo_pf_wrdata),
  .fifo_pf_wr_en(fifo_pf_wr_en),
  .fifo_pf_ready(fifo_pf_ready),
  .fifo_pt_rddata(fifo_pt_rddata),
  .fifo_pt_rd_en(fifo_pt_rd_en),
  .fifo_pt_ready(fifo_pt_ready),
  .fifo_pf_count(fifo_pf_count),
  .fifo_if_count(fifo_if_count),
  .fifo_pt_count(fifo_pt_count),
  .fifo_it_count(fifo_it_count),
  .fifo_gbg_count(fifo_gbg_count),
  .router_stall(stall_router)
);
//

//--------------------------------------------------------------------------------------------------------------------------------------------

//Latch Address Node
always@(posedge clk_i) begin
	node_id_ff1 <= node_id_xyz_sw;
  node_id_ff2 <= node_id_ff1;
end

//Latch Address Node
always@(posedge clk_i or negedge rst_n) begin
	if(!rst_n) begin
    node_id_xyz_latched <= {PARAM_XYZ_SIZE*3{1'b0}};
    latched <= 1'b0;
  end
  else if(!latched) begin
    node_id_xyz_latched <= node_id_ff2;
    latched <= 1'b1;
  end
end

//--------------------------------------------------------------------------------------------------------------------------------------------
reg [PARAM_EXT_LANES-1:0] rxd_merge_err_latch = {PARAM_EXT_LANES{1'b0}};
reg deadlock_sticky = 1'b0;
reg [31:0] insert_counter = 32'd0;
reg [31:0] receive_counter = 32'd0;
reg [31:0] gbg_counter = 32'd0;

//Latch merge error (sticky)
always@(posedge clk_i or negedge rst_n) begin
  if(~rst_n) begin
    rxd_merge_err_latch <= {PARAM_EXT_LANES{1'b0}};
  end
  else begin
    rxd_merge_err_latch <= rxd_merge_err_latch | rxd_merge_err;
  end
end

//
always@(posedge clk_i or negedge rst_n) begin
  if(~rst_n) begin
    deadlock_sticky <= 1'b0;
    gbg_counter <= 32'd0;
  end
  else if(fifo_gbg_rd_en) begin //non-empty fifo
    deadlock_sticky <= 1'b1;
    gbg_counter <= gbg_counter + 32'd1;
  end
end

//
always@(posedge clk_i or negedge rst_n) begin
  if(~rst_n) begin
    insert_counter <= 32'd0;
  end
  else if(fifo_pf_wr_en) begin
    insert_counter <= insert_counter + 32'd1;
  end
end

//
always@(posedge clk_i or negedge rst_n) begin
  if(~rst_n) begin
    receive_counter <= 32'd0;
  end
  else if(fifo_pt_rd_en) begin
    receive_counter <= receive_counter + 32'd1;
  end
end

//--------------------------------------------------------------------------------------------------------------------------------------------

//LED For error reporting [5 connected to RV, 11 from here]
wire [10:0] led_out_top;

assign led_out = {led_out_top, led_out_pe[4:0]};
assign led_out_top = {stall_router,deadlock_sticky,1'b0,1'b0,rxd_merge_err_latch[3:0],cc_per_bit};
//--------------------------------------------------------------------------------------------------------------------------------------------

//Seven Segment Display 64bit Version
seven_seg_decoder seg7
(
  .rst_n(rst_n),
  .clk(clk_i),
  .inp_128bit({32'hFFFFFFFF,gbg_counter,receive_counter,insert_counter}),
  .page_sel_sw(page_sel7seg_sw), //sel page index 0 to 3
  .D0_AN(D0_AN),
  .D0_SEG(D0_SEG),
  .D1_AN(D1_AN),
  .D1_SEG(D1_SEG)
);
//--------------------------------------------------------------------------------------------------------------------------------------------

endmodule