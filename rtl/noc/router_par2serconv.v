// Interconnect - Parallel to Serial (UART) Converter 
// Fifo_full_signal is with hysteresis (Merge error reporting to PE) 

module router_par2serconv #(
  parameter PARAM_CLKGATE_EN = 1,
  parameter PARAM_CLKINTF_OFF_EN = 1,
  parameter PARAM_PKT_SIZE = 44, // PARAM_XYZ_DELTASIZE(X_Delta)+PARAM_XYZ_DELTASIZE(Y_Delta)+PARAM_XYZ_DELTASIZE(Z_Delta)+32(Payload)-in Bits
  parameter PARAM_XYZ_DELTASIZE = 4,
  parameter WIDTH_MAX_CCPB = 3,
  parameter NUM_SER_LANES = 4,
  parameter PARAM_SERPAYLOAD_FULL = 32'hAAAAAAAA,
  parameter PARAM_SERPAYLOAD_EMPTY = 32'h55555555
)
(
  input rst_n,
  input clk,              //freerunning clock
  input clk_en_intf,      //enable/disable clock from RV
  input clk_force_en2ff,  //force RX clock always on - bypass RX gating
  input [WIDTH_MAX_CCPB-1:0] cc_per_bit,
  output rxd_merge_err,
  //FIFO to interconnect-Output from Router
  input [PARAM_PKT_SIZE-1:0] fifo_tointf_rddata,
  output fifo_tointf_rd_en,
  input fifo_tointf_ready,
  output [NUM_SER_LANES-1:0] txd,
  //FIFO from interconnect-Input to Router
  input [NUM_SER_LANES-1:0] rxd,
  output [PARAM_PKT_SIZE-1:0] fifo_fromintf_wrdata,
  output reg fifo_fromintf_wr_en = 1'b0,
  input fifo_fromintf_ready
);

//--------------------------------------------------------------------------------------------------------------------------------------------

localparam XYZ_DELTA_INVALID = 4'b1000; //-8 [PARAM_XYZ_DELTASIZE]

//SENDER
localparam SM_SER_TX_IDLE = 1'd0,
           SM_SER_TX_LOAD = 1'd1;
