`include "apb_slave_registers";
`include "ALU";
`include "apb_master";
module apb_to_alu_top #(parameter WIDTH = 32)
(
    // External inputs
    input logic pclk,
    input logic presetn,
    input logic start,
    input logic write,
    input logic [31:0] addr,
    input logic [31:0] wdata,

    // External outputs
    output logic [31:0] prdata_out,
    output logic done,
    output logic error
);
    // INTERNAL APB SIGNALS
    logic [31:0] paddr;
    logic [31:0] pwdata;
    logic pwrite;
    logic psel;
    logic penable;

    logic pready;
    logic [31:0] prdata;
    logic pslvrr;

    // SLAVE TO ALU SIGNALS
    logic [WIDTH-1:0] operand_a;
    logic [WIDTH-1:0] operand_b;
    logic [4:0] control;
    logic alu_start;
  
    // ALU OUTPUT SIGNALS
    logic [WIDTH-1:0] alu_result;
    logic [2*WIDTH-1:0] mul_result;

    logic alu_busy;
    logic alu_done;
    logic alu_error;

    logic master_done;
    logic master_error;

  //apb master
    apb_master u_apb_master
    (
     .pclk (pclk),
     .presetn (presetn),
     .start (start),
     .write (write),
     .addr (addr),
     .wdata (wdata),

     .pready (pready),
     .prdata (prdata),
     .pslvrr (pslvrr),

     .paddr (paddr),
     .pwdata (pwdata),
     .pwrite (pwrite),
     .psel (psel),
     .penable (penable),

     .prdata_out (prdata_out),
     .master_done (master_done),
     .master_error (master_error)
    );

    //apb slave/register 
    apb_slave_interface #(
        .WIDTH(WIDTH)
    ) u_apb_slave_interface
    (
     .pclk (pclk),
     .presetn (presetn),

     .psel (psel),
     .penable (penable),
     .pwrite (pwrite),
     .paddr (paddr),
     .pwdata (pwdata),

     .pready (pready),
     .prdata (prdata),
     .pslvrr (pslvrr),

     .operand_a (operand_a),
     .operand_b (operand_b),
     .control (control),
     .start (alu_start),
      
      .alu_busy (alu_busy),
      .alu_error (alu_error),
     .alu_result (alu_result),
     .mul_result (mul_result),
     .alu_done (alu_done)
    );

    //ALU
    alu #(
        .WIDTH(WIDTH)
    ) u_alu
    (
     .pclk (pclk),
     .presetn (presetn),

     .operand_a (operand_a),
     .operand_b (operand_b),
     .control (control),
     .alu_start (alu_start),

     .alu_result (alu_result),
     .mul_result (mul_result),

      .alu_busy (alu_busy),
     .alu_done (alu_done),
     .alu_error (alu_error)
    );

    assign done  = master_done;
    assign error = master_error;

endmodule
