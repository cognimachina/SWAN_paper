// Serial Lane Merge - Merge RX Traffic from multiple independant serial lanes 
// Project: SparkRV
// Developer: Sameed Sohail
// Parameter (DATA_BITS_LEN) should be completely divisible by (NUM_SER_LANES)
// Parameter (NUM_SER_LANES) should be at least 1
// NOTE: Minimum gap between enable for one_event(DATA_BITS_LEN) to next_event(DATA_BITS_LEN) should be at least 5CC on the TX side

module ser_lane_merge #(
    parameter WIDTH_MAX_CCPB = 3, //Supports 1,3-7 cc_per_bit
    parameter NUM_SER_LANES = 4,
    parameter DATA_BITS_LEN = 44
)
(
    input rst_n,
    input clk,
    input [WIDTH_MAX_CCPB-1:0] cc_per_bit,
    input [NUM_SER_LANES-1:0] rxd,
    output reg [DATA_BITS_LEN-1:0] rxd_data = {DATA_BITS_LEN{1'b0}},
    output reg rxd_ready = 1'b0,
    output reg rxd_merge_err = 1'b0, //error in merging lanes
    output clkreq_umerge_cond
);

//-------------------------------------------------------------------------------------------

//get bits of the bus
function integer clogb2;
  input integer value;
  integer i;
  begin
    clogb2 = 0;
    for(i = 0; 2**i < value; i = i + 1) begin
        clogb2 = i + 1;
    end
  end
endfunction

//-------------------------------------------------------------------------------------------
localparam DATABITS_PER_LANE = DATA_BITS_LEN/NUM_SER_LANES;
//
localparam SM_MRG_IDLE = 1'b0, SM_MRG_WAIT = 1'b1;
//
localparam integer WIDTH_DB = clogb2((DATABITS_PER_LANE+2)+1);
localparam integer WIDTH_PRODUCT = WIDTH_MAX_CCPB + WIDTH_DB;
localparam integer WIDTH_TIMEOUT = WIDTH_PRODUCT - 1; 
//-------------------------------------------------------------------------------------------
//
//Timeout window from any bit going high in rx_ready_tmp (Receiver syncronization error of max 2cc)
wire [WIDTH_DB-1:0] frm_width;
wire [WIDTH_PRODUCT-1:0] prod_bits;
wire [WIDTH_TIMEOUT-1:0] timeout_cc;
//
assign frm_width = DATABITS_PER_LANE + 2; //frame(with start,stop)
assign prod_bits = frm_width * cc_per_bit; //Full frame TX time
assign timeout_cc = prod_bits[WIDTH_PRODUCT-1:1]; //Half frame TX time;
//
wire [DATA_BITS_LEN-1:0] rx_data_tmp; 
wire [NUM_SER_LANES-1:0] rx_ready_tmp;
//
genvar i;
//
reg [NUM_SER_LANES-1:0] rx_ready_latch = {NUM_SER_LANES{1'b0}};
//
reg fsm_merge = 1'b0;
reg [31:0] cnt_32b = 32'd0;
wire clear_latch;
//
wire [NUM_SER_LANES-1:0] clkreq_urx_cond;    //clock active for uart_receive (per lane)
wire [NUM_SER_LANES-1:0] clkreq_reg_cond;    //clock active for reg/flags (per lane)
wire clkreq_fsm_cond;                        //clock active for merge fsm
//
//------------------------------------------
//Clocking requirements(serial merge)
// - enable clock when any lane is active (clkreq_urx_cond)
// - when any merge/register logic needs it
// - and immediately when any lane's rxd goes low to catch start bits
assign clkreq_umerge_cond = clkreq_fsm_cond ||
                            (|clkreq_reg_cond) ||
                            (|clkreq_urx_cond) ||
                            (|(~rxd));
//------------------------------------------

generate
    //
    for( i = 0; i < NUM_SER_LANES; i = i + 1 ) begin: ser_lane_merger
        //Receiver Module
        uart_receive #(
            .WIDTH_MAX_CCPB(WIDTH_MAX_CCPB),
            .DATA_BITS_LEN(DATABITS_PER_LANE)
        ) uart_rx_inst (
            .rst_n(rst_n),
            .clk(clk),
            .cc_per_bit(cc_per_bit),
            .rxd(rxd[i]),
            .rxd_data(rx_data_tmp[((i+1)*DATABITS_PER_LANE)-1:i*DATABITS_PER_LANE]),
            .rxd_ready(rx_ready_tmp[i]),
            .clkreq_urx_cond(clkreq_urx_cond[i])
        );

        //Latch data in registers
        always@(posedge clk or negedge rst_n) begin
            if(~rst_n) begin
                rxd_data[((i+1)*DATABITS_PER_LANE)-1:i*DATABITS_PER_LANE] <= {DATABITS_PER_LANE{1'b0}};
            end
            else if(rx_ready_tmp[i]) begin
                rxd_data[((i+1)*DATABITS_PER_LANE)-1:i*DATABITS_PER_LANE] <= rx_data_tmp[((i+1)*DATABITS_PER_LANE)-1:i*DATABITS_PER_LANE];
            end
        end

        //Latch rx_ready for FSM till all arrive
        always@(posedge clk or negedge rst_n) begin
            if(~rst_n) begin
                rx_ready_latch[i] <= 1'b0;
            end
            else if(clear_latch) begin
                rx_ready_latch[i] <= 1'b0;
            end
            else if(rx_ready_tmp[i]) begin
                rx_ready_latch[i] <= 1'b1;
            end
        end

        //Clocking requirements(Register/FlagLatch)
        assign clkreq_reg_cond[i] = rx_ready_tmp[i] || clear_latch;
        //    
    end
    //
endgenerate

//------------------------------------------

//clear latch registers (both for timeout & valid completion)
assign clear_latch = (fsm_merge == SM_MRG_WAIT && ( (&rx_ready_latch) || (cnt_32b>=timeout_cc) ) )? 1'b1: 1'b0;

//FSM for RX Lane Merging
always@(posedge clk or negedge rst_n) begin
  if (~rst_n) begin
    fsm_merge <= SM_MRG_IDLE;
    cnt_32b <= 32'd0;
    rxd_ready <= 1'b0;
    rxd_merge_err <= 1'b0;
  end
  else begin
    (*parallel_case*)

    case(fsm_merge)

        SM_MRG_IDLE: begin
            rxd_ready <= 1'b0;
            rxd_merge_err <= 1'b0;
            if( |(rx_ready_tmp) ) begin //any ready is high
                fsm_merge <= SM_MRG_WAIT;
            end
        end

        SM_MRG_WAIT: begin
            if( &(rx_ready_latch) ) begin //all ready received 
                fsm_merge <= SM_MRG_IDLE;
                cnt_32b <= 32'd0;
                rxd_ready <= 1'b1;
            end
            else if( cnt_32b >= timeout_cc ) begin
                fsm_merge <= SM_MRG_IDLE;
                cnt_32b <= 32'd0;
                rxd_ready <= 1'b1;
                rxd_merge_err <= 1'b1;
            end
            else begin
                cnt_32b <= cnt_32b + 32'd1;
            end
        end

    endcase
  end
end

//Clocking requirements(Merge FSM)
assign clkreq_fsm_cond = (fsm_merge!=SM_MRG_IDLE) || (|{rxd_ready,rxd_merge_err}) || (|rx_ready_tmp);
//

//------------------------------------------

endmodule