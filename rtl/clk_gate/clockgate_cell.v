//Clock Gating Cell: Behavioral Model must be replaced with ICG for synthesis & Gate Level Simulation

module clockgate_cell
 #(
  parameter PARAM_CLKGATE_EN = 0 
)
(
  input   rst_n,
  input   clk_i,
  input   gate_cond,
  output  clk_o
);

generate

  if(PARAM_CLKGATE_EN == 0) begin  // PARAM_CLKGATE_EN=0: no clock gating
    //
    assign clk_o = clk_i;
  end
  else begin // PARAM_CLKGATE_EN=1: latch + AND (behavioural model of option 1)
    //
    reg en_latched = 1'b1;
    wire en_icg;
    // Enable for ICG: 1 = clock passes, 0 = clock gated. On reset, clock passes.
    assign en_icg = rst_n ? ~gate_cond : 1'b1;
    //
    always @(clk_i or en_icg) begin
      if (!clk_i) en_latched = en_icg;
    end
    //
    assign clk_o = clk_i & en_latched;
  end

endgenerate

endmodule