// Routing Algorithm
// Single Fleet, XYZ Routing (Fixed/Dynamic), parallel Input/Output from FIFO, Separate Output Fifo(s) 

module router_xyz #(
  parameter PARAM_CLKGATE_EN = 0,                         // Enable/Disable clock gating
  parameter PARAM_NUM_LANES = 7,                          // Seven routing directions: DUWSENL
  parameter PARAM_EXT_LANES = PARAM_NUM_LANES-1,          // External Connections: DUWSEN
  parameter PARAM_PKT_SIZE = 44,                          // 4(X_Delta)+4(Y_Delta)+4(Z_Delta)+32(Payload)
  parameter PARAM_IFFIFO_ADDR_WIDTH = 3,                  // Max.Addressable location of Fifo(s) from Interconnect-Input 2^(PARAM_IFFIFO_ADDR_WIDTH)
  parameter PARAM_ITFIFO_ADDR_WIDTH = 3,                   // Max.Addressable location of Fifo(s) to Interconnect-Output 2^(PARAM_ITFIFO_ADDR_WIDTH)
  parameter PARAM_PFFIFO_ADDR_WIDTH = 3,                  // Max.Addressable location of Fifo from PE(Local)-Input 2^(PARAM_PFFIFO_ADDR_WIDTH)
  parameter PARAM_PTFIFO_ADDR_WIDTH = 3,                  // Max.Addressable location of Fifo to PE(Local)-Output fifo 2^(PARAM_PTFIFO_ADDR_WIDTH)
  parameter PARAM_IFFIFO_DEPTH = 5,                       // Size of Fifo from interconnect-Input   
  parameter PARAM_ITFIFO_DEPTH = 4,                       // Size of Fifo to interconnect-Output     
  parameter PARAM_PFFIFO_DEPTH = 5,                       // Size of Fifo from PE(Local)-Input     
  parameter PARAM_PTFIFO_DEPTH = 4,                       // Size of Fifo to PE(Local)-Output     
  parameter PARAM_XYZ_SIZE = 4,                           // Same as Delta
  parameter PARAM_XYZ_DELTASIZE = 4,                      // 4 bits per directions
  parameter PARAM_VALID_ROUTE = {PARAM_NUM_LANES{1'b1}},  // All directions are valid
  parameter PARAM_DYNAMIC_EN = 1,                         // Select between FixedXYZ(0) & DynamicXYZ(1) Routing
  parameter X_COORD = {PARAM_XYZ_SIZE{1'b0}},             // Default:X_COORD [Not Used-Relative Routing]
  parameter Y_COORD = {PARAM_XYZ_SIZE{1'b0}},             // Default:Y_COORD [Not Used-Relative Routing]
  parameter Z_COORD = {PARAM_XYZ_SIZE{1'b0}}              // Default:Y_COORD [Not Used-Relative Routing]
)
(
  input rst_n,
  input clk,
  //Control/data signals to/from PE(RV) for garbage FIFO/deadlock counter
  input ddlck_detect_en,
  input [2:0] ddlck_detect_msb_mux,
  input fifo_gbg_rd_en,
  output [PARAM_PKT_SIZE-1:0] fifo_gbg_rddata,
  output fifo_gbg_ready,
  //FIFO from local(PE)
  input [PARAM_PKT_SIZE-1:0] fifo_pf_wrdata,
  input fifo_pf_wr_en,
  output fifo_pf_ready,
  //FIFO from interconnect
  input [PARAM_EXT_LANES*PARAM_PKT_SIZE-1:0] fifo_if_wrdata,
  input [PARAM_EXT_LANES-1:0] fifo_if_wr_en,
  output [PARAM_EXT_LANES-1:0] fifo_if_ready,
  //FIFO to local(PE)
  input  fifo_pt_rd_en,
  output fifo_pt_ready,
  output [PARAM_PKT_SIZE-1:0] fifo_pt_rddata,
  //FIFO to interconnect
  input [PARAM_EXT_LANES-1:0] fifo_it_rd_en,
  output [PARAM_EXT_LANES-1:0] fifo_it_ready,
  output [PARAM_EXT_LANES*PARAM_PKT_SIZE-1:0] fifo_it_rddata,
  //For monitoring by PE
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
  
  //FIFO Management (Input from Interconnect) - Hysteresis & Empty
  localparam PARAM_IFFIFO_HEAD_ROOM = 3;  // Space for in-flight packets
  localparam PARAM_IFFIFO_HYST_GAP = 2;   // Hysteresis gap
  //FIFO Management (Input from Local-PE) - Hysteresis & Empty
  localparam PARAM_PFFIFO_HEAD_ROOM = 0;  //
  localparam PARAM_PFFIFO_HYST_GAP = 0;   // Hysteresis gap
  //FIFO Management (Output to Interconnect) - Hysteresis & Empty
  localparam PARAM_ITFIFO_HEAD_ROOM = 0;  //
  localparam PARAM_ITFIFO_HYST_GAP = 0;   // Hysteresis gap
  //FIFO Management (Output to Local-PE) - Hysteresis & Empty
  localparam PARAM_PTFIFO_HEAD_ROOM = 0;  //
  localparam PARAM_PTFIFO_HYST_GAP = 0;   // Hysteresis gap
  //MSB of counter used for Deadlock tracking (Total Counter Width: PARAM_DDLCK_MSB+1)
  localparam PARAM_DDLCK_MSB = 17;
  //
  //--------------------------------------------------------------------------------------------------------------------------------------------
  //local(PE) from FIFO
  wire fifo_pf_empty;
  reg fifo_pf_rd_en = 1'b0;
  wire [PARAM_PKT_SIZE-1:0] fifo_pf_rddata;
  wire fifo_pf_full;
  //interconnect from FIFO
  wire [PARAM_EXT_LANES-1:0] fifo_if_empty;
  reg [PARAM_EXT_LANES-1:0] fifo_if_rd_en = {PARAM_EXT_LANES{1'b0}};
  wire [PARAM_EXT_LANES*PARAM_PKT_SIZE-1:0] fifo_if_rddata;
  wire [PARAM_EXT_LANES-1:0] fifo_if_afull_hys;
  wire [PARAM_EXT_LANES-1:0] fifo_if_full;
  //
  reg [PARAM_NUM_LANES-1:0] request_access;
  wire [PARAM_NUM_LANES-1:0] grant_access;
  reg [PARAM_NUM_LANES-1:0] grant_access_delay1cc = {PARAM_NUM_LANES{1'b0}};
  wire [PARAM_NUM_LANES-1:0] packet_inp_valid;
  //
  reg [PARAM_PKT_SIZE-1:0] router_buffer = {PARAM_PKT_SIZE{1'b0}};
  reg [PARAM_PKT_SIZE-1:0] temp_router_buffer = {PARAM_PKT_SIZE{1'b0}};
  reg latch_router_buffer = 1'b0;
  reg [PARAM_PKT_SIZE-1:0] mux_packet_inp_fifo;
  //
  wire pkt_avail_valid;
  reg pkt_avail_fr_route = 1'b0;
  //
  reg [2:0] routing_direction;  //NOTE: How many bits? 5+1 (3)
  wire signed [PARAM_XYZ_DELTASIZE-1:0] x_delta;
  wire signed [PARAM_XYZ_DELTASIZE-1:0] y_delta;
  wire signed [PARAM_XYZ_DELTASIZE-1:0] z_delta;
  reg [PARAM_XYZ_DELTASIZE-1:0] x_delta_upd;
  reg [PARAM_XYZ_DELTASIZE-1:0] y_delta_upd;
  reg [PARAM_XYZ_DELTASIZE-1:0] z_delta_upd;
  reg [1:0] x_upd_muxsel;
  reg [1:0] y_upd_muxsel;
  reg [1:0] z_upd_muxsel;
  //dynamic routing sigs
  wire [2:0] temp_x_dir, temp_y_dir, temp_z_dir;
  wire [1:0] tempx_upd_muxsel, tempy_upd_muxsel, tempz_upd_muxsel;
  //
  genvar j;
  //
  integer k;
  //clk_gating
  wire clkreq_rrarb;
  wire clkreq_fiforden_cond; 
  wire clkreq_pktavlroute_cond;
  wire clkreq_routerbuff_cond;
  wire clkreq_ddlckcnt_cond;
  wire clkreq_inpfifos_cond;
  wire clkreq_outfifos_cond;  
  wire cg_rtr_cond;
  wire clk_gated_rtr;
  //---
  //Router Output-FIFO 
  wire [PARAM_NUM_LANES-1:0] fifo_rout_wr_en;
  wire [PARAM_PKT_SIZE-1:0]  pkt_routed;
  wire [PARAM_NUM_LANES-1:0] fifo_rout_ready;
  //
  //Local(PE) to FIFO  
  wire fifo_pt_empty; 
  wire fifo_pt_full;
  //Interconnect to FIFO  
  wire [PARAM_EXT_LANES-1:0] fifo_it_empty; 
  wire [PARAM_EXT_LANES-1:0] fifo_it_full;
  //
  reg deadlock_active;
  reg [PARAM_DDLCK_MSB:0] cnt_ddlck_cyc = {PARAM_DDLCK_MSB+1{1'b0}}; //for checking MSB     
  //
  wire fifo_gbg_wr_en;
  wire fifo_gbg_full;
  wire fifo_gbg_empty;
  //
  wire stall_cond;
  //--------------------------------------------------------------------------------------------------------------------------------------------
  //Ready/Valid Signalling flag (Interconnect)
  assign fifo_if_ready = ~(fifo_if_afull_hys);
  //Ready/Valid Signalling flag (LOCAL)
  assign fifo_pf_ready = ~(fifo_pf_full);
  //--------------------------------------------------------------------------------------------------------------------------------------------
  
  //FIFO for each input port 
  genvar i;

  generate
    for( i = 0; i < PARAM_NUM_LANES; i = i + 1 ) begin: router_inp_fifos
      
      if( PARAM_VALID_ROUTE[i] ) begin
        //
        if(i == local) begin
          //local
          sync_fifo #(
            .PARAM_CLKGATE_EN(PARAM_CLKGATE_EN),
            .DATA_WIDTH(PARAM_PKT_SIZE),
            .ADDR_WIDTH(PARAM_PFFIFO_ADDR_WIDTH),
            .FIFO_DEPTH(PARAM_PFFIFO_DEPTH),
            .HEAD_ROOM(PARAM_PFFIFO_HEAD_ROOM),
            .HYST_GAP(PARAM_PFFIFO_HYST_GAP)
          ) inst_fifo_pf
          (
            .rst_n(rst_n),
            .clk(clk_gated_rtr),
            .wr_enable(fifo_pf_wr_en),
            .rd_enable(fifo_pf_rd_en),
            .empty(fifo_pf_empty),
            .full(fifo_pf_full),
            .afull_hys(), 
            .rd_data(fifo_pf_rddata),
            .wr_data(fifo_pf_wrdata),  
            .count(fifo_pf_count),
            .clk_gate_cond(~((fifo_pf_rd_en && !(fifo_pf_empty)) || (fifo_pf_wr_en && !(fifo_pf_full)))) //--ensure correct full signal used
          );
        end
        else begin
          //
          sync_fifo #(
            .PARAM_CLKGATE_EN(PARAM_CLKGATE_EN),
            .DATA_WIDTH(PARAM_PKT_SIZE),
            .ADDR_WIDTH(PARAM_IFFIFO_ADDR_WIDTH),
            .FIFO_DEPTH(PARAM_IFFIFO_DEPTH),
            .HEAD_ROOM(PARAM_IFFIFO_HEAD_ROOM),
            .HYST_GAP(PARAM_IFFIFO_HYST_GAP)
          ) inst_fifo_if
          (
            .rst_n(rst_n),
            .clk(clk_gated_rtr),
            .wr_enable(fifo_if_wr_en[i-1]),
            .rd_enable(fifo_if_rd_en[i-1]),
            .empty(fifo_if_empty[i-1]),
            .full(fifo_if_full[i-1]),
            .afull_hys(fifo_if_afull_hys[i-1]), 
            .rd_data(fifo_if_rddata[(i-1)*PARAM_PKT_SIZE +: PARAM_PKT_SIZE]),
            .wr_data(fifo_if_wrdata[(i-1)*PARAM_PKT_SIZE +: PARAM_PKT_SIZE]),  
            .count(fifo_if_count[(i-1)*(PARAM_IFFIFO_ADDR_WIDTH+1) +: (PARAM_IFFIFO_ADDR_WIDTH+1)]),
            .clk_gate_cond(~((fifo_if_rd_en[i-1] && !(fifo_if_empty[i-1])) || (fifo_if_wr_en[i-1] && !(fifo_if_full[i-1])))) //--ensure correct full (cannot use almost_full)
          );  
        end
      end
      else begin
        //
        if(i == local) begin
          //Force outputs to default state
          assign fifo_pf_empty = 1'b1;            //To avoid reads(s) - Grant Req
          assign fifo_pf_full = 1'b1;             //To avoid write(s)
          assign fifo_pf_rddata = {PARAM_PKT_SIZE{1'b0}};
          assign fifo_pf_count = {PARAM_PFFIFO_ADDR_WIDTH+1{1'b0}};
        end
        else begin
          //Force outputs to default state
          assign fifo_if_empty[i-1] = 1'b1;      //To avoid reads(s) - Grant Req
          assign fifo_if_full[i-1] = 1'b1;       //To avoid write(s)
          assign fifo_if_afull_hys[i-1] = 1'b1;  //To avoid write(s)--
          assign fifo_if_rddata[(i-1)*PARAM_PKT_SIZE +: PARAM_PKT_SIZE] = {PARAM_PKT_SIZE{1'b0}};
          assign fifo_if_count[(i-1)*(PARAM_IFFIFO_ADDR_WIDTH+1) +: (PARAM_IFFIFO_ADDR_WIDTH+1)] = {PARAM_IFFIFO_ADDR_WIDTH+1{1'b0}};
        end
      end
    end
  endgenerate

  //Round-Robin Arbiter - High Priority For LSB [Down,Up,West,South,East,North,Local] (Avoid Requests for Empty FIFO case - Also ensures that simultaneous read/write is Ok as count is 2 for that)
  always@(*) begin
    for(k=0; k < PARAM_NUM_LANES; k=k+1) begin
      if(k == local) begin
        request_access[k] = ( ~(fifo_pf_empty) & ~(fifo_pf_rd_en==1 && fifo_pf_count<=1) ) & (~stall_router);
      end
      else begin
        request_access[k] = ((~fifo_if_empty[k-1]) & (~(fifo_if_rd_en[k-1]==1 && (((fifo_if_count>>((k-1)*(PARAM_IFFIFO_ADDR_WIDTH+1)))&{(PARAM_IFFIFO_ADDR_WIDTH+1){1'b1}}) <= 1) ))) & (~stall_router);
      end
    end
  end

  //Clocking requirements (Round Robin)
  assign clkreq_rrarb = (|request_access);

  //Module Instance
  round_robin_arbiter #( 
    .NUM_LANES(PARAM_NUM_LANES)
  ) rr_arb
  (
    .rst_n(rst_n),
    .clock(clk_gated_rtr), //give gated clock!
    .req(request_access),
    .gnt(grant_access)
  );

  //Clocking requirements (FIFO read/start router)
  assign clkreq_fiforden_cond = (grant_access != grant_access_delay1cc);
  
  //For decision of empty_fifo read port, delay by 1cc
  //Read from FIFO selected by the grant signal (One Hot)
  always@(posedge clk_gated_rtr or negedge rst_n) begin
    if(~rst_n) begin
      grant_access_delay1cc         <= {PARAM_NUM_LANES{1'b0}};
      {fifo_if_rd_en,fifo_pf_rd_en} <= {PARAM_NUM_LANES{1'b0}};
    end
    else begin
      grant_access_delay1cc         <= grant_access;
      {fifo_if_rd_en,fifo_pf_rd_en} <= grant_access;
    end
  end
  
  //Read is valid always - Empty FIFO request is never initiated
  assign packet_inp_valid = {fifo_if_rd_en,fifo_pf_rd_en} & grant_access_delay1cc;

  //A valid packet is available
  assign pkt_avail_valid = |(packet_inp_valid);

  //Clocking requirements (PKT_AVAIL)
  assign clkreq_pktavlroute_cond = ( pkt_avail_fr_route != ((stall_router & pkt_avail_fr_route) || ((~stall_router) & latch_router_buffer) || (pkt_avail_valid & (~stall_router))) );
  
  always@(posedge clk_gated_rtr or negedge rst_n) begin
    if(~rst_n) begin
      pkt_avail_fr_route <= 1'b0;
    end
    else if( (stall_router & pkt_avail_fr_route) || ((~(stall_router) & latch_router_buffer))) begin //Retains data in router_buffer till stalling active (for both buffer packet & packet in temp buffer)
      pkt_avail_fr_route <= 1'b1; 
    end
    else if( pkt_avail_valid & ~(stall_router) )begin
      pkt_avail_fr_route <= 1'b1;
    end
    else begin
      pkt_avail_fr_route <= 1'b0;
    end
  end 
  
  //Select correct fifo for packet reading [One_hot Check]
  always@(*) begin
    mux_packet_inp_fifo = {PARAM_PKT_SIZE{1'b0}};
    for(k=0; k < PARAM_NUM_LANES; k=k+1) begin
      if( packet_inp_valid[k] == 1 ) begin
        if(k == local) begin
          mux_packet_inp_fifo = fifo_pf_rddata;
        end
        else begin
          mux_packet_inp_fifo = (fifo_if_rddata>>((k-1)*PARAM_PKT_SIZE)) & {(PARAM_PKT_SIZE){1'b1}};  
        end 
      end
    end
  end

  //Clocking requirements(Router Buffer)
  assign clkreq_routerbuff_cond = (pkt_avail_valid || (~(stall_router) & latch_router_buffer));
  
  //Save to router_buffer for processing
  always@(posedge clk_gated_rtr or negedge rst_n) begin
    if(~rst_n) begin
      router_buffer <= {PARAM_PKT_SIZE{1'b0}};
      temp_router_buffer <= {PARAM_PKT_SIZE{1'b0}};
      latch_router_buffer <= 1'b0;
    end
    else if(pkt_avail_valid & ~(stall_router)) begin
      router_buffer <= mux_packet_inp_fifo;
      temp_router_buffer <= {PARAM_PKT_SIZE{1'b0}};
      latch_router_buffer <= 1'b0;
    end
    else if(pkt_avail_valid & stall_router) begin //only if stalled before reaching output write_en (some packet in router)
      temp_router_buffer <= mux_packet_inp_fifo; //Latch to a temporary buffer to avoid loss
      latch_router_buffer <= 1'b1;
    end
    else if(~(stall_router) & latch_router_buffer) begin //switch to temp buffer
      router_buffer <= temp_router_buffer;
      latch_router_buffer <= 1'b0;
    end
  end
  
  //Insert Clock gate (Router)
  assign clkreq_inpfifos_cond  = fifo_pf_wr_en | fifo_pf_rd_en | (|fifo_if_wr_en) | (|fifo_if_rd_en);
  assign clkreq_outfifos_cond  = fifo_pt_rd_en | fifo_gbg_rd_en | fifo_gbg_wr_en | (|fifo_it_rd_en) | (|fifo_rout_wr_en);

  assign cg_rtr_cond = ~(clkreq_rrarb || clkreq_fiforden_cond || clkreq_pktavlroute_cond || clkreq_routerbuff_cond || clkreq_ddlckcnt_cond || clkreq_inpfifos_cond || clkreq_outfifos_cond);
  //  
  clockgate_cell #( .PARAM_CLKGATE_EN(PARAM_CLKGATE_EN) )
  cg_rtr
  (
    .rst_n(rst_n),
    .clk_i(clk),
    .gate_cond(cg_rtr_cond),
    .clk_o(clk_gated_rtr)
  );

  //-------------- 
  
  //Decide routing direction
  assign x_delta = $signed(router_buffer[(PARAM_PKT_SIZE-1)-:PARAM_XYZ_DELTASIZE]);
  assign y_delta = $signed(router_buffer[(PARAM_PKT_SIZE-PARAM_XYZ_DELTASIZE-1)-:PARAM_XYZ_DELTASIZE]);
  assign z_delta = $signed(router_buffer[(PARAM_PKT_SIZE-(2*PARAM_XYZ_DELTASIZE)-1)-:PARAM_XYZ_DELTASIZE]);
  
  //Update new X_Delta
  always@(*) begin
    (*parallel_case*)
    case(x_upd_muxsel)
      2'd0: x_delta_upd = $unsigned(x_delta);
      2'd1: x_delta_upd = $unsigned(x_delta+1);
      2'd2: x_delta_upd = $unsigned(x_delta-1);
      default: x_delta_upd = $unsigned(x_delta);
    endcase
  end

  //Update new Y_Delta
  always@(*) begin
    (*parallel_case*)
    case(y_upd_muxsel)
      2'd0: y_delta_upd = $unsigned(y_delta);
      2'd1: y_delta_upd = $unsigned(y_delta+1);
      2'd2: y_delta_upd = $unsigned(y_delta-1);
      default: y_delta_upd = $unsigned(y_delta);
    endcase
  end

  //Update new Z_Delta
  always@(*) begin
    (*parallel_case*)
    case(z_upd_muxsel)
      2'd0: z_delta_upd = $unsigned(z_delta);
      2'd1: z_delta_upd = $unsigned(z_delta+1);
      2'd2: z_delta_upd = $unsigned(z_delta-1);
      default: z_delta_upd = $unsigned(z_delta);
    endcase
  end

  //-------------- 
  
  //Stall if at the time of routing (pkt in routing buffer) output FIFO is ~(READY)
  assign stall_cond = pkt_avail_fr_route & PARAM_VALID_ROUTE[routing_direction] & (~fifo_rout_ready[routing_direction]);
  assign stall_router = stall_cond & ~(deadlock_active & ~fifo_gbg_full); //clear for 1cc in case of deadlock--only if fifo has space else stuck
  
  //Input to FIFO
  assign pkt_routed = {x_delta_upd, y_delta_upd, z_delta_upd, router_buffer[PARAM_PKT_SIZE-(3*PARAM_XYZ_DELTASIZE)-1:0]};

  generate
    for( j = 0; j < PARAM_NUM_LANES; j = j + 1 ) begin: router_out_fifos

      //active condition: Route if output is available
      assign fifo_rout_wr_en[j] = (routing_direction == j) && (pkt_avail_fr_route & PARAM_VALID_ROUTE[j] & fifo_rout_ready[j]);

      //FIFO(s) for outputs (Only VALID Ones)
      if(j == local) begin
        //
        assign fifo_rout_ready[j] = ~(fifo_pt_full);
        //
        assign fifo_pt_ready = ~(fifo_pt_empty);
        
        if( PARAM_VALID_ROUTE[j] ) begin
          //FWFT
          sync_fifo #(
            .PARAM_CLKGATE_EN(PARAM_CLKGATE_EN),
            .DATA_WIDTH(PARAM_PKT_SIZE),
            .ADDR_WIDTH(PARAM_PTFIFO_ADDR_WIDTH),
            .FIFO_DEPTH(PARAM_PTFIFO_DEPTH),
            .HEAD_ROOM(PARAM_PTFIFO_HEAD_ROOM),
            .HYST_GAP(PARAM_PTFIFO_HYST_GAP)
          ) inst_fifo_pt
          (
            .rst_n(rst_n),
            .clk(clk_gated_rtr),
            .wr_enable(fifo_rout_wr_en[j]),
            .rd_enable(fifo_pt_rd_en),
            .empty(fifo_pt_empty),
            .full(fifo_pt_full),
            .afull_hys(), 
            .rd_data(fifo_pt_rddata),
            .wr_data(pkt_routed & {PARAM_PKT_SIZE{fifo_rout_wr_en[j]}}), //DataGated
            .count(fifo_pt_count),
            .clk_gate_cond(~((fifo_pt_rd_en && !(fifo_pt_empty)) || (fifo_rout_wr_en[j] && !(fifo_pt_full)))) //--ensure correct full signal used
          );
          //
        end
        else begin
          //Force outputs to default state
          assign fifo_pt_empty = 1'b1;
          assign fifo_pt_full = 1'b1;
          assign fifo_pt_rddata = {PARAM_PKT_SIZE{1'b0}};
          assign fifo_pt_count = {PARAM_PTFIFO_ADDR_WIDTH+1{1'b0}};
        end
      end
      else begin
        //
        assign fifo_rout_ready[j] = ~(fifo_it_full[j-1]);
        //
        assign fifo_it_ready[j-1] = ~(fifo_it_empty[j-1]);
        
        if( PARAM_VALID_ROUTE[j] ) begin
          //FWFT
          sync_fifo #(
            .PARAM_CLKGATE_EN(PARAM_CLKGATE_EN),
            .DATA_WIDTH(PARAM_PKT_SIZE),
            .ADDR_WIDTH(PARAM_ITFIFO_ADDR_WIDTH),
            .FIFO_DEPTH(PARAM_ITFIFO_DEPTH),
            .HEAD_ROOM(PARAM_ITFIFO_HEAD_ROOM),
            .HYST_GAP(PARAM_ITFIFO_HYST_GAP)
          ) inst_fifo_it
          (
            .rst_n(rst_n),
            .clk(clk_gated_rtr),
            .wr_enable(fifo_rout_wr_en[j]),
            .rd_enable(fifo_it_rd_en[j-1]),
            .empty(fifo_it_empty[j-1]),
            .full(fifo_it_full[j-1]),
            .afull_hys(), 
            .rd_data(fifo_it_rddata[(j-1)*PARAM_PKT_SIZE +: PARAM_PKT_SIZE]),
            .wr_data(pkt_routed & {PARAM_PKT_SIZE{fifo_rout_wr_en[j]}}),  //DataGated
            .count(fifo_it_count[(j-1)*(PARAM_ITFIFO_ADDR_WIDTH+1) +: (PARAM_ITFIFO_ADDR_WIDTH+1)]),
            .clk_gate_cond(~((fifo_it_rd_en[j-1] && !(fifo_it_empty[j-1])) || (fifo_rout_wr_en[j] && !(fifo_it_full[j-1])))) //--ensure correct full signal used
          );
          //
        end
        else  begin
          //Force outputs to default state
          assign fifo_it_empty[j-1] = 1'b1;
          assign fifo_it_full[j-1] = 1'b1;
          assign fifo_it_rddata[(j-1)*PARAM_PKT_SIZE +: PARAM_PKT_SIZE] = {PARAM_PKT_SIZE{1'b0}};
          assign fifo_it_count[(j-1)*(PARAM_ITFIFO_ADDR_WIDTH+1) +: (PARAM_ITFIFO_ADDR_WIDTH+1)] = {PARAM_ITFIFO_ADDR_WIDTH+1{1'b0}};
        end
      end
    end
  endgenerate

//-------------- 
//Deadlock Counter Logic

//MSB set means counter expired (Adjust width of counter by RV)
always@(*) begin
  deadlock_active = cnt_ddlck_cyc[PARAM_DDLCK_MSB]; //default
  //
  (*parallel_case*)
  case(ddlck_detect_msb_mux) 
    3'd0: deadlock_active = cnt_ddlck_cyc[PARAM_DDLCK_MSB];
    3'd1: deadlock_active = cnt_ddlck_cyc[PARAM_DDLCK_MSB-1];
    3'd2: deadlock_active = cnt_ddlck_cyc[PARAM_DDLCK_MSB-2];
    3'd3: deadlock_active = cnt_ddlck_cyc[PARAM_DDLCK_MSB-3];
    3'd4: deadlock_active = cnt_ddlck_cyc[PARAM_DDLCK_MSB-4];
    3'd5: deadlock_active = cnt_ddlck_cyc[PARAM_DDLCK_MSB-5];
    3'd6: deadlock_active = cnt_ddlck_cyc[PARAM_DDLCK_MSB-6];
    3'd7: deadlock_active = cnt_ddlck_cyc[PARAM_DDLCK_MSB-7];
  endcase
end

//Clocking requirements (DEADLOCK_COUNTER)
assign clkreq_ddlckcnt_cond = (|cnt_ddlck_cyc) || (stall_router & ddlck_detect_en);
  
always@(posedge clk_gated_rtr or negedge rst_n) begin
  if(~rst_n) begin
    cnt_ddlck_cyc <= {PARAM_DDLCK_MSB+1{1'b0}};
  end
  else if(stall_router & ddlck_detect_en) begin
    cnt_ddlck_cyc <= cnt_ddlck_cyc + 1;
  end
  else begin
    cnt_ddlck_cyc <= {PARAM_DDLCK_MSB+1{1'b0}};
  end 
end

//
assign fifo_gbg_wr_en = deadlock_active & stall_cond; //packet will be lost in case FIFO is FULL, if stall_cond clears in same cc as deadloack_active, dont write packet to gbg_fifo (otherwise duplication)
assign fifo_gbg_ready = ~fifo_gbg_empty; //Non-empty garbage fifo

//Garbage FIFO (Store packets causing stall)-Same size as interconnect fifo
sync_fifo #(
  .PARAM_CLKGATE_EN(PARAM_CLKGATE_EN),
  .DATA_WIDTH(PARAM_PKT_SIZE),
  .ADDR_WIDTH(PARAM_ITFIFO_ADDR_WIDTH),
  .FIFO_DEPTH(PARAM_ITFIFO_DEPTH),
  .HEAD_ROOM(PARAM_ITFIFO_HEAD_ROOM),
  .HYST_GAP(PARAM_ITFIFO_HYST_GAP)
) inst_fifo_gbg
(
  .rst_n(rst_n),
  .clk(clk_gated_rtr),
  .wr_enable(fifo_gbg_wr_en),
  .rd_enable(fifo_gbg_rd_en),
  .empty(fifo_gbg_empty),
  .full(fifo_gbg_full),
  .afull_hys(), 
  .rd_data(fifo_gbg_rddata),
  .wr_data(router_buffer & {PARAM_PKT_SIZE{fifo_gbg_wr_en}}),  //DataGated
  .count(fifo_gbg_count),
  .clk_gate_cond(~((fifo_gbg_rd_en && !(fifo_gbg_empty)) || (fifo_gbg_wr_en && !(fifo_gbg_full)))) //--ensure correct full signal used
);

//-------------- 
//Routing Direction Algorithm
generate
  if(PARAM_DYNAMIC_EN == 1) begin
    //DYNAMIC XYZ
    //
    assign temp_x_dir = (x_delta > 0) ? east : west;
    assign temp_y_dir = (y_delta > 0) ? south : north;
    assign temp_z_dir = (z_delta > 0) ? up : down;
    assign tempx_upd_muxsel = (x_delta > 0) ? 2'd2 : 2'd1;
    assign tempy_upd_muxsel = (y_delta > 0) ? 2'd2 : 2'd1;
    assign tempz_upd_muxsel = (z_delta > 0) ? 2'd2 : 2'd1;
    //
    always@(*) begin
      routing_direction = local;
      x_upd_muxsel = 2'd0;
      y_upd_muxsel = 2'd0;
      z_upd_muxsel = 2'd0;
      //
      if(x_delta == 0 && y_delta == 0 && z_delta == 0) begin    //Dont check congestion - as must travel in LOCAL Direction
        routing_direction = local;
      end
      else if(x_delta == 0 && y_delta == 0) begin   //Dont check congestion - as must travel in Z Direction
        if(z_delta > 0) begin 
          routing_direction = up;
          z_upd_muxsel = 2'd2; //Subtract
        end
        else if(z_delta < 0) begin
          routing_direction = down;
          z_upd_muxsel = 2'd1; //Add
        end
      end  
      else if(x_delta == 0 && z_delta == 0) begin   //Dont check congestion - as must travel in Y Direction
        if(y_delta > 0) begin
          routing_direction = south;
          y_upd_muxsel = 2'd2; //Subtract
        end
        else if(y_delta < 0) begin
          routing_direction = north;
          y_upd_muxsel = 2'd1; //Add
        end
      end
      else if(y_delta == 0 && z_delta == 0) begin   //Dont check congestion - as must travel in X Direction
        if(x_delta > 0) begin
          routing_direction = east;
          x_upd_muxsel = 2'd2; //Subtract
        end
        else if(x_delta < 0) begin
          routing_direction = west;
          x_upd_muxsel = 2'd1; //Add
        end
      end
      else if(x_delta == 0) begin       //YDelta, ZDelta both Non-zero
        if( !fifo_rout_ready[temp_y_dir] && fifo_rout_ready[temp_z_dir] ) begin // Z ready, Y blocked
          routing_direction = temp_z_dir;
          z_upd_muxsel = tempz_upd_muxsel;
        end
        else begin                      //Y ready, or both ready, or both blocked → fall back to Y
          routing_direction = temp_y_dir;
          y_upd_muxsel = tempy_upd_muxsel;
        end
      end
      else if(y_delta == 0) begin       //XDelta, ZDelta both Non-zero
        if( !fifo_rout_ready[temp_x_dir] && fifo_rout_ready[temp_z_dir] ) begin // Z ready, X blocked
          routing_direction = temp_z_dir;
          z_upd_muxsel = tempz_upd_muxsel;
        end
        else begin                      //X ready, or both ready, or both blocked → fall back to X
          routing_direction = temp_x_dir;
          x_upd_muxsel = tempx_upd_muxsel;
        end
      end  
      else if(z_delta == 0) begin       //XDelta, YDelta both Non-zero
        if( !fifo_rout_ready[temp_x_dir] && fifo_rout_ready[temp_y_dir] ) begin // Y ready, X blocked
          routing_direction = temp_y_dir;
          y_upd_muxsel = tempy_upd_muxsel;
        end
        else begin                      //X ready, or both ready, or both blocked → fall back to X
          routing_direction = temp_x_dir;
          x_upd_muxsel = tempx_upd_muxsel;
        end
      end
      else begin                        //XDelta, YDelta, ZDelta Non-zero
        (*parallel_case*)
        casez({ fifo_rout_ready[temp_x_dir], fifo_rout_ready[temp_y_dir], fifo_rout_ready[temp_z_dir] })
          //100-111
          3'b1??: begin
            routing_direction = temp_x_dir;
            x_upd_muxsel = tempx_upd_muxsel;
          end
          //010-011
          3'b01?: begin
            routing_direction = temp_y_dir;
            y_upd_muxsel = tempy_upd_muxsel;
          end
          //001
          3'b001: begin //Z Ready Only
            routing_direction = temp_z_dir;
            z_upd_muxsel = tempz_upd_muxsel;
          end
          //All other cases
          default: begin 
            routing_direction = temp_x_dir;
            x_upd_muxsel = tempx_upd_muxsel;
          end
        endcase
      end
    end
  end
  else begin  
    //Fixed XYZ Routing
    //unused
    assign temp_x_dir = 3'd0;
    assign temp_y_dir = 3'd0;
    assign temp_z_dir = 3'd0;
    assign tempx_upd_muxsel = 2'd0;
    assign tempy_upd_muxsel = 2'd0;
    assign tempz_upd_muxsel = 2'd0;
    //
    always@(*) begin
      routing_direction = local;
      x_upd_muxsel = 2'd0;
      y_upd_muxsel = 2'd0;
      z_upd_muxsel = 2'd0;
      if(x_delta == 0 && y_delta == 0 && z_delta == 0) begin
        routing_direction = local;
      end
      else if(x_delta > 0) begin
        routing_direction = east;
        x_upd_muxsel = 2'd2; //Subtract
      end
      else if(x_delta < 0) begin
        routing_direction = west;
        x_upd_muxsel = 2'd1; //Add
      end
      else if(y_delta > 0) begin
        routing_direction = south;
        y_upd_muxsel = 2'd2; //Subtract
      end
      else if(y_delta < 0) begin
        routing_direction = north;
        y_upd_muxsel = 2'd1; //Add
      end
      else if(z_delta > 0) begin
        routing_direction = up;
        z_upd_muxsel = 2'd2; //Subtract
      end
      else if(z_delta < 0) begin
        routing_direction = down;
        z_upd_muxsel = 2'd1; //Add
      end
    end
  end
endgenerate

//--------------
endmodule