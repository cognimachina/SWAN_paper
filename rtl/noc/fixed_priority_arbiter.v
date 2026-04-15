//https://www.siliconcrafters.com/post/fixed-priority-arbiter  

module fixed_priority_arbiter #(
  parameter NUM_LANES = 4
) 
(
  input [NUM_LANES-1:0]   req,
  output [NUM_LANES-1:0]  gnt
);
  reg [NUM_LANES-1:0] higher_pri_req;
  integer i;

  always@(*) begin
    higher_pri_req[0] = 1'b0;
    for(i=0; i<NUM_LANES-1; i=i+1) begin
      higher_pri_req[i+1] = higher_pri_req[i] | req[i];
    end
  end
  
  assign gnt = req & ~higher_pri_req;

endmodule