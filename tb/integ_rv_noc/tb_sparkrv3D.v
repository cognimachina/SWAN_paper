//`timescale 1ns/1ps
// 2 Node TB (Node[0,0,0] sends packets, Node[1,0,0] is ECHO verifying EAST <-> WEST link)
module tb_sparkrv3D;

//Parameter Configuration
//IMP
localparam PARAM_DYNAMIC_EN = 1;  //---------------Enable Dynamic Routing-------------
localparam NUM_SER_LANES = 4;
//2x1x1
localparam X_COLS = 2;
localparam Y_ROWS = 1;
localparam Z_LAYERS = 1;
//
localparam PARAM_CLKGATE_EN = 1;
localparam PARAM_CLKINTF_OFF_EN = 1;
//
localparam CLOCK_FREQHZ_1 = 500000000;
localparam CLOCK_FREQHZ_2 = 499000000;
localparam IMEM_SIZE = 32*1024;
localparam DMEM_SIZE = 256*1024;
localparam IMEM_INITSRAM_BASESTR = "../../sim/mem_init_files/grid3D/imem_stdcell/sparkrv_imem";
localparam DMEM_INITSRAM_BASESTR = "../../sim/mem_init_files/grid3D/dmem_stdcell/sparkrv_dmem";
//
localparam WIDTH_MAX_CCPB = 3;
//OTHERS
localparam PARAM_NUM_LANES = 7;  // DUWSENL
localparam PARAM_EXT_LANES = PARAM_NUM_LANES-1; //DUWSEN
localparam PARAM_PKT_SIZE = 44;
localparam PARAM_XYZ_SIZE = 4;
localparam PARAM_XYZ_DELTASIZE = 4;
localparam PARAM_SERPAYLOAD_FULL = 32'hAAAAAAAA;
localparam PARAM_SERPAYLOAD_EMPTY = 32'h55555555;
//
localparam PARAM_IFFIFO_DEPTH = 5;                         
localparam PARAM_PFFIFO_DEPTH = 5;                         
localparam PARAM_ITFIFO_DEPTH = 4;                         
localparam PARAM_PTFIFO_DEPTH = 4;
localparam PARAM_IFFIFO_ADDR_WIDTH = 3;                    
localparam PARAM_PFFIFO_ADDR_WIDTH = 3;
localparam PARAM_ITFIFO_ADDR_WIDTH = 3;                         
localparam PARAM_PTFIFO_ADDR_WIDTH = 3;             
//
// ---- Direction indices for DUWSENL packing (bits inside each 7-lane group)
localparam integer IDR_L = 0;  // Local (PE)
localparam integer IDR_N = 1;
localparam integer IDR_E = 2;
localparam integer IDR_S = 3;
localparam integer IDR_W = 4;
localparam integer IDR_U = 5;
localparam integer IDR_D = 6;
//
//SRCEdge Node (5 intf connections)
localparam SRC_X = 0;
localparam SRC_Y = 0;
localparam SRC_Z = 0;
//DestEdge Node  (5 intf connections)
localparam DST_X = 1;
localparam DST_Y = 0;
localparam DST_Z = 0;

//---------------------------------------------------------------------------
reg clk = 1'b0;
wire rst_n; //500MHz
reg clk1 = 1'b0; //500Mhz +- (0.2% mismatch) -499 Mhz - 2.004ns
wire rst_n1;
//---------------------------------------------------------------------------
wire [X_COLS*Y_ROWS*Z_LAYERS-1:0] mesh_router_stall;
//
integer fd_pkt_insert1, fd_pkt_insert2, fd_pkt_receive1, fd_pkt_receive2;
// State machine Signals
reg [31:0] pkt_sent_cnt1 = 0;
reg [31:0] pkt_sent_cnt2 = 0;
reg [31:0] pkt_recv_cnt1 = 0;
reg [31:0] pkt_recv_cnt2 = 0;

// --------------------------------------------------------------------

//Clock generator1 (500 MHz)
initial clk = 0;
always #(1) clk = ~clk;

//Reset
rst_gen #(
    .CC_ACTIVE(10)
) rst_gen_inst1 (
    .clk(clk),
    .rst(),
    .rst_n(rst_n) 
);

//Clock generator1 (499 MHz) #SAME FOR NOW
initial clk1 = 0;
always #(1.002) clk1 = ~clk1;

//Reset
rst_gen #(
    .CC_ACTIVE(10)
) rst_gen_inst2 (
    .clk(clk1),
    .rst(),
    .rst_n(rst_n1) 
);

// --------------------------------------------------------------------

