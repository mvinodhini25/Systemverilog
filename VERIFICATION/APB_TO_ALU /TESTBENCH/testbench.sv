
module tb_apb_to_alu;

  // --------------------------------
  // SIGNAL DECLARATIONS
  // --------------------------------
  logic pclk;
  logic presetn;
  logic start;
  logic write;
  logic [31:0] addr;
  logic [31:0] wdata;

  logic [31:0] prdata_out;
  logic done;
  logic error;

  logic [31:0] read_data;
  logic [31:0] expected_data;

  integer test_count;

  // --------------------------------
  // DUT INSTANTIATION
  // --------------------------------
  apb_to_alu_top DUT (
    .pclk(pclk),
    .presetn(presetn),
    .start(start),
    .write(write),
    .addr(addr),
    .wdata(wdata),
    .prdata_out(prdata_out),
    .done(done),
    .error(error)
  );

  // --------------------------------
  // CLOCK GENERATION
  // --------------------------------
  initial begin
    pclk = 0;
    forever #5 pclk = ~pclk;
  end

  // --------------------------------
  // APB WRITE TASK
  // --------------------------------
  task automatic apb_write(
    input logic [31:0] address,
    input logic [31:0] data
  );
    begin
      @(negedge pclk);
      start = 1;
      write = 1;
      addr = address;
      wdata = data;

      @(negedge pclk);
      start = 0;

      wait(done == 1'b1);
      #1;

      if (error == 0)
        $display("WRITE SUCCESS: ADDR=%h DATA=%h TIME=%0t",
                  address, data, $time);
      else
        $display("WRITE ERROR: ADDR=%h TIME=%0t",
                  address, $time);

      @(negedge pclk);
    end
  endtask

  // --------------------------------
  // APB READ TASK
  // --------------------------------
  task automatic apb_read(
    input logic [31:0] address,
    output logic [31:0] data
  );
    begin
      @(negedge pclk);
      start = 1;
      write = 0;
      addr = address;
      wdata = 0;

      @(negedge pclk);
      start = 0;

      wait(done == 1'b1);
      #1;

      data = prdata_out;

      if (error == 0)
        $display("READ SUCCESS: ADDR=%h DATA=%h TIME=%0t",
                  address, data, $time);
      else
        $display("READ ERROR: ADDR=%h TIME=%0t",
                  address, $time);

      @(negedge pclk);
    end
  endtask

  // --------------------------------
  // ALU OPERATION TEST TASK
  // --------------------------------
  task automatic check_alu(
    input logic [31:0] operand_a,
    input logic [31:0] operand_b,
    input logic [4:0] opcode,
    input logic [31:0] expected,
    input string operation
  );
    begin
      $display("\nTESTING: %s", operation);

      // Write operand A
      apb_write(32'h08, operand_a);

      // Write operand B
      apb_write(32'h0C, operand_b);

      // Write ALU opcode
      apb_write(32'h10, {27'b0, opcode});

      // Start ALU operation
      apb_write(32'h00, 32'h00000001);

      // Wait for ALU completion
      wait(DUT.alu_done == 1'b1);
      @(negedge pclk);

      // Read ALU result
      apb_read(32'h14, read_data);

      if (read_data === expected) begin
        $display("%s PASS: RESULT=%h", operation, read_data);
        test_count = test_count + 1;
      end
      else begin
        $display("%s FAIL: EXPECTED=%h ACTUAL=%h",
                  operation, expected, read_data);
      end
    end
  endtask

  // --------------------------------
  // MAIN TEST
  // --------------------------------
  initial begin

    start = 0;
    write = 0;
    addr = 0;
    wdata = 0;
    test_count = 0;

    presetn = 0;

    repeat(3) @(negedge pclk);
    presetn = 1;

    repeat(2) @(negedge pclk);

    $display("\n--------------------------------");
    $display("     APB TO ALU TEST STARTED");
    $display("--------------------------------");

    // =================================
    // 1. ARITHMETIC OPERATIONS
    // =================================

    check_alu(32'd10, 32'd5, 5'b00000,
              32'd15, "ADDITION");

    check_alu(32'd20, 32'd8, 5'b00001,
              32'd12, "SUBTRACTION");

    // Full-width multiplication
    check_alu(32'hFFFFFFFF, 32'hFFFFFFFF, 5'b00010,
              32'h00000001, "MULTIPLICATION");

    // Check upper 32 bits separately
    apb_read(32'h18, read_data);

    if (read_data === 32'hFFFFFFFE) begin
      $display("MULTIPLICATION HIGH PASS: %h", read_data);
      test_count = test_count + 1;
    end
    else begin
      $display("MULTIPLICATION HIGH FAIL: EXPECTED=FFFFFFFE ACTUAL=%h",
                read_data);
    end

    check_alu(32'd100, 32'd10, 5'b00011,
              32'd10, "DIVISION");

    check_alu(32'd10, 32'd0, 5'b00100,
              32'd11, "INCREMENT");

    check_alu(32'd10, 32'd0, 5'b00101,
              32'd9, "DECREMENT");


    // =================================
    // 2. LOGICAL OPERATIONS
    // =================================

    check_alu(32'hF0F0F0F0, 32'h0FF00FF0, 5'b00110,
              32'h00F000F0, "AND");

    check_alu(32'hF0F0F0F0, 32'h0FF00FF0, 5'b00111,
              32'hFFF0FFF0, "OR");

    check_alu(32'hF0F0F0F0, 32'h0FF00FF0, 5'b01000,
              32'hFF00FF00, "XOR");

    check_alu(32'hF0F0F0F0, 32'h00000000, 5'b01001,
              32'h0F0F0F0F, "NOT");

    check_alu(32'hF0F0F0F0, 32'h0FF00FF0, 5'b01010,
              32'hFF0FFF0F, "NAND");

    check_alu(32'hF0F0F0F0, 32'h0FF00FF0, 5'b01011,
              32'h000F000F, "NOR");

    check_alu(32'hF0F0F0F0, 32'h0FF00FF0, 5'b01100,
              32'h00FF00FF, "XNOR");


    // =================================
    // 3. SHIFT OPERATIONS
    // =================================

    check_alu(32'h00000001, 32'd4, 5'b01101,
              32'h00000010, "SHIFT LEFT LOGICAL");

    check_alu(32'h00000080, 32'd3, 5'b01110,
              32'h00000010, "SHIFT RIGHT LOGICAL");

    check_alu(32'h80000000, 32'd4, 5'b01111,
              32'hF8000000, "SHIFT RIGHT ARITHMETIC");


    // =================================
    // 4. COMPARISON OPERATIONS
    // =================================

    check_alu(32'd10, 32'd10, 5'b10000,
              32'd1, "EQUAL");

    check_alu(32'd10, 32'd20, 5'b10001,
              32'd1, "NOT EQUAL");

    check_alu(32'd20, 32'd10, 5'b10010,
              32'd1, "GREATER THAN");

    check_alu(32'd10, 32'd20, 5'b10011,
              32'd1, "LESS THAN");

    check_alu(32'd20, 32'd20, 5'b10100,
              32'd1, "GREATER THAN OR EQUAL");

    check_alu(32'd10, 32'd10, 5'b10101,
              32'd1, "LESS THAN OR EQUAL");


    // =================================
    // 5. DIVISION BY ZERO
    // =================================

    $display("\nTESTING: DIVISION BY ZERO");

    apb_write(32'h08, 32'd100);
    apb_write(32'h0C, 32'd0);
    apb_write(32'h10, 32'b00011);
    apb_write(32'h00, 32'h00000001);

    wait(DUT.alu_done == 1'b1);
    @(negedge pclk);

    // Check result is zero
    apb_read(32'h14, read_data);

    if (read_data === 32'd0) begin
      $display("DIVISION BY ZERO RESULT PASS");
      test_count = test_count + 1;
    end
    else begin
      $display("DIVISION BY ZERO RESULT FAIL");
    end

    // Check ALU error flag
    apb_read(32'h1C, read_data);

    if (read_data[0] === 1'b1) begin
      $display("DIVISION BY ZERO ERROR FLAG PASS");
      test_count = test_count + 1;
    end
    else begin
      $display("DIVISION BY ZERO ERROR FLAG FAIL");
    end


    // =================================
    // 6. INVALID APB ADDRESS
    // =================================

    $display("\nTESTING: INVALID APB ADDRESS");

    apb_read(32'h20, read_data);

    if (error == 1'b1) begin
      $display("INVALID ADDRESS PASS");
      test_count = test_count + 1;
    end
    else begin
      $display("INVALID ADDRESS FAIL");
    end


    // =================================
    // FINAL TEST SUMMARY
    // =================================

    $display("\n--------------------------------");
    $display("          TEST SUMMARY");
    $display("--------------------------------");

    $display("PASSED TESTS = %0d / 26", test_count);

    if (test_count == 26)
      $display("ALL TESTS PASSED");
    else
      $display("SOME TESTS FAILED");

    $display("--------------------------------");

    #20;
    $finish;

  end
initial begin
    $dumpfile("apb_to_alu.vcd");
    $dumpvars(0, tb_apb_to_alu);
end
endmodule
