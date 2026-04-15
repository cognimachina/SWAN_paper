//3D Grid for PE+Router: Connect (Router+RV) in a grid SparkRV - StdCellMemories
//Uses two mismatched clock (for async scenario) 

module sparkrv3D_sim_top #(
  parameter X_COLS = 4,               //(Range 0-9 assume MESH cannot go beyond that)
  parameter Y_ROWS = 4,               //(Range 0-9 assume MESH cannot go beyond that)
  parameter Z_LAYERS = 4,             //(Range 0-9 assume MESH cannot go beyond that)  
  parameter PARAM_CLKGATE_EN = 1,
  parameter PARAM_CLKINTF_OFF_EN = 1,
  parameter PARAM_NUM_LANES = 7,  // DUWSENL
  parameter PARAM_EXT_LANES = PARAM_NUM_LANES-1, //DUWSEN
  parameter PARAM_PKT_SIZE = 44,
  parameter PARAM_IFFIFO_ADDR_WIDTH = 3,                    
  parameter PARAM_ITFIFO_ADDR_WIDTH = 3,                    
  parameter PARAM_PFFIFO_ADDR_WIDTH = 3,                    
  parameter PARAM_PTFIFO_ADDR_WIDTH = 3,                    
  parameter PARAM_IFFIFO_DEPTH = 5,                         
  parameter PARAM_ITFIFO_DEPTH = 4,                         
  parameter PARAM_PFFIFO_DEPTH = 5,                         
  parameter PARAM_PTFIFO_DEPTH = 4,
  parameter PARAM_XYZ_SIZE = 4,
  parameter PARAM_XYZ_DELTASIZE = 4,
  parameter PARAM_DYNAMIC_EN = 1,
  parameter WIDTH_MAX_CCPB = 3,
  parameter NUM_SER_LANES = 4,
  parameter PARAM_SERPAYLOAD_FULL = 32'hAAAAAAAA,
  parameter PARAM_SERPAYLOAD_EMPTY = 32'h55555555,
  parameter CLOCK_FREQHZ_1 = 500000000,
  parameter CLOCK_FREQHZ_2 = 500000000,
  parameter IMEM_SIZE = 32*1024,
  parameter DMEM_SIZE = 256*1024,
  parameter IMEM_INITSRAM_BASESTR = "",
  parameter DMEM_INITSRAM_BASESTR = ""
)
(
  input  clk,
  input  rst_n,
  input  clk1,
  input  rst_n1,
  //
  output [X_COLS*Y_ROWS*Z_LAYERS-1:0] mesh_router_stall
);

//--------------------------------------------------------------------------------------------------------------------------------------------

localparam IDR_N = 0;
localparam IDR_E = 1;
localparam IDR_S = 2;
localparam IDR_W = 3;
localparam IDR_U = 4;
localparam IDR_D = 5;

//--------------------------------------------------------------------------------------------------------------------------------------------
wire [X_COLS*Y_ROWS*Z_LAYERS*PARAM_EXT_LANES*NUM_SER_LANES-1:0] intf_ser_rxd;  //DUWSEN
wire [X_COLS*Y_ROWS*Z_LAYERS*PARAM_EXT_LANES*NUM_SER_LANES-1:0] intf_ser_txd;  //DUWSEN

//--------------------------------------------------------------------------------------------------------------------------------------------
//
genvar gx, gy, gz;