sparkrv3D_sim_top #(
  .X_COLS(X_COLS),
  .Y_ROWS(Y_ROWS),
  .Z_LAYERS(Z_LAYERS),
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
  .PARAM_DYNAMIC_EN(PARAM_DYNAMIC_EN),
  .WIDTH_MAX_CCPB(WIDTH_MAX_CCPB),
  .NUM_SER_LANES(NUM_SER_LANES),
  .PARAM_SERPAYLOAD_FULL(PARAM_SERPAYLOAD_FULL),
  .PARAM_SERPAYLOAD_EMPTY(PARAM_SERPAYLOAD_EMPTY),
  .CLOCK_FREQHZ_1(CLOCK_FREQHZ_1),
  .CLOCK_FREQHZ_2(CLOCK_FREQHZ_2),
  .IMEM_SIZE(IMEM_SIZE),
  .DMEM_SIZE(DMEM_SIZE),
  .IMEM_INITSRAM_BASESTR(IMEM_INITSRAM_BASESTR),
  .DMEM_INITSRAM_BASESTR(DMEM_INITSRAM_BASESTR)
) u_grid_3D
(
  .clk(clk),
  .rst_n(rst_n),
  .clk1(clk1),
  .rst_n1(rst_n1),
  .mesh_router_stall(mesh_router_stall)
);

//------------------------------------------------------------------------------------------------------------------------------------
//Connect clocks & reset
// assign clocks in a checkerboard: even (x+y) -> 100, odd -> 99.5
//DOESNT Work due to clock tree collapse

//------------------------------------------------------------------------------------------------------------------------------------

