// UART Send (TX) 
// Project: SparkRV
// Developer: Sameed Sohail
// cc_per_bit = [Clock_Frequency/Required_Baud_Rate] (Ideally clock frequency should be multiple of baud_rate to avoid sampling related glitches)

module uart_send #(
    parameter WIDTH_MAX_CCPB = 3, //Supports 1,3-7 cc_per_bit
    parameter DATA_BITS_LEN = 11
)
(
    input rst_n,
    input clk,
    input [WIDTH_MAX_CCPB-1:0] cc_per_bit,
    input [DATA_BITS_LEN-1:0] din,
    input en,                       //1cc
    output reg txd = 1'b1,
    output reg txd_ready = 1'b1
);

localparam  SM_WAIT = 2'd0,
            SM_TX_1CC = 2'd1,
            SM_TX = 2'd2,
            SM_TX_1 = 2'd3;
//
reg [1:0] fsm_tx = SM_WAIT;
//
reg [WIDTH_MAX_CCPB-1:0] counter_baud = {WIDTH_MAX_CCPB{1'b0}};
reg [31:0] data_bit_count = 32'd0;

always@(posedge clk or negedge rst_n) begin

    if(~rst_n) begin
        fsm_tx <= SM_WAIT;
        txd <= 1'b1;
        txd_ready <= 1'b1;
        counter_baud <= {WIDTH_MAX_CCPB{1'b0}};
        data_bit_count <= 32'd0;
    end
    else begin
        
        (*parallel_case*)
        case(fsm_tx)

            SM_WAIT: begin
                if(txd_ready & en) begin 
                    if( cc_per_bit > 1 ) begin
                        fsm_tx <= SM_TX;
                    end
                    else begin
                        fsm_tx <= SM_TX_1CC;
                    end
                    txd <= 1'b0;    //Start bit
                    txd_ready <= 1'b0;
                end
            end
            
            //1cc per bit special case
            SM_TX_1CC:  begin
                if( data_bit_count > DATA_BITS_LEN ) begin
                    fsm_tx <= SM_WAIT;
                    data_bit_count <= 32'd0;
                    txd_ready <= 1'b1;  //Transmit complete
                end
                else if( data_bit_count == DATA_BITS_LEN ) begin
                    txd <= 1'b1;    //Stop bit
                    data_bit_count <= data_bit_count + 32'd1;    
                end
                else begin
                    txd <= din[data_bit_count]; //Data
                    data_bit_count <= data_bit_count + 32'd1;
                end
            end
        
            SM_TX: begin
                if( counter_baud >= (cc_per_bit-2) ) begin
                    fsm_tx <= SM_TX_1;
                    counter_baud <= {WIDTH_MAX_CCPB{1'b0}};
                end
                else begin
                    counter_baud <= counter_baud + 1'b1;
                end
            end

            SM_TX_1: begin
                if( data_bit_count > DATA_BITS_LEN ) begin
                    fsm_tx <= SM_WAIT;
                    data_bit_count <= 32'd0;
                    txd_ready <= 1'b1;  //Transmit complete
                end
                else if( data_bit_count == DATA_BITS_LEN ) begin
                    fsm_tx <= SM_TX;
                    txd <= 1'b1;    //Stop bit
                    data_bit_count <= data_bit_count + 32'd1;    
                end
                else begin
                    fsm_tx <= SM_TX;
                    txd <= din[data_bit_count]; //Data
                    data_bit_count <= data_bit_count + 32'd1;
                end
            end
        
        endcase    
    end    
end

////////////////////////////////////////////////////////////////////

endmodule