//Generate 3D Mesh/Cube
generate
  for (gz = 0; gz < Z_LAYERS; gz = gz + 1) begin : Zloc  
    for (gy = 0; gy < Y_ROWS; gy = gy + 1) begin : Yloc
      for (gx = 0; gx < X_COLS; gx = gx + 1) begin : Xloc

        // Local wires for this tile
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
        //
        wire [15:0] gpio_o_pin;
        //
        wire tile_clk;
        wire tile_rst_n;

        // Neighbor wiring for WSEN
        // NORTH input: from SOUTH tx of (gx,gy-1,gz) or {'1} on top edge
        assign intf_ser_rxd[(gz*Y_ROWS*X_COLS+gy*X_COLS+gx)*(PARAM_EXT_LANES*NUM_SER_LANES)+(IDR_N*NUM_SER_LANES) +:NUM_SER_LANES] = (gy > 0) ? intf_ser_txd[(gz*Y_ROWS*X_COLS+(gy-1)*X_COLS+gx)*(PARAM_EXT_LANES*NUM_SER_LANES)+(IDR_S*NUM_SER_LANES) +:NUM_SER_LANES] : {NUM_SER_LANES{1'b1}};
        // EAST input: from WEST tx of (gx+1,gy,gz) or {'1} on right edge
        assign intf_ser_rxd[(gz*Y_ROWS*X_COLS+gy*X_COLS+gx)*(PARAM_EXT_LANES*NUM_SER_LANES)+(IDR_E*NUM_SER_LANES) +:NUM_SER_LANES] = (gx < X_COLS-1) ? intf_ser_txd[(gz*Y_ROWS*X_COLS+gy*X_COLS+(gx+1))*(PARAM_EXT_LANES*NUM_SER_LANES)+(IDR_W*NUM_SER_LANES) +:NUM_SER_LANES] : {NUM_SER_LANES{1'b1}};
        // SOUTH input: from NORTH tx of (gx,gy+1,gz) or {'1} on bottom edge
        assign intf_ser_rxd[(gz*Y_ROWS*X_COLS+gy*X_COLS+gx)*(PARAM_EXT_LANES*NUM_SER_LANES)+(IDR_S*NUM_SER_LANES) +:NUM_SER_LANES] = (gy < Y_ROWS-1) ? intf_ser_txd[(gz*Y_ROWS*X_COLS+(gy+1)*X_COLS+gx)*(PARAM_EXT_LANES*NUM_SER_LANES)+(IDR_N*NUM_SER_LANES) +:NUM_SER_LANES] : {NUM_SER_LANES{1'b1}};
        // WEST input: from EAST tx of (gx-1,gy,gz) or {'1} on left edge
        assign intf_ser_rxd[(gz*Y_ROWS*X_COLS+gy*X_COLS+gx)*(PARAM_EXT_LANES*NUM_SER_LANES)+(IDR_W*NUM_SER_LANES) +:NUM_SER_LANES] = (gx > 0) ? intf_ser_txd[(gz*Y_ROWS*X_COLS+gy*X_COLS+(gx-1))*(PARAM_EXT_LANES*NUM_SER_LANES)+(IDR_E*NUM_SER_LANES) +:NUM_SER_LANES] : {NUM_SER_LANES{1'b1}};
        // UP input: from DOWN tx of (gx,gy,gz+1) or {'1} on top layer
        assign intf_ser_rxd[(gz*Y_ROWS*X_COLS+gy*X_COLS+gx)*(PARAM_EXT_LANES*NUM_SER_LANES)+(IDR_U*NUM_SER_LANES) +:NUM_SER_LANES] = (gz < Z_LAYERS-1) ? intf_ser_txd[((gz+1)*Y_ROWS*X_COLS+gy*X_COLS+gx)*(PARAM_EXT_LANES*NUM_SER_LANES)+(IDR_D*NUM_SER_LANES) +:NUM_SER_LANES] : {NUM_SER_LANES{1'b1}};
        // DOWN input: from UP tx of (gx,gy,gz-1) or {'1} on bottom layer
        assign intf_ser_rxd[(gz*Y_ROWS*X_COLS+gy*X_COLS+gx)*(PARAM_EXT_LANES*NUM_SER_LANES)+(IDR_D*NUM_SER_LANES) +:NUM_SER_LANES] = (gz > 0) ? intf_ser_txd[((gz-1)*Y_ROWS*X_COLS+gy*X_COLS+gx)*(PARAM_EXT_LANES*NUM_SER_LANES)+(IDR_U*NUM_SER_LANES) +:NUM_SER_LANES] : {NUM_SER_LANES{1'b1}};
        
        //Clock mapping (no two links share same clock)
        if ( ((gx + gy + gz) & 1'b1) == 1'b0 ) begin
          assign tile_clk   = clk;
          assign tile_rst_n = rst_n;
        end else begin
          assign tile_clk   = clk1;
          assign tile_rst_n = rst_n1;
        end
        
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
          .PARAM_VALID_ROUTE({(gz>0),(gz<Z_LAYERS-1),(gx>0),(gy<Y_ROWS-1),(gx<X_COLS-1),(gy>0),1'b1}),// Edge/corner-aware VALID_ROUTE --DUWSENL
          .PARAM_DYNAMIC_EN(PARAM_DYNAMIC_EN),
          .X_COORD(gx), // gx,gy,gz fit in PARAM_XYZ_SIZE
          .Y_COORD(gy),
          .Z_COORD(gz),
          .WIDTH_MAX_CCPB(WIDTH_MAX_CCPB),
          .NUM_SER_LANES(NUM_SER_LANES),
          .PARAM_SERPAYLOAD_FULL(PARAM_SERPAYLOAD_FULL),
          .PARAM_SERPAYLOAD_EMPTY(PARAM_SERPAYLOAD_EMPTY)
        ) u_router_top (
          .rst_n(tile_rst_n),
          .clk(tile_clk),
          .clk_en_intf(clk_en_intf),  //all interconnects clock ON at power up(reset)
          .cc_per_bit(cc_per_bit),    //set from RV (Default(Power up/reset): 7)
          .ddlck_detect_en(ddlck_detect_en),
          .ddlck_detect_msb_mux(ddlck_detect_msb_mux),
          .fifo_gbg_rd_en(fifo_gbg_rd_en),
          .fifo_gbg_rddata(fifo_gbg_rddata),
          .fifo_gbg_ready(fifo_gbg_ready),
          .rxd_merge_err(rxd_merge_err),
          .intf_ser_rxd(intf_ser_rxd[(gz*Y_ROWS*X_COLS+gy*X_COLS+gx)*(PARAM_EXT_LANES*NUM_SER_LANES) +:(PARAM_EXT_LANES*NUM_SER_LANES)]),
          .intf_ser_txd(intf_ser_txd[(gz*Y_ROWS*X_COLS+gy*X_COLS+gx)*(PARAM_EXT_LANES*NUM_SER_LANES) +:(PARAM_EXT_LANES*NUM_SER_LANES)]),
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
          .stall_router(mesh_router_stall[gz*Y_ROWS*X_COLS+gy*X_COLS+gx])
        );
        
        //-----PE(RV+MEM+ACCEL) interface with Router
        pe_router_interface #(
          .HW_nSIM(1'b0),
          .PARAM_CLKGATE_EN(PARAM_CLKGATE_EN),
          .WIDTH_MAX_CCPB(WIDTH_MAX_CCPB),
          .PARAM_NUM_LANES(PARAM_NUM_LANES),
          .PARAM_EXT_LANES(PARAM_EXT_LANES),
          .PARAM_PKT_SIZE(PARAM_PKT_SIZE),   //4(X_Delta)+4(Y_Delta)+4(Z_Delta)+32(Payload)
          .CLOCK_FREQUENCY((((gx+gy+gz) & 1'b1) == 0)?CLOCK_FREQHZ_1:CLOCK_FREQHZ_2),
          .PARAM_IFFIFO_ADDR_WIDTH(PARAM_IFFIFO_ADDR_WIDTH),
          .PARAM_ITFIFO_ADDR_WIDTH(PARAM_ITFIFO_ADDR_WIDTH),
          .PARAM_PFFIFO_ADDR_WIDTH(PARAM_PFFIFO_ADDR_WIDTH),
          .PARAM_PTFIFO_ADDR_WIDTH(PARAM_PTFIFO_ADDR_WIDTH),
          .PARAM_XYZ_SIZE(PARAM_XYZ_SIZE),
          .X_COORD(gx), // gx,gy,gz fit in PARAM_XYZ_SIZE
          .Y_COORD(gy),
          .Z_COORD(gz),
          .IMEM_SIZE(IMEM_SIZE),
          .DMEM_SIZE(DMEM_SIZE),
          .IMEM_INITSRAM_BASESTR({IMEM_INITSRAM_BASESTR,(gx[7:0]+8'd48),(gy[7:0]+8'd48),(gz[7:0]+8'd48),".mem"}),  //(Valid from 0-9 assume MESH cannot go beyond that)
          .DMEM_INITSRAM_BASESTR({DMEM_INITSRAM_BASESTR,(gx[7:0]+8'd48),(gy[7:0]+8'd48),(gz[7:0]+8'd48),".mem"})   //(Valid from 0-9 assume MESH cannot go beyond that)
        ) u_pe_top
        (
          .rst_n(tile_rst_n),
          .clk(tile_clk),
          .node_id_xyz_sw(),
          .gpio_o_pin(gpio_o_pin),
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
          .router_stall(mesh_router_stall[gz*Y_ROWS*X_COLS+gy*X_COLS+gx])
        );
        //
      end
    end
  end
endgenerate

//--------------------------------------------------------------------------------------------------------------------------------------------

endmodule