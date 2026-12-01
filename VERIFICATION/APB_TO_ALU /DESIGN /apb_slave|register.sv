module apb_slave_interface#(parameter WIDTH = 32)
  (
  //INPUT
  input logic pclk,
  input logic presetn,
  input logic psel,
  input logic penable,
  input logic pwrite,
  input logic [WIDTH-1:0]paddr,
  input logic [WIDTH-1:0]pwdata,
  
  //OUTPUT 
  output logic pready,
  output logic [WIDTH-1:0]prdata,
  output logic pslvrr,
  
  output logic [WIDTH-1:0]operand_a,
  output logic [WIDTH-1:0]operand_b,
  output logic [4:0]control,
  output logic start,
 
  
  //ALU 
  input logic alu_busy,
  input logic alu_error,
  input logic [WIDTH-1:0]alu_result,
  input logic [2*WIDTH-1:0]mul_result,
  input logic alu_done
);
 
  localparam [7:0]CTRL = 8'h00;
  localparam [7:0]STATUS = 8'h04;
  localparam [7:0]OP_A = 8'h08;
  localparam [7:0]OP_B = 8'h0C;
  localparam [7:0]CONTROL = 8'h10;
  localparam [7:0]RESULT = 8'h14;
  localparam [7:0]RESULT_HIGH = 8'h18;
  localparam [7:0]FLAG = 8'h1C;
  
  
  logic valid;
  
  logic [WIDTH-1:0]result_low;
  logic [WIDTH-1:0]result_high; 
    
    always@(*) begin
      pready = 1'b0;
      
      if(psel && penable)
        pready = 1'b1;
      
    end
    
    //WRITE OPERATION
    always@(posedge pclk or negedge presetn) begin
      if(!presetn) begin
        operand_a <= {WIDTH{1'b0}};
        operand_b <= {WIDTH{1'b0}};
        control <= 5'b0000;
        start <= 1'b0;
        result_low <= {WIDTH{1'b0}};
        result_high <= {WIDTH{1'b0}};
      end
      
      else begin
        start <= 1'b0;
        
        if(psel && penable && pready && pwrite && valid)begin
          case(paddr[7:0]) 
          
          CTRL : begin
            if(pwdata[0])
               start <= 1'b1;
          end
          
          OP_A :
            operand_a <= pwdata;
          
          OP_B :
            operand_b <= pwdata;
          
          CONTROL :
            control <= pwdata[4:0];
          
          default: begin
          end
        endcase
      end
        
        if (alu_done) begin
          result_low <= alu_result;

             if (control == 5'b00010)
                 result_high <= mul_result[2*WIDTH-1:WIDTH];
              else
                    result_high <= '0;
        end
      end
    end

    
    //READ OPERATION
    always@(*) begin
      prdata = {WIDTH{1'b0}};
      
      if(presetn && psel && penable && !pwrite && valid) begin
        case(paddr[7:0]) 
          CTRL : 
            prdata = {WIDTH{1'b0}};
          
          STATUS : 
            prdata = {{(WIDTH-2){1'b0}}, alu_done, alu_busy};
          
          OP_A :
            prdata = operand_a;
          
          OP_B:
            prdata = operand_b;
          
          CONTROL :
            prdata = {{(WIDTH-5){1'b0}},control};
          
          RESULT :
            prdata = result_low;
          
          RESULT_HIGH :
            prdata = result_high;
          
          FLAG :
            prdata = {{(WIDTH-1){1'b0}},alu_error};            
          
          default :
            prdata = {WIDTH{1'b0}};
          
        endcase
      end
    end
  
  //VALID
  always @(*) begin
    valid = 1'b0;

    if (pwrite) begin
      case (paddr[7:0])
            CTRL,
            OP_A,
            OP_B,
            CONTROL: valid = 1'b1;
            default: valid = 1'b0;
        endcase
    end

    else begin
      case (paddr[7:0])
            CTRL,
            STATUS,
            OP_A,
            OP_B,
            CONTROL,
            RESULT,
            RESULT_HIGH,
            FLAG: valid = 1'b1;
            default: valid = 1'b0;
      endcase
    end

end
        
    always@(*) begin       
        pslvrr = 1'b0;
        
      if(presetn && psel && penable && pready && !valid)
          pslvrr = alu_error;
    end
    
endmodule