//
reg fsm_tx_ser = SM_SER_TX_IDLE;
reg fifo_full_cond = 1'b0;  //FIFO once full remain set till reset throttle received (Noise removal)
//
reg [PARAM_PKT_SIZE-1:0] tx_data = {PARAM_PKT_SIZE{1'b0}};
reg tx_en = 1'b0;
wire txd_ready;
//
wire tx_busy;
//
reg fifo_inp_full_hys_ff = 1'b0;
wire fifo_full_activate_edge;
wire fifo_full_deactivate_edge;
//
wire detect_active_edge;
wire detect_deactive_edge;
//
reg latch_fifo_full_active = 1'b0;
reg latch_fifo_full_deactive = 1'b0;
//
wire valid_full_active_cond;
wire valid_full_deactive_cond;
//
reg clr_latch_active = 1'b0;
reg clr_latch_deactive = 1'b0;
//

//RECEIVER
localparam SM_SER_RX_IDLE = 1'b0,
           SM_SER_RX_CLR = 1'b1;

//
reg fsm_rx_ser = SM_SER_RX_IDLE;      
reg fifo_out_full_reg = 1'b0;        
//
wire [PARAM_PKT_SIZE-1:0] rx_data;
wire rx_ready;
//
wire fifo_out_full_hys;
wire fifo_inp_full_hys;
//
wire clkreq_umerge_cond;
wire clkreq_rxser_cond;
wire cg_rx_cond;
wire clk_gated_rx;
//
wire clkreq_edgedet_cond;
wire clkreq_txser_cond;
wire clkreq_sersplit_cond;
wire cg_tx_cond;
wire clk_gated_tx;
//
//opposite side is available (incl. tx_busy)
wire fifo_out_ready;
//
//
wire clk_active;
//--------------------------------------------------------------------------------------------------------------------------------------------
assign clk_active = (PARAM_CLKINTF_OFF_EN) ? (clk & clk_en_intf) : clk; //Turn off/on from RV
//
//--------------------------------------------------------------------------------------------------------------------------------------------
//For naming ease use ready/valid nomenclature

assign fifo_out_ready = ~(fifo_out_full_hys);
assign fifo_inp_full_hys = ~(fifo_fromintf_ready);

//only read from FIFO once the (TX_FSM is not busy & FIFO_to_INTF is not_empty) 
assign fifo_tointf_rd_en = (fifo_out_ready & fifo_tointf_ready);
//--------------------------------------------------------------------------------------------------------------------------------------------

//Clocking requirements (Edge Detector logic(s))
assign clkreq_edgedet_cond = (fifo_inp_full_hys_ff != fifo_inp_full_hys) || ((clr_latch_active || (fifo_full_deactivate_edge & ~fifo_full_cond)) || detect_active_edge) || (clr_latch_deactive || detect_deactive_edge);
 
//Throttle edge detect (>HighWaterLevel & <LowWaterLevel)
assign fifo_full_activate_edge = ~(fifo_inp_full_hys_ff) & fifo_inp_full_hys;
assign fifo_full_deactivate_edge = fifo_inp_full_hys_ff & ~(fifo_inp_full_hys);

always@(posedge clk_gated_tx or negedge rst_n) begin
  if(~rst_n) begin
    fifo_inp_full_hys_ff <= 1'b0;
  end
  else begin
    fifo_inp_full_hys_ff <= fifo_inp_full_hys;
  end
end

//
assign detect_active_edge = (fifo_full_activate_edge & ~(fifo_full_cond));
assign detect_deactive_edge = (fifo_full_deactivate_edge & fifo_full_cond);
//Clear latches signals once accepted by TX State Machine
assign valid_full_active_cond = detect_active_edge | (latch_fifo_full_active & ~(fifo_full_deactivate_edge & ~fifo_full_cond)); //race condition: possible to send FULL latched packet in next_cc whereas it was to be dropped
assign valid_full_deactive_cond = detect_deactive_edge | latch_fifo_full_deactive; 

always@(posedge clk_gated_tx or negedge rst_n) begin
  if(~rst_n) begin 
    latch_fifo_full_active <= 1'b0;
  end
  else if( clr_latch_active || (fifo_full_deactivate_edge & ~fifo_full_cond) ) begin
    latch_fifo_full_active <= 1'b0;
  end
  else if( detect_active_edge ) begin
    latch_fifo_full_active <= 1'b1;
  end
end

always@(posedge clk_gated_tx or negedge rst_n) begin
  if(~rst_n) begin 
    latch_fifo_full_deactive <= 1'b0;
  end
  else if( clr_latch_deactive ) begin
    latch_fifo_full_deactive <= 1'b0;
  end
  else if( detect_deactive_edge ) begin
    latch_fifo_full_deactive <= 1'b1;
  end
end

//
assign tx_busy = tx_en | ~(txd_ready); //If transmission is active (for data/full/empty packet)

//Clocking requirements (FSM TX Ser)
assign clkreq_txser_cond = (fsm_tx_ser!=SM_SER_TX_IDLE) || (txd_ready && (valid_full_active_cond || valid_full_deactive_cond || fifo_tointf_rd_en));
  
always@(posedge clk_gated_tx or negedge rst_n) begin

  if(~rst_n) begin
    fsm_tx_ser <= SM_SER_TX_IDLE;
    fifo_full_cond <= 1'b0;
    tx_data <= {PARAM_PKT_SIZE{1'b0}};
    tx_en <= 1'b0;
    clr_latch_active <= 1'b0;
    clr_latch_deactive <= 1'b0;
  end
  else begin
    
    (*parallel_case*)
    case(fsm_tx_ser)
      
      SM_SER_TX_IDLE: begin
        if(txd_ready) begin //wait for txd_ready (prev tx to end)
          if(valid_full_active_cond) begin
            fsm_tx_ser <= SM_SER_TX_LOAD;
            fifo_full_cond <= 1'b1;
            tx_data <= {{3{XYZ_DELTA_INVALID}}, PARAM_SERPAYLOAD_FULL};  //Almost Full
            tx_en <= 1'b1;
            clr_latch_active <= 1'b1; //clear once accepted
          end
          else if(valid_full_deactive_cond) begin
            fsm_tx_ser <= SM_SER_TX_LOAD;
            fifo_full_cond <= 1'b0;   
            tx_data <= {{3{XYZ_DELTA_INVALID}}, PARAM_SERPAYLOAD_EMPTY};  //Almost Empty
            tx_en <= 1'b1;
            clr_latch_deactive <= 1'b1; //clear once accepted
          end
          else if(fifo_tointf_rd_en) begin
            fsm_tx_ser <= SM_SER_TX_LOAD;
            tx_data <= fifo_tointf_rddata; //FWFT
            tx_en <= 1'b1;
          end
        end
      end

      SM_SER_TX_LOAD: begin
        fsm_tx_ser <= SM_SER_TX_IDLE;
        tx_en <= 1'b0;
        clr_latch_active <= 1'b0;
        clr_latch_deactive <= 1'b0;
      end
    
    endcase
  end
end

//Clocking requirements (Serial Split)
assign clkreq_sersplit_cond = tx_busy;

//Async Serial Transmitter - Multi-Lane
ser_lane_split #(
  .WIDTH_MAX_CCPB(WIDTH_MAX_CCPB),
  .NUM_SER_LANES(NUM_SER_LANES),
  .DATA_BITS_LEN(PARAM_PKT_SIZE)
) u_ser_split
(
  .rst_n(rst_n),
  .clk(clk_gated_tx),//pass gated clk
  .cc_per_bit(cc_per_bit),
  .din(tx_data),
  .en(tx_en),
  .txd(txd),
  .txd_ready(txd_ready)
);

//Insert Clock gate (TX)
assign cg_tx_cond = ~(clkreq_edgedet_cond || clkreq_txser_cond || clkreq_sersplit_cond);
//
clockgate_cell #( .PARAM_CLKGATE_EN(PARAM_CLKGATE_EN) )
cg_par2ser_tx
(
  .rst_n(rst_n),
  .clk_i(clk_active),
  .gate_cond(cg_tx_cond),
  .clk_o(clk_gated_tx)
);

//--------------------------------------------------------------------------------------------------------------------------------------------

//full in case of full_signal received on serial or if TXD is in the process of transmitting DATA/FULL/EMPTY throttle
assign fifo_out_full_hys = fifo_out_full_reg | (tx_busy | valid_full_active_cond | valid_full_deactive_cond);

//Comes from ser_lane_merge_ser
assign fifo_fromintf_wrdata = rx_data;

//FSM
always@(posedge clk_gated_rx or negedge rst_n) begin

  if(~rst_n) begin
    fsm_rx_ser <= SM_SER_RX_IDLE;
    fifo_fromintf_wr_en <= 1'b0;
    fifo_out_full_reg <= 1'b0;
  end
  else begin
    
    (*parallel_case*)
    case(fsm_rx_ser)

      SM_SER_RX_IDLE: begin
        if( rx_ready & (~rxd_merge_err) ) begin //--NOTE: Merge error reported to RV
          if( rx_data[(PARAM_PKT_SIZE-1)-:(3*PARAM_XYZ_DELTASIZE)] == {3{XYZ_DELTA_INVALID}} ) begin
            if( rx_data[PARAM_PKT_SIZE-(3*PARAM_XYZ_DELTASIZE)-1:0] == PARAM_SERPAYLOAD_FULL )begin
              fifo_out_full_reg <= 1'b1; //Enable
            end
            if( rx_data[PARAM_PKT_SIZE-(3*PARAM_XYZ_DELTASIZE)-1:0] == PARAM_SERPAYLOAD_EMPTY )begin
              fifo_out_full_reg <= 1'b0; //Disable
            end
          end
          else begin
            fsm_rx_ser <= SM_SER_RX_CLR;
            fifo_fromintf_wr_en <= 1'b1;
          end
        end
      end

      SM_SER_RX_CLR: begin
        fsm_rx_ser <= SM_SER_RX_IDLE;
        fifo_fromintf_wr_en <= 1'b0;
      end

    endcase
  end
end

//Clocking requirements(FSM TX Ser)
assign clkreq_rxser_cond = (fsm_rx_ser!=SM_SER_RX_IDLE) || rx_ready;

//Async Serial Receiver - Multi-Lane   
ser_lane_merge #(
  .WIDTH_MAX_CCPB(WIDTH_MAX_CCPB),
  .NUM_SER_LANES(NUM_SER_LANES),
  .DATA_BITS_LEN(PARAM_PKT_SIZE)
) u_ser_merge
(
  .rst_n(rst_n),
  .clk(clk_gated_rx), //pass gated clk
  .cc_per_bit(cc_per_bit),
  .rxd(rxd),
  .rxd_data(rx_data),
  .rxd_ready(rx_ready),
  .rxd_merge_err(rxd_merge_err), //merge error
  .clkreq_umerge_cond(clkreq_umerge_cond)
);

//Insert Clock gate (RX)
//If clk_force_en2ff is asserted, keep RX clock always enabled (bypass gating)
assign cg_rx_cond = ~(clkreq_rxser_cond || clkreq_umerge_cond || clk_force_en2ff);
//
clockgate_cell #( .PARAM_CLKGATE_EN(PARAM_CLKGATE_EN) )
cg_par2ser_rx
(
  .rst_n(rst_n),
  .clk_i(clk_active),
  .gate_cond(cg_rx_cond),
  .clk_o(clk_gated_rx)
);


//--------------------------------------------------------------------------------------------------------------------------------------------

endmodule