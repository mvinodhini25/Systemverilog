module alu#(parameter WIDTH= 32)
  (
  //INPUT
    input logic pclk,
    input logic presetn,
    input logic [WIDTH-1:0]operand_a,
    input logic [WIDTH-1:0]operand_b,
    input logic [4:0]control,
    input logic alu_start,
  
  //OUTPUT
    output logic [WIDTH-1:0]alu_result,
    output logic [2*WIDTH-1:0]mul_result,
    output logic alu_busy,
    output logic alu_done,
    output logic alu_error
  );
  
  logic [1:0]state_t,next_t;
  // ARITHMETIC OPERATIONS
  localparam ADD = 5'b00000;
  localparam SUB = 5'b00001;
  localparam MUL = 5'b00010;
  localparam DIV = 5'b00011;
  localparam INC = 5'b00100;
  localparam DEC = 5'b00101;

  // LOGICAL OPERATIONS
  localparam AND_OP  = 5'b00110;
  localparam OR_OP   = 5'b00111;
  localparam XOR_OP  = 5'b01000;
  localparam NOT_OP  = 5'b01001;
  localparam NAND_OP = 5'b01010;
  localparam NOR_OP  = 5'b01011;
  localparam XNOR_OP = 5'b01100;

  // SHIFT OPERATIONS
  localparam SLL = 5'b01101;
  localparam SRL = 5'b01110;
  localparam SRA = 5'b01111;

  // COMPARISON OPERATIONS
  localparam EQUAL      = 5'b10000;
  localparam NOT_EQUAL  = 5'b10001;
  localparam GREATER    = 5'b10010;
  localparam LESS       = 5'b10011;
  localparam GREATER_EQ = 5'b10100;
  localparam LESS_EQ    = 5'b10101;
  
  
  localparam IDLE = 2'b00;
  localparam EXECUTE = 2'b01;
  localparam DONE = 2'b10;
  
  always@(posedge pclk or negedge presetn) begin
    if(!presetn) begin
     state_t <= IDLE;
    end
    else begin
      state_t <= next_t;
    end
  end
  
  always@(*) begin
    next_t = state_t;
    
      case(state_t)
        
        IDLE : begin
          if(alu_start) 
            next_t = EXECUTE;
        end
        
        EXECUTE : begin
          next_t = DONE;
        end
        
        DONE : 
          next_t = IDLE;
        
        default : 
          next_t = IDLE;
      endcase
    end
  
  
  always@(posedge pclk or negedge presetn) begin
    if(!presetn) begin
      alu_result <= 0;
      mul_result <= 0;
    end
    else if(state_t == EXECUTE) begin
      alu_result <= '0;
      mul_result <= '0;
      
          case(control)
            
           //ARITHMETIC 
           ADD : begin
             alu_result <= operand_a + operand_b;
           end
            
           SUB : begin
             alu_result <= operand_a - operand_b;
           end
            
           MUL : begin 
             alu_result <= operand_a * operand_b;
             mul_result <= operand_a * operand_b;
           end
            
           DIV: begin
             if (operand_b == 0) begin
                alu_result <= '0;
             end
             else begin
                alu_result <= operand_a / operand_b;
             end
           end
            
           INC : begin
             alu_result <= operand_a + 1'b1;
           end
            
           DEC : begin
             alu_result <= operand_a - 1'b1;
           end
            
           //LOGICAL 
           AND_OP : begin
             alu_result <= operand_a & operand_b;
           end
            
           OR_OP : begin
             alu_result <= operand_a | operand_b;
           end
            
           XOR_OP : begin
             alu_result <= operand_a ^ operand_b;
           end
            
           NOT_OP : begin
             alu_result <= ~operand_a;
           end
            
           NAND_OP : begin
             alu_result <= ~(operand_a & operand_b);
           end
            
           NOR_OP : begin
             alu_result <= ~(operand_a | operand_b);
           end
            
           XNOR_OP : begin
             alu_result <= ~(operand_a ^ operand_b);
           end
            
           //SHIFT
            SLL : begin 
              alu_result <= (operand_a) << operand_b;
            end
            
            SRL : begin
              alu_result <= (operand_a) >> operand_b;
            end
            
            SRA : begin
              alu_result <= $signed(operand_a) >>> operand_b;
            end
            
            // COMPARISON
            EQUAL:
              alu_result <= (operand_a == operand_b);

            NOT_EQUAL:
              alu_result <= (operand_a != operand_b);

            GREATER:
              alu_result <= (operand_a > operand_b);

            LESS:
              alu_result <= (operand_a < operand_b);

            GREATER_EQ:
              alu_result <= (operand_a >= operand_b);

            LESS_EQ:
              alu_result <= (operand_a <= operand_b);

            default : begin
              alu_result <= 0;
              mul_result <= 0;
            end
            
          endcase
      end
  end
  
  always_comb begin 
    alu_busy = 1'b0;
    alu_done = 1'b0;
    
    case(state_t)
      IDLE : begin
        alu_busy = 1'b0;
        alu_done = 1'b0;
      end
      
      EXECUTE : begin 
        alu_busy = 1'b1;
        alu_done = 1'b0;
      end
      
      DONE : begin
        alu_busy = 1'b0;
        alu_done = 1'b1;
      end
      
    endcase
  end
  
  //ERROR output
  always_ff @(posedge pclk or negedge presetn) begin
    if (!presetn) begin
        alu_error <= 1'b0;
    end
    else begin
      if (state_t == IDLE && alu_start)
            alu_error <= 1'b0;
      
      if (state_t == EXECUTE) begin
            case (control)
                // ARITHMETIC
                ADD, SUB, MUL, INC, DEC: begin
                    alu_error <= 1'b0;
                end
                DIV: begin
                    if (operand_b == 0)
                        alu_error <= 1'b1;
                    else
                        alu_error <= 1'b0;
                end
                // LOGICAL
                AND_OP, OR_OP, XOR_OP,
                NOT_OP, NAND_OP, NOR_OP, XNOR_OP: begin
                    alu_error <= 1'b0;
                end
                // SHIFT
                SLL, SRL, SRA: begin
                    alu_error <= 1'b0;
                end
                // COMPARISON
                EQUAL, NOT_EQUAL, GREATER,
                LESS, GREATER_EQ, LESS_EQ: begin
                    alu_error <= 1'b0;
                end
              
                default: begin
                    alu_error <= 1'b1;
                end
            endcase
         end
     end 
  end
endmodule
