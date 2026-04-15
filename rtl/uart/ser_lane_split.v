// Serial Lane Splitter - TX Traffic to multiple independant serial lanes 
// Project: SparkRV
// Developer: Sameed Sohail
// Parameter (DATA_BITS_LEN) should be completely divisible by (NUM_SER_LANES)
// Parameter (NUM_SER_LANES) should be at least 1 

module ser_lane_split #(
    parameter WIDTH_MAX_CCPB = 3, //Supports 1,3-7 cc_per_bit
    parameter NUM_SER_LANES = 4,
    parameter DATA_BITS_LEN = 44
)
(
    input rst_n,
    input clk,
    input [WIDTH_MAX_CCPB-1:0] cc_per_bit,
    input [DATA_BITS_LEN-1:0] din,
    input en,                       //1cc
    output [NUM_SER_LANES-1:0] txd,
    output txd_ready
);

//-----------------------------------------
localparam DATABITS_PER_LANE = DATA_BITS_LEN/NUM_SER_LANES;
//-----------------------------------------
wire [NUM_SER_LANES-1:0] txd_ready_tmp;
//
genvar i;
//------------------------------------------

assign txd_ready = &(txd_ready_tmp); //All should be ready at sametime (As all are syncronized)

generate
    //
    for( i = 0; i < NUM_SER_LANES; i = i + 1 ) begin: ser_lane_splitter
        //Transmitter Module
        uart_send #(
            .WIDTH_MAX_CCPB(WIDTH_MAX_CCPB),
            .DATA_BITS_LEN(DATABITS_PER_LANE)
        ) u_tx_inst (
            .rst_n(rst_n),
            .clk(clk),
            .cc_per_bit(cc_per_bit),
            .din(din[((i+1)*DATABITS_PER_LANE)-1:i*DATABITS_PER_LANE]),
            .en(en),
            .txd(txd[i]),
            .txd_ready(txd_ready_tmp[i])
        );
    end
    //
endgenerate

endmodule