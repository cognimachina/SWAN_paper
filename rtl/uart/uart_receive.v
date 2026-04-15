// UART Receive (RX)
// Project: SparkRV
// Developer: Sameed Sohail
// cc_per_bit = [Clock_Frequency/Required_Baud_Rate] (Ideally clock frequency should be multiple of baud_rate to avoid sampling related glitches)

module uart_receive #(
    parameter WIDTH_MAX_CCPB = 3, //Supports 1,3-7 cc_per_bit
    parameter DATA_BITS_LEN = 11
)
(
    input rst_n,
    input clk,
    input [WIDTH_MAX_CCPB-1:0] cc_per_bit,
    input rxd,
    output reg [DATA_BITS_LEN-1:0] rxd_data = {DATA_BITS_LEN{1'b0}},
    output reg rxd_ready = 1'b0,
    output clkreq_urx_cond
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
//
localparam  SM_IDLE = 3'd0,
            SM_RX_1CC = 3'd1,
            SM_START_CHK = 3'd2,
            SM_DATA_WAIT = 3'd3,
            SM_STOP_CHK = 3'd4;
//
//
localparam integer WIDTH_BAUD = WIDTH_MAX_CCPB; 
localparam integer WIDTH_HALFBAUD = WIDTH_MAX_CCPB;
localparam integer WIDTH_PKTCNT = (DATA_BITS_LEN > 1) ? clogb2(DATA_BITS_LEN + 1) : 1; 
//
localparam [WIDTH_PKTCNT-1:0] DATA_LEN_W = DATA_BITS_LEN;
localparam [WIDTH_PKTCNT-1:0] DATA_LEN_W_M1 = DATA_BITS_LEN-1;
//
wire [WIDTH_BAUD-1:0] cc_per_bit_w_m1;
wire [WIDTH_HALFBAUD-1:0] cc_bit_middle;
//
assign cc_per_bit_w_m1 = cc_per_bit-1;
assign cc_bit_middle = (cc_per_bit==1) ? 1 : (cc_per_bit>>1);  //floor(x/2)
//
//-------------------------------------------------------------------------------------------
//
reg [WIDTH_BAUD-1:0] baud_counter = {WIDTH_BAUD{1'b0}};
//
wire tbit_tick;
//
reg [2:0] rxd_sampler = 3'b111;
wire falledge_startbit;
//
reg [2:0] fsm_rx = SM_IDLE;
//
reg [WIDTH_HALFBAUD-1:0] baud_counter_mid = {WIDTH_HALFBAUD{1'b0}};
reg [WIDTH_PKTCNT-1:0] data_bit_count  = {WIDTH_PKTCNT{1'b0}};
//
reg err_start_bit = 1'b0;
reg err_stop_bit = 1'b0;
//
wire uart_rx_framing_err;
//
//------------------------------------------

always@(posedge clk or negedge rst_n) begin
    if(~rst_n) 
        baud_counter <= {WIDTH_BAUD{1'b0}};
    else if ( tbit_tick || (fsm_rx==SM_IDLE && ~falledge_startbit) )
        baud_counter <= {WIDTH_BAUD{1'b0}};
    else
        baud_counter <= baud_counter + 1'b1;
end

assign tbit_tick = (baud_counter == cc_per_bit_w_m1)? 1'b1: 1'b0;

//------------------------------------------

//Double-flip flop to remove meta-stability for async rxd
always@(posedge clk or negedge rst_n) begin
    if(~rst_n) 
        rxd_sampler[1:0] <= 2'b11;
    else
        rxd_sampler[1:0] <= {rxd_sampler[0], rxd};
end

//------------------------------------------
//For edge detection
always@(posedge clk or negedge rst_n) begin
    if(~rst_n) 
        rxd_sampler[2] <= 1'b1;
    else
        rxd_sampler[2] <= rxd_sampler[1];
end

assign falledge_startbit = rxd_sampler[2] & (~rxd_sampler[1]) ? 1'b1: 1'b0;

//------------------------------------------

assign uart_rx_framing_err = err_start_bit | err_stop_bit;

always@(posedge clk or negedge rst_n) begin

    if(~rst_n) begin
        fsm_rx <= SM_IDLE;
        baud_counter_mid <= {WIDTH_HALFBAUD{1'b0}};
        data_bit_count <= {WIDTH_PKTCNT{1'b0}};
        rxd_data <= {DATA_BITS_LEN{1'b0}};
        rxd_ready <= 1'b0;
        err_start_bit <= 1'b0;
        err_stop_bit <= 1'b0;
    end
    else begin
        
        (*parallel_case*)
        case(fsm_rx)

            SM_IDLE: begin
                rxd_ready <= 1'b0;
                //
                err_start_bit <= 1'b0;
                err_stop_bit <= 1'b0;
                //
                if(falledge_startbit) begin
                    rxd_data <= {DATA_BITS_LEN{1'b0}};
                    //
                    if(cc_per_bit > 1) begin
                        fsm_rx <= SM_START_CHK;
                        baud_counter_mid <= 1;
                    end
                    else begin 
                        fsm_rx <= SM_RX_1CC;   
                    end
                end
            end

            //1CC/Bit Scenario
            SM_RX_1CC: begin
                if(tbit_tick) begin
                    if( data_bit_count >= DATA_LEN_W ) begin
                        fsm_rx <= SM_IDLE;
                        data_bit_count <= {WIDTH_PKTCNT{1'b0}};
                        if( rxd_sampler[1] == 1'b1 ) begin //Validate Stop Bit
                            rxd_ready <= 1'b1; 
                        end
                        else begin
                            err_stop_bit <= 1'b1;
                        end
                    end
                    else begin
                        if( DATA_LEN_W == 1 ) begin
                            rxd_data <= rxd_sampler[1];
                        end
                        else begin
                            rxd_data <= {rxd_sampler[1], rxd_data[DATA_BITS_LEN-1:1]};
                        end                       
                        data_bit_count <= data_bit_count + 1'b1;  
                    end
                end
            end

            SM_START_CHK: begin
                //
                if(tbit_tick && ~(baud_counter_mid == cc_bit_middle) ) begin
                    baud_counter_mid <= {WIDTH_HALFBAUD{1'b0}};
                    fsm_rx <= SM_DATA_WAIT;    
                end
                else begin
                    baud_counter_mid <= baud_counter_mid + 1'b1;
                end
                //
                if( baud_counter_mid == cc_bit_middle ) begin
                    //Start bit error has priority over tbit_tick
                    if( rxd_sampler[1] != 0 ) begin //Start-bit isnt low(0) at middle -once check
                        baud_counter_mid <= {WIDTH_HALFBAUD{1'b0}};
                        fsm_rx <= SM_IDLE;
                        err_start_bit <= 1'b1;  
                    end
                    else if(tbit_tick) begin
                        fsm_rx <= SM_DATA_WAIT;
                        baud_counter_mid <= {WIDTH_HALFBAUD{1'b0}};    
                    end
                end
            end

            SM_DATA_WAIT: begin
                //
                if( tbit_tick ) begin
                    baud_counter_mid <= {WIDTH_HALFBAUD{1'b0}}; 
                    //
                    if( data_bit_count >= DATA_LEN_W_M1 ) begin
                        fsm_rx <= SM_STOP_CHK;
                        data_bit_count <= {WIDTH_PKTCNT{1'b0}};           
                    end
                    else begin
                        data_bit_count <= data_bit_count + 1'b1;
                    end    
                end
                else begin
                    baud_counter_mid <= baud_counter_mid + 1'b1;
                end
                //Sample Data at the Middle
                if( baud_counter_mid == cc_bit_middle ) begin
                    if( DATA_LEN_W == 1 ) begin
                        rxd_data <= rxd_sampler[1];
                    end
                    else begin
                        rxd_data <= {rxd_sampler[1], rxd_data[DATA_BITS_LEN-1:1]};
                    end                    
                end
            end

            SM_STOP_CHK: begin
                //
                baud_counter_mid <= baud_counter_mid + 1'b1;
                //
                if( baud_counter_mid == cc_bit_middle ) begin
                    fsm_rx <= SM_IDLE; 
                    baud_counter_mid <= {WIDTH_HALFBAUD{1'b0}};
                    //
                    if( rxd_sampler[1] == 1 ) begin //Stop-bit is high(1) at middle -once check
                        rxd_ready <= 1'b1; 
                    end
                    else begin
                        err_stop_bit <= 1'b1;
                    end
                end
            end

            default: begin
                fsm_rx <= SM_IDLE;
                baud_counter_mid <= {WIDTH_HALFBAUD{1'b0}};
                data_bit_count <= {WIDTH_PKTCNT{1'b0}};
                rxd_data <= {DATA_BITS_LEN{1'b0}};
                rxd_ready <= 1'b0;
                err_start_bit <= 1'b0;
                err_stop_bit <= 1'b0;
            end

        endcase    
    end    

end

////////////////////////////////////////////////////////////////////

//Clocking requirements (uart_receive)
assign clkreq_urx_cond = (fsm_rx!=SM_IDLE) | (|{rxd_ready,err_start_bit,err_stop_bit}) | (rxd_sampler[2]!=rxd_sampler[1]) | ~(rxd_sampler[1]) | ~(rxd_sampler[0]);

////////////////////////////////////////////////////////////////////

endmodule
