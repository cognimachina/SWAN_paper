//Top module for PE connection with Router 
//Connections for RV(neoRV) + Memories(SRAM) + Future Accel)

module pe_top #(
  parameter CLOCK_FREQUENCY = 500000000,
  parameter PARAM_CLKGATE_EN = 0,
  parameter IMEM_SIZE = 32*1024,   // 256 KBit = 32 KByte //Must be a power of 2
  parameter DMEM_SIZE = 256*1024,  // 2048 MByte = 256 KByte (1Kbyte for Linker) //Must be a power of 2
  parameter IMEM_INITSRAM_BASESTR = "",
  parameter DMEM_INITSRAM_BASESTR = ""
)
(
  input rstn_i, //external active low reset
  input clk_i,
  //
  output [63:0] gpio_o,
  input [63:0] gpio_i,
  //
  output [31:0] xbus_adr_o,
  output [31:0] xbus_dat_o,
  output [2:0] xbus_tag_o,
  output xbus_we_o,
  output [3:0] xbus_sel_o,
  output xbus_stb_o,
  output xbus_cyc_o,
  input [31:0] xbus_dat_i,
  input xbus_ack_i,
  input xbus_err_i,
  //
  input mtime_irq_i,
  input msw_irq_i,
  input mext_irq_i
);

//---------------------------------------------------------------------------------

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

//---------------------------------------------------------------------------------

localparam IMEM_ADDR_WIDTH = clogb2(IMEM_SIZE/4); //WORDS/32-Bit
localparam DMEM_ADDR_WIDTH = clogb2(DMEM_SIZE/4); //WORDS/32-Bit

//---------------------------------------------------------------------------------
//
wire rstn_rv; //Internal reset of RISC-V CPU
//
wire [IMEM_ADDR_WIDTH-1:0] imem_rv_addr; //Word Aligned Addressing
wire [31:0] imem_rv_wdata;
wire [3:0] imem_rv_we;
wire imem_rv_en;
wire [31:0] imem_rv_rdata;
//
wire [DMEM_ADDR_WIDTH-1:0] dmem_rv_addr; //Word Aligned Addressing
wire [31:0] dmem_rv_wdata;
wire [3:0] dmem_rv_we;
wire dmem_rv_en;   
wire [31:0] dmem_rv_rdata;
//
//---------------------------------------------------------------------------------

//--RiscV Instantiation--
neorv32_top #(
  .CLOCK_FREQUENCY(CLOCK_FREQUENCY),
  .CLOCK_GATING_EN(PARAM_CLKGATE_EN),
  .INT_BOOTLOADER_EN(1'b0),
  //
  .RISCV_ISA_C(1'b0),
  .RISCV_ISA_M(1'b1),
  .RISCV_ISA_Zicntr(1'b1),
  .RISCV_ISA_Zfinx(1'b1),
  //
  .FAST_MUL_EN(1'b1),
  .FAST_SHIFT_EN(1'b1),
  //
  .MEM_INT_IMEM_EN(1'b1),
  .MEM_INT_IMEM_SIZE(IMEM_SIZE),
  .IMEM_AS_SRAM(1'b1),
  //
  .MEM_INT_DMEM_EN(1'b1),
  .MEM_INT_DMEM_SIZE(DMEM_SIZE),
  .DMEM_AS_SRAM(1'b1),       
  //
  .XBUS_EN(1'b1),
  //
  .IO_GPIO_NUM(5)
) inst_neo1 
(
  .clk_i(clk_i),
  .rstn_i(rstn_i),
  .rstn_rv(rstn_rv),
  //
  .gpio_o(gpio_o),
  .gpio_i(gpio_i),
  //
  .xbus_adr_o(xbus_adr_o),
  .xbus_dat_o(xbus_dat_o),
  .xbus_tag_o(xbus_tag_o),
  .xbus_we_o(xbus_we_o),
  .xbus_sel_o(xbus_sel_o),
  .xbus_stb_o(xbus_stb_o),
  .xbus_cyc_o(xbus_cyc_o),
  .xbus_dat_i(xbus_dat_i),
  .xbus_ack_i(xbus_ack_i),
  .xbus_err_i(xbus_err_i),
  //
  .mtime_irq_i(mtime_irq_i),
  .msw_irq_i(msw_irq_i),
  .mext_irq_i(mext_irq_i),
  //imem
  .imem_rv_addr(imem_rv_addr),  
  .imem_rv_wdata(imem_rv_wdata),   
  .imem_rv_we(imem_rv_we),      
  .imem_rv_en(imem_rv_en),      
  .imem_rv_rdata(imem_rv_rdata),
  //dmem
  .dmem_rv_addr(dmem_rv_addr),    
  .dmem_rv_wdata(dmem_rv_wdata),   
  .dmem_rv_we(dmem_rv_we),      
  .dmem_rv_en(dmem_rv_en),      
  .dmem_rv_rdata(dmem_rv_rdata)  
);

//--IMEM Instance--
neorv32_sram_blockram #( 
  .SRAM_SIZE_BYTES(IMEM_SIZE),   //Must be a power of 2
  .SRAM_SIZE_WORDS(IMEM_SIZE/4),
  .SRAM_ADDR_WIDTH(IMEM_ADDR_WIDTH),
  .SRAM_INITFILE_BASESTR(IMEM_INITSRAM_BASESTR)
) neorv32_sram_imem_inst
(
  .rstn_i(rstn_rv),
  .clk_i(clk_i),
  .addr_i(imem_rv_addr), //Word-Aligned Address
  .din_i(imem_rv_wdata),
  .we_i(imem_rv_we),
  .en_i(imem_rv_en),
  .dout_o(imem_rv_rdata)
);

//--DMEM Instance--
neorv32_sram_blockram #( 
  .SRAM_SIZE_BYTES(DMEM_SIZE),   //Must be a power of 2
  .SRAM_SIZE_WORDS(DMEM_SIZE/4),
  .SRAM_ADDR_WIDTH(DMEM_ADDR_WIDTH),
  .SRAM_INITFILE_BASESTR(DMEM_INITSRAM_BASESTR)
) neorv32_sram_dmem_inst
(
  .rstn_i(rstn_rv),
  .clk_i(clk_i),
  .addr_i(dmem_rv_addr), //Word-Aligned Address
  .din_i(dmem_rv_wdata),
  .we_i(dmem_rv_we),
  .en_i(dmem_rv_en),
  .dout_o(dmem_rv_rdata)
);

endmodule