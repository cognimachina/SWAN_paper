//Module for BRAM creation as per requirement (No need to separate into banks) - Write First Mode

module neorv32_sram_blockram #(
  parameter SRAM_SIZE_BYTES = 4*8192,   //Must be a power of 2, Size of entire memory
  parameter SRAM_SIZE_WORDS = 8192,     //32-bit locations/Words
  parameter SRAM_ADDR_WIDTH = 13,       //ADDR Bus Length
  parameter SRAM_INITFILE_BASESTR = ""
)
(
  input                       rstn_i,
  input                       clk_i,
  input [SRAM_ADDR_WIDTH-1:0] addr_i, //Word-Aligned Address
  input [31:0]                din_i,
  input [3:0]                 we_i,
  input                       en_i,
  output [31:0]               dout_o
);

reg [31:0] BRAM [2**SRAM_ADDR_WIDTH-1:0];
reg [31:0] ram_data = {32{1'b0}};

generate
    if (SRAM_INITFILE_BASESTR != "") begin: use_init_file
      initial
        $readmemh(SRAM_INITFILE_BASESTR, BRAM, 0, 2**SRAM_ADDR_WIDTH-1);
    end else begin: init_bram_to_zero
      integer ram_index;
      initial
        for (ram_index = 0; ram_index < 2**SRAM_ADDR_WIDTH; ram_index = ram_index + 1)
          BRAM[ram_index] = {32{1'b0}};
    end
endgenerate

assign dout_o = ram_data; //Write first Mode 

always @(posedge clk_i) begin
  if(en_i) begin
    if((&we_i)) begin
      BRAM[addr_i] <= din_i;
      ram_data <= din_i;
    end
    else begin
      ram_data <= BRAM[addr_i];
    end
  end
end    

endmodule

