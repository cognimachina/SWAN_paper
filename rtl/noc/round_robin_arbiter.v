//https://www.siliconcrafters.com/post/round-robin-arbiter 

module round_robin_arbiter #(
  parameter NUM_LANES = 4
)
(
  input                       rst_n,
  input                       clock,
  input [NUM_LANES-1:0]       req,
  output [NUM_LANES-1:0]      gnt
);
  
  wire [NUM_LANES**2-1:0] mux_fixpp; //space for all the fix_priority_outputs
  reg [NUM_LANES-1:0] gnt_temp;

  genvar i;

  generate
    for( i = 0; i < NUM_LANES; i = i + 1 ) begin
      fixed_priority_arbiter #(.NUM_LANES(NUM_LANES)) inst_fpa(.req( ((req>>i)|(req<<(NUM_LANES-i))) & {(NUM_LANES){1'b1}} ), .gnt(mux_fixpp[((i+1)*NUM_LANES)-1 : i*NUM_LANES]));
		end
  endgenerate
  
  //Select line pointer calculation
  reg [NUM_LANES-1:0] pointer_req, next_pointer_req;
  
  always@(posedge clock or negedge rst_n) begin
    if (~rst_n) pointer_req <= (1<<0);
    else if (|req) pointer_req <= next_pointer_req; //in case of non-zero request update the priority pointer
  end

  integer index;
  always@(*) begin
    next_pointer_req = 1<<0;
    for(index = 0; index < NUM_LANES; index = index + 1) begin
      if(gnt == (1 << index)) begin
        next_pointer_req = 1 << ((index + 1) % NUM_LANES);
      end
    end
  end

  assign gnt = gnt_temp;

  integer index2;
  always@(*) begin
    gnt_temp = mux_fixpp[NUM_LANES-1:0];
    for(index2 = 0; index2 < NUM_LANES; index2 = index2 + 1) begin
      if( pointer_req == (1 << index2) ) begin
        gnt_temp = ((mux_fixpp >> (index2*NUM_LANES)) & {(NUM_LANES){1'b1}});
        gnt_temp = (gnt_temp>>(NUM_LANES-index2)) | (gnt_temp<<index2);
      end
    end
  end
   
////////////////////////////////////////////////////////////////////

endmodule