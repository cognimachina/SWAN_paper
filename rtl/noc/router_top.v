// Router Top Module: Interfacing with Processing Element (PE)
// External Serial Interface (6): 0(North), 1(EAST), 2(South), 3(West), 4(Up), 5(Down) [ClockWise]

module router_top #(
  parameter PARAM_CLKGATE_EN = 1,                           // Clock gating
  parameter PARAM_CLKINTF_OFF_EN = 1,                       // Turn off clock for unused interconnect - option
  parameter PARAM_NUM_LANES = 7,                            // Routing Directions: DUWSENL
  parameter PARAM_EXT_LANES = PARAM_NUM_LANES-1,            // External Connections: DUWSEN
  parameter PARAM_PKT_SIZE = 44,                            // 4(X_Delta)+4(Y_Delta)+4(Z_Delta)+32(Payload)
  parameter PARAM_IFFIFO_ADDR_WIDTH = 3,                    // Max.Addressable location of Fifo(s) from Interconnect-Input 2^(PARAM_IFFIFO_ADDR_WIDTH)
  parameter PARAM_ITFIFO_ADDR_WIDTH = 3,                    // Max.Addressable location of Fifo(s) to Interconnect-Output 2^(PARAM_ITFIFO_ADDR_WIDTH)
  parameter PARAM_PFFIFO_ADDR_WIDTH = 3,                    // Max.Addressable location of Fifo from PE(Local)-Input 2^(PARAM_PFFIFO_ADDR_WIDTH)
  parameter PARAM_PTFIFO_ADDR_WIDTH = 3,                    // Max.Addressable location of Fifo to PE(Local)-Output fifo 2^(PARAM_PTFIFO_ADDR_WIDTH)
  parameter PARAM_IFFIFO_DEPTH = 5,                         // Size of Fifo from interconnect-Input   
  parameter PARAM_ITFIFO_DEPTH = 4,                         // Size of Fifo to interconnect-Output     
  parameter PARAM_PFFIFO_DEPTH = 5,                         // Size of Fifo from PE(Local)-Input     
  parameter PARAM_PTFIFO_DEPTH = 4,                         // Size of Fifo to PE(Local)-Output     
  parameter PARAM_XYZ_SIZE = 4,                             // Same as Delta
  parameter PARAM_XYZ_DELTASIZE = 4,                        // 4 bits per directions
  parameter PARAM_VALID_ROUTE = {PARAM_NUM_LANES{1'b1}},    // All directions are valid
  parameter PARAM_DYNAMIC_EN = 1,
  parameter X_COORD = {PARAM_XYZ_SIZE{1'b0}},               // Default:X_COORD [Not Used-Relative Routing]
  parameter Y_COORD = {PARAM_XYZ_SIZE{1'b0}},               // Default:Y_COORD [Not Used-Relative Routing]
  parameter Z_COORD = {PARAM_XYZ_SIZE{1'b0}},               // Default:Z_COORD [Not Used-Relative Routing]
  parameter WIDTH_MAX_CCPB = 3,                             // Support: cc_per-bit 
  parameter NUM_SER_LANES = 4,                              // Number of UART Lanes
  parameter PARAM_SERPAYLOAD_FULL = 32'hAAAAAAAA,           // Payload(Format) for Full_Flag packet
  parameter PARAM_SERPAYLOAD_EMPTY = 32'h55555555           // Payload(Format) for Empty_Flag packet
)
(
  input rst_n,
  input clk,
  //Control clock from RV for interconnect never used (0:Off, 1:On)
  input [PARAM_EXT_LANES:0] clk_en_intf,
  //Programmable from RV [1(sync),3-7(async)]
  input [WIDTH_MAX_CCPB-1:0] cc_per_bit,
  //Garbage FIFO/Deadlock signals to/from RV
  input ddlck_detect_en,
  input [2:0] ddlck_detect_msb_mux,
  input fifo_gbg_rd_en,
  output [PARAM_PKT_SIZE-1:0] fifo_gbg_rddata,
  output fifo_gbg_ready,
  //Merge Lane Error Flag to RV (1cc active only-latch in RV)
  output [PARAM_EXT_LANES-1:0] rxd_merge_err,
  //External-Connections (DUWSEN)
  input [PARAM_EXT_LANES*NUM_SER_LANES-1:0] intf_ser_rxd,     //Down,Up,West,South,East,North
  output [PARAM_EXT_LANES*NUM_SER_LANES-1:0] intf_ser_txd,    //Down,Up,West,South,East,North
  //Local(PE) connections (from/to)
  input [PARAM_PKT_SIZE-1:0] fifo_pf_wrdata,
  input fifo_pf_wr_en,
  output fifo_pf_ready,
  output [PARAM_PKT_SIZE-1:0] fifo_pt_rddata,
  input  fifo_pt_rd_en,
  output fifo_pt_ready,
  //For monitoring by PE (Router Signals)
  output [(PARAM_PFFIFO_ADDR_WIDTH+1)-1:0] fifo_pf_count,
  output [((PARAM_IFFIFO_ADDR_WIDTH+1)*PARAM_EXT_LANES)-1:0] fifo_if_count,
  output [(PARAM_PTFIFO_ADDR_WIDTH+1)-1:0] fifo_pt_count,
  output [((PARAM_ITFIFO_ADDR_WIDTH+1)*PARAM_EXT_LANES)-1:0] fifo_it_count,
  output [(PARAM_ITFIFO_ADDR_WIDTH+1)-1:0] fifo_gbg_count,
  output stall_router
);
//--------------------------------------------------------------------------------------------------------------------------------------------

localparam local  = 3'd0;
localparam north  = 3'd1; //ClockWise
localparam east   = 3'd2;
localparam south  = 3'd3;
localparam west   = 3'd4;
localparam up     = 3'd5;
localparam down   = 3'd6;

//--------------------------------------------------------------------------------------------------------------------------------------------
//Input Connections to Router Logic
wire [PARAM_EXT_LANES*PARAM_PKT_SIZE-1:0] fifo_if_wrdata;
wire [PARAM_EXT_LANES-1:0] fifo_if_wr_en;
wire [PARAM_EXT_LANES-1:0] fifo_if_ready;
//Output Connections from Router Logic
wire [PARAM_EXT_LANES*PARAM_PKT_SIZE-1:0] fifo_it_rddata;
wire [PARAM_EXT_LANES-1:0] fifo_it_rd_en;
wire [PARAM_EXT_LANES-1:0] fifo_it_ready;
//--------------------------------------------------------------------------------------------------------------------------------------------

//InterfaceConnection (Par2Ser) for each Routing Direction (except Local)
genvar i;

generate
  for( i = 0; i < PARAM_EXT_LANES; i = i + 1 ) begin: intf_par2ser
    
    //All directions (skip LOCAL as already handled in Router)
    if( PARAM_VALID_ROUTE[i+1] ) begin: gen_valid
      
      wire rxd_mrg_err;
      //
      assign rxd_merge_err[i] = rxd_mrg_err;

      //Parallel-2-Serial Converter
      router_par2serconv #(
        .PARAM_CLKGATE_EN(PARAM_CLKGATE_EN),
        .PARAM_CLKINTF_OFF_EN(PARAM_CLKINTF_OFF_EN),
        .PARAM_PKT_SIZE(PARAM_PKT_SIZE),
        .PARAM_XYZ_DELTASIZE(PARAM_XYZ_DELTASIZE),
        .WIDTH_MAX_CCPB(WIDTH_MAX_CCPB),
        .NUM_SER_LANES(NUM_SER_LANES),
        .PARAM_SERPAYLOAD_FULL(PARAM_SERPAYLOAD_FULL),
        .PARAM_SERPAYLOAD_EMPTY(PARAM_SERPAYLOAD_EMPTY)
      ) intf_xyz
      (
        .rst_n(rst_n),
        .clk(clk),
        .clk_en_intf(clk_en_intf[i]),
        .clk_force_en2ff(clk_en_intf[PARAM_EXT_LANES]),
        .cc_per_bit(cc_per_bit),
        .rxd_merge_err(rxd_mrg_err),
        .fifo_tointf_rddata(fifo_it_rddata[(i)*PARAM_PKT_SIZE +:PARAM_PKT_SIZE]), //in
        .fifo_tointf_rd_en(fifo_it_rd_en[i]),  //out
        .fifo_tointf_ready(fifo_it_ready[i]), //in
        .txd(intf_ser_txd[(i)*NUM_SER_LANES +:NUM_SER_LANES]), //out
        .rxd(intf_ser_rxd[(i)*NUM_SER_LANES +:NUM_SER_LANES]), //in
        .fifo_fromintf_wrdata(fifo_if_wrdata[(i)*PARAM_PKT_SIZE +:PARAM_PKT_SIZE]), //out
        .fifo_fromintf_wr_en(fifo_if_wr_en[i]), //out
        .fifo_fromintf_ready(fifo_if_ready[i]) //in
      ); 
    end
    else begin: gen_invalid
      //
      assign rxd_merge_err[i] = 1'b0;
      //
      assign fifo_if_wrdata[(i)*PARAM_PKT_SIZE +:PARAM_PKT_SIZE] = {PARAM_PKT_SIZE{1'b0}};
      assign fifo_if_wr_en[i] = 1'b0; //no fifo exists
      assign fifo_it_rd_en[i] = 1'b0; //no fifo exists
      assign intf_ser_txd[(i)*NUM_SER_LANES +:NUM_SER_LANES] = {NUM_SER_LANES{1'b1}}; //Dont transmit anything
    end
    //
  end
endgenerate

//--------------------------------------------------------------------------------------------------------------------------------------------

//Router for each Node
router_xyz #(
  .PARAM_CLKGATE_EN(PARAM_CLKGATE_EN),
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
  .PARAM_VALID_ROUTE(PARAM_VALID_ROUTE), //DUWSENL --local is valid
  .PARAM_DYNAMIC_EN(PARAM_DYNAMIC_EN),
  .X_COORD(X_COORD),
  .Y_COORD(Y_COORD),
  .Z_COORD(Z_COORD)
) rtr_xyz
(
  .rst_n(rst_n),
  .clk(clk),
  .ddlck_detect_en(ddlck_detect_en),            //in
  .ddlck_detect_msb_mux(ddlck_detect_msb_mux),  //in
  .fifo_gbg_rd_en(fifo_gbg_rd_en),              //in
  .fifo_gbg_rddata(fifo_gbg_rddata),            //out
  .fifo_gbg_ready(fifo_gbg_ready),              //out
  .fifo_pf_wrdata(fifo_pf_wrdata),              //in
  .fifo_pf_wr_en(fifo_pf_wr_en),                //in
  .fifo_pf_ready(fifo_pf_ready),                //out
  .fifo_if_wrdata(fifo_if_wrdata),              //in
  .fifo_if_wr_en(fifo_if_wr_en),                //in
  .fifo_if_ready(fifo_if_ready),                //out
  .fifo_pt_rd_en(fifo_pt_rd_en),                //in
  .fifo_pt_ready(fifo_pt_ready),                //out
  .fifo_pt_rddata(fifo_pt_rddata),              //out
  .fifo_it_rd_en(fifo_it_rd_en),                //in
  .fifo_it_ready(fifo_it_ready),                //out
  .fifo_it_rddata(fifo_it_rddata),              //out
  .fifo_pf_count(fifo_pf_count),                //out
  .fifo_if_count(fifo_if_count),                //out
  .fifo_pt_count(fifo_pt_count),                //out
  .fifo_it_count(fifo_it_count),                //out
  .fifo_gbg_count(fifo_gbg_count),              //out
  .stall_router(stall_router)                   //out
);

//--------------------------------------------------------------------------------------------------------------------------------------------

endmodule