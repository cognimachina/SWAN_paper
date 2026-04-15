//-----------------------------------------------------------------------------
// Title         : Synchronous FIFO
// Project       : Common
//-----------------------------------------------------------------------------
// File          : sync_fifo.v
//-----------------------------------------------------------------------------
// Description : Synchronous FIFO without BRAM. (First Word Fall Through - FWFT)
// Implements a variable width/depth synchronous FIFO. Includes almost_full (with hysteresis) 
//-----------------------------------------------------------------------------
// Copyright 1994-2009 Beyond Circuits. All rights reserved.
//
// Redistribution and use in source and binary forms, with or without modification,
// are permitted provided that the following conditions are met:
//   1. Redistributions of source code must retain the above copyright notice, 
//      this list of conditions and the following disclaimer.
//   2. Redistributions in binary form must reproduce the above copyright notice, 
//      this list of conditions and the following disclaimer in the documentation 
//      and/or other materials provided with the distribution.
//
// THIS SOFTWARE IS PROVIDED BY THE BEYOND CIRCUITS ``AS IS'' AND ANY EXPRESS OR 
// IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE IMPLIED WARRANTIES OF 
// MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE ARE DISCLAIMED. IN NO EVENT 
// SHALL BEYOND CIRCUITS BE LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL,
// EXEMPLARY, OR CONSEQUENTIAL DAMAGES (INCLUDING, BUT NOT LIMITED TO, PROCUREMENT
// OF SUBSTITUTE GOODS OR SERVICES; LOSS OF USE, DATA, OR PROFITS; OR BUSINESS 
// INTERRUPTION) HOWEVER CAUSED AND ON ANY THEORY OF LIABILITY, WHETHER IN CONTRACT, 
// STRICT LIABILITY, OR TORT (INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY 
// OUT OF THE USE OF THIS SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.
//------------------------------------------------------------------------------

module sync_fifo
  #(
    parameter PARAM_CLKGATE_EN = 0, 
    parameter DATA_WIDTH = 32,
    parameter ADDR_WIDTH = 3,
    parameter FIFO_DEPTH = 7,   //Not necessary same as 2^ADDR_WIDTH (FIFO_DEPTH > (HEAD_ROOM+HYST_GAP))
    parameter HEAD_ROOM = 3,    //Space for packets still arriving after AlmostFull asserted (in-flight)
    parameter HYST_GAP  = 2     //Hysteresis gap to signal AlmostFull drop 
 )
 (
    input                        rst_n,
    input                        clk,
    input                        wr_enable,
    input                        rd_enable,
    output reg                   empty,
    output reg                   full,
    output reg                   afull_hys = 1'b0, //aligned with count update
    output [DATA_WIDTH-1:0]      rd_data,
    input [DATA_WIDTH-1:0]       wr_data,
    output reg [ADDR_WIDTH:0]    count,
    input                        clk_gate_cond    //true: clock is gated
 );

  // increment -- add one to value modulo depth.
  function [ADDR_WIDTH-1:0] increment;
    input [ADDR_WIDTH-1:0] value;
    begin
      if (value == FIFO_DEPTH-1)
	      increment = 0;
      else
	      increment = value+1;
    end
  endfunction
  
  localparam AFULL_SET_LEVEL = FIFO_DEPTH - HEAD_ROOM;
  localparam AFULL_CLR_LEVEL = AFULL_SET_LEVEL - HYST_GAP;

  wire clk_gated;
  
  // writing -- true when we write to the RAM.
  wire writing = wr_enable && (rd_enable || !full);

  // reading -- true when we are reading from the RAM.
  wire reading = rd_enable && !empty;

  // rd_ptr -- the read pointer.
  reg [ADDR_WIDTH-1:0] rd_ptr;

  // next_rd_ptr -- the next value for the read pointer.
  // We need to name this combinational value because it
  // is needed to use the write-before-read style RAM.
  reg [ADDR_WIDTH-1:0] next_rd_ptr;
  //
  always @(*)
    if (~rst_n)
      next_rd_ptr = 0;
    else if (reading)
      next_rd_ptr = increment(rd_ptr);
    else
      next_rd_ptr = rd_ptr;

  // wr_ptr -- the write pointer
  reg [ADDR_WIDTH-1:0] wr_ptr;

  // next_wr_ptr -- the next value for the write pointer.
  reg [ADDR_WIDTH-1:0] next_wr_ptr;
  //
  always @(*)
    if (~rst_n)
      next_wr_ptr = 0;
    else if (writing)
      next_wr_ptr = increment(wr_ptr);
    else
      next_wr_ptr = wr_ptr;

  always @(posedge clk_gated)
    wr_ptr <= next_wr_ptr;
      
  // count -- the number of valid entries in the FIFO.
  always @(posedge clk_gated or negedge rst_n)
    if (~rst_n)
      count <= 0;
    else if (writing && !reading)
      count <= count+1;
    else if (reading && !writing)
      count <= count-1;

  // afull_hys -- Almost Full flag to throttle the sender side
  always @(posedge clk_gated or negedge rst_n)
    if (~rst_n)
      afull_hys <= 1'b0;
    else if ( (writing && !reading) && (count >= AFULL_SET_LEVEL-1) )
      afull_hys <= 1'b1;
    else if ( (reading && !writing) && (count <= AFULL_CLR_LEVEL+1) )
      afull_hys <= 1'b0;

  // empty -- true if the FIFO is empty.
  // Note that this doesn't depend on count so if the count
  // output is unused the logic for computing the count can
  // be optimized away.
  always @(posedge clk_gated or negedge rst_n)
    if (~rst_n)
      empty <= 1;
    else if (reading && next_wr_ptr == next_rd_ptr && !full)
      empty <= 1;
    else
      if (writing && !reading)
	      empty <= 0;
  
  // full -- true if the FIFO is full.
  // Again, this is not dependent on count.
  always @(posedge clk_gated or negedge rst_n)
    if (~rst_n)
      full <= 0;
    else if (writing && next_wr_ptr == next_rd_ptr)
      full <= 1;
    else if (reading && !writing)
      full <= 0;
  
  // We need to infer a write first style RAM so that when 
  // the FIFO is empty the write data can flow through to
  // the read side and be available the next clock cycle.
  reg [DATA_WIDTH-1:0] mem [FIFO_DEPTH-1:0];

  always @(posedge clk_gated)
  begin
    if (writing)
      mem[wr_ptr] <= wr_data;
    rd_ptr <= next_rd_ptr;
  end

  assign rd_data = mem[rd_ptr];
////////////////////////////////////////////////////////////////////

//Insert clock gate
clockgate_cell #( .PARAM_CLKGATE_EN(PARAM_CLKGATE_EN) )
cg_synfifo
(
  .rst_n(rst_n),
  .clk_i(clk),
  .gate_cond(clk_gate_cond),
  .clk_o(clk_gated)
);

////////////////////////////////////////////////////////////////////
endmodule