//Helper Function
function [11:0] pkt_dest_xyz;
  input [43:0] pkt;
  reg  signed [3:0] dx, dy, dz;
  reg         [3:0] sx, sy, sz;
  reg  signed [4:0] rx, ry, rz; // 5-bit temps to add signed deltas safely
  begin
    dx = pkt[43:40];
    dy = pkt[39:36];
    dz = pkt[35:32];
    sx = pkt[31:28];
    sy = pkt[27:24];
    sz = pkt[23:20];

    rx = $signed({1'b0, sx}) + dx;
    ry = $signed({1'b0, sy}) + dy;
    rz = $signed({1'b0, sz}) + dz;

    // Explicitly cast each nibble to unsigned
    pkt_dest_xyz = { $unsigned(rx[3:0]), $unsigned(ry[3:0]), $unsigned(rz[3:0]) };
  end
endfunction

//------------------------------------------------------------------------------------------------------------------------------------

wire src_is_c0 = (((SRC_X+SRC_Y+SRC_Z) & 1'b1) == 1'b0);
wire src_clk   = src_is_c0 ? clk   : clk1;
wire src_rst_n = src_is_c0 ? rst_n : rst_n1;

wire pe1_write_en                       = u_grid_3D.Zloc[SRC_Z].Yloc[SRC_Y].Xloc[SRC_X].fifo_pf_wr_en;
wire [PARAM_PKT_SIZE-1:0] pe1_write_pkt = u_grid_3D.Zloc[SRC_Z].Yloc[SRC_Y].Xloc[SRC_X].fifo_pf_wrdata;
wire router2pe1_ready                   = u_grid_3D.Zloc[SRC_Z].Yloc[SRC_Y].Xloc[SRC_X].fifo_pf_ready;
//
wire pe1_read_en                        = u_grid_3D.Zloc[SRC_Z].Yloc[SRC_Y].Xloc[SRC_X].fifo_pt_rd_en;
wire [PARAM_PKT_SIZE-1:0] pe1_read_pkt  = u_grid_3D.Zloc[SRC_Z].Yloc[SRC_Y].Xloc[SRC_X].u_pe_top.fifo_pt_rddata;

//Write TX packets(events) to text file
always @(posedge src_clk or negedge src_rst_n) begin
  if (~src_rst_n) begin
    pkt_sent_cnt1 <= 0;
    pkt_recv_cnt1 <= 0;
  end 
  else begin
    //
    if( router2pe1_ready && pe1_write_en ) begin
      //time is in units of 1ns steps
		  $fdisplay(fd_pkt_insert1, "%0d PKT=%011h PAYLOAD=%08h", $time, pe1_write_pkt, pe1_write_pkt[31:0]);
		  pkt_sent_cnt1 <= pkt_sent_cnt1 + 1;
		end
    //
    if( pe1_read_en ) begin
			$fdisplay(fd_pkt_receive1, "%0d PKT=%011h PAYLOAD=%08h", $time, pe1_read_pkt, pe1_read_pkt[31:0]);
			pkt_recv_cnt1 <= pkt_recv_cnt1 + 1;
		end
  end
end

//------------------------------------------------------------------------------------------------------------------------------------

wire dst_is_c0 = (((DST_X+DST_Y+DST_Z) & 1'b1) == 1'b0);
wire dst_clk   = dst_is_c0 ? clk   : clk1;
wire dst_rst_n = dst_is_c0 ? rst_n : rst_n1;

wire pe2_write_en                       = u_grid_3D.Zloc[DST_Z].Yloc[DST_Y].Xloc[DST_X].fifo_pf_wr_en;
wire [PARAM_PKT_SIZE-1:0] pe2_write_pkt = u_grid_3D.Zloc[DST_Z].Yloc[DST_Y].Xloc[DST_X].fifo_pf_wrdata;
wire router2pe2_ready                   = u_grid_3D.Zloc[DST_Z].Yloc[DST_Y].Xloc[DST_X].fifo_pf_ready;
//
wire pe2_read_en                        = u_grid_3D.Zloc[DST_Z].Yloc[DST_Y].Xloc[DST_X].fifo_pt_rd_en;
wire [PARAM_PKT_SIZE-1:0] pe2_read_pkt  = u_grid_3D.Zloc[DST_Z].Yloc[DST_Y].Xloc[DST_X].u_pe_top.fifo_pt_rddata;

//Write RX packets to text file
always @(posedge dst_clk or negedge dst_rst_n) begin
  if (~dst_rst_n) begin
    pkt_sent_cnt2 <= 0;
    pkt_recv_cnt2 <= 0;
  end 
  else begin
    //
    //
    if( router2pe2_ready && pe2_write_en ) begin
      //time is in units of 1ns steps
		  $fdisplay(fd_pkt_insert2, "%0d PKT=%011h PAYLOAD=%08h", $time, pe2_write_pkt, pe2_write_pkt[31:0]);
		  pkt_sent_cnt2 <= pkt_sent_cnt2 + 1;
		end
    //
    if( pe2_read_en ) begin
		  $fdisplay(fd_pkt_receive2, "%0d PKT=%011h PAYLOAD=%08h", $time, pe2_read_pkt, pe2_read_pkt[31:0]);
		  pkt_recv_cnt2 <= pkt_recv_cnt2 + 1;
		end
	end
end

always@(*) begin
  $display("time(ns)=%0d, PKT_Sent[0,0,0]=%0d, PKT_Recv[1,0,0]=%0d, PKT_Sent[1,0,0]=%0d, PKT_Recv[0,0,0]=%0d", $time, pkt_sent_cnt1 , pkt_recv_cnt2, pkt_sent_cnt2, pkt_recv_cnt1);
end

//------------------------------------------------------------------------------------------------------------------------------------

wire gpio_done_src  = u_grid_3D.Zloc[SRC_Z].Yloc[SRC_Y].Xloc[SRC_X].gpio_o_pin[0];
//wire gpio_done_dest = u_grid_3D.Zloc[DST_Z].Yloc[DST_Y].Xloc[DST_X].gpio_o_pin[0];

initial
begin
    //overridden by input.tcl
    
    // Optional: Display message at simulation start
    $display("SHM waveform dumping enabled.");
    
    // Open input and logs
    fd_pkt_insert1  = $fopen("packet_insert_000.txt","w");
    fd_pkt_insert2  = $fopen("packet_insert_100.txt","w");
    fd_pkt_receive1 = $fopen("packet_receive_000.txt","w");
    fd_pkt_receive2 = $fopen("packet_receive_100.txt","w");

    //
    if (fd_pkt_insert1 == 0)   $finish(1);
    if (fd_pkt_insert2 == 0)   $finish(1);
    if (fd_pkt_receive1 == 0)  $finish(1);    
    if (fd_pkt_receive2 == 0)  $finish(1);    
    
    $display("File Opening Ok");

    @(posedge clk);
    @(posedge clk);
    @(posedge clk);

    //wait for GPIO[0] to be high for SENDER - signal end of program
    while( !gpio_done_src )begin
      @(posedge clk);
    end

    $display("Packets Sent & Received");

    //Do nothing
	  repeat (1000)  @(posedge clk);

    $display("Closing Files");

    // Close logs
    $fclose(fd_pkt_insert1);
    $fclose(fd_pkt_insert2);
    $fclose(fd_pkt_receive1);
    $fclose(fd_pkt_receive2);    
    
    $display("Simulation Complete");

    $stop;
end

endmodule