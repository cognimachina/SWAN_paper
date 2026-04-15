//Seven Segment Display 128bit Version
module seven_seg_decoder
(
    input rst_n,
    input clk,
    input [127:0] inp_128bit,
    input [1:0] page_sel_sw,
    output [3:0] D0_AN,
    output [7:0] D0_SEG,
    output [3:0] D1_AN,
    output [7:0] D1_SEG    
);

//-----------------------------------------------------------
//
//localparam [31:0] PAGE_TICKS = CLK_FREQ_HZ * PAGE_PERIOD_SEC;
//
localparam REFRESH_PERIOD = 2000;
//
//-----------------------------------------------------------
//reg [31:0] page_cnt = 32'd0;
wire [1:0] page_sel; // 0:[31:0], 1:[63:32], 2:[95:64], 3:[127:96]
//
reg  [3:0] digit_data [7:0];
//
reg [2:0] digit_index = 0;
reg [31:0] refresh_counter = 0;
//
wire [3:0] active_digit;
reg [6:0] seg_val;
//
reg [3:0] D0_AN_reg, D1_AN_reg;
reg [7:0] D0_SEG_reg, D1_SEG_reg;
//    
//-----------------------------------------------------------
//page switch
// always @(posedge clk or negedge rst_n) begin
//     if(~rst_n) begin
//         page_cnt <= 32'd0;
//     end 
//     else if(page_cnt >= PAGE_TICKS-1) begin   // (==) yerine (>=)
//         page_cnt <= 32'd0;
//     end 
//     else begin
//         page_cnt <= page_cnt + 32'd1;
//     end
// end

//
assign page_sel = page_sel_sw;
//
always@(*) begin
    if(page_sel == 2'd0) begin
        digit_data[0] = inp_128bit[19:16];
        digit_data[1] = inp_128bit[23:20];
        digit_data[2] = inp_128bit[27:24];
        digit_data[3] = inp_128bit[31:28];
        digit_data[4] = inp_128bit[3:0];
        digit_data[5] = inp_128bit[7:4];
        digit_data[6] = inp_128bit[11:8];
        digit_data[7] = inp_128bit[15:12];
    end 
    else if(page_sel == 2'd1) begin
        digit_data[0] = inp_128bit[51:48];
        digit_data[1] = inp_128bit[55:52];
        digit_data[2] = inp_128bit[59:56];
        digit_data[3] = inp_128bit[63:60];
        digit_data[4] = inp_128bit[35:32];
        digit_data[5] = inp_128bit[39:36];
        digit_data[6] = inp_128bit[43:40];
        digit_data[7] = inp_128bit[47:44];
    end
    else if(page_sel == 2'd2) begin
        digit_data[0] = inp_128bit[83:80];
        digit_data[1] = inp_128bit[87:84];
        digit_data[2] = inp_128bit[91:88];
        digit_data[3] = inp_128bit[95:92];
        digit_data[4] = inp_128bit[67:64];
        digit_data[5] = inp_128bit[71:68];
        digit_data[6] = inp_128bit[75:72];
        digit_data[7] = inp_128bit[79:76];
    end
    else begin
        digit_data[0] = inp_128bit[115:112];
        digit_data[1] = inp_128bit[119:116];
        digit_data[2] = inp_128bit[123:120];
        digit_data[3] = inp_128bit[127:124];
        digit_data[4] = inp_128bit[99:96];
        digit_data[5] = inp_128bit[103:100];
        digit_data[6] = inp_128bit[107:104];
        digit_data[7] = inp_128bit[111:108];
    end
end

//
always @(posedge clk) begin
    if(refresh_counter >= REFRESH_PERIOD-1) begin
        refresh_counter <= 0;
        digit_index     <= digit_index + 1;
    end else begin
        refresh_counter <= refresh_counter + 1;
    end
end

//
assign active_digit = digit_data[digit_index];

//
always @(*) begin
    case(active_digit)
        4'h0: seg_val = 7'b1000000;
        4'h1: seg_val = 7'b1111001;
        4'h2: seg_val = 7'b0100100;
        4'h3: seg_val = 7'b0110000;
        4'h4: seg_val = 7'b0011001;
        4'h5: seg_val = 7'b0010010;
        4'h6: seg_val = 7'b0000010;
        4'h7: seg_val = 7'b1111000;
        4'h8: seg_val = 7'b0000000;
        4'h9: seg_val = 7'b0010000;
        4'hA: seg_val = 7'b0001000;
        4'hB: seg_val = 7'b0000011;
        4'hC: seg_val = 7'b1000110;
        4'hD: seg_val = 7'b0100001;
        4'hE: seg_val = 7'b0000110;
        4'hF: seg_val = 7'b0001110;
        default: seg_val = 7'b1111111;
    endcase
end

//
assign D0_AN  = D0_AN_reg;
assign D0_SEG = D0_SEG_reg;
assign D1_AN  = D1_AN_reg;
assign D1_SEG = D1_SEG_reg;

//
always @(*) begin
    D0_AN_reg  = 4'b1111;
    D0_SEG_reg = 8'b11111111;
    D1_AN_reg  = 4'b1111;
    D1_SEG_reg = 8'b11111111;
    //
    if(digit_index < 4) begin
        D0_AN_reg[digit_index] = 1'b0;
        D0_SEG_reg[6:0] = seg_val;
        D0_SEG_reg[7]   = ~(page_sel[1]); //point represents page index 0 to 3
    end 
    else begin
        D1_AN_reg[digit_index - 4] = 1'b0;
        D1_SEG_reg[6:0] = seg_val;
        D1_SEG_reg[7]   = ~(page_sel[0]); //point represents page index 0 to 3
    end
end

//-----------------------------------------------------------
endmodule