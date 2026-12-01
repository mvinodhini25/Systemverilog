module apb_master(
  //input
  input logic pclk,
  input logic presetn,
  input logic start,
  input logic write,
  input logic [31:0]addr,
  input logic [31:0]wdata,
  input logic pready,
  input logic [31:0] prdata,
  input logic pslvrr,
  
  //OUTPUT
  output logic [31:0] paddr,
  output logic [31:0]pwdata,
  output logic pwrite,
  output logic psel,
  output logic penable,
  output logic [31:0]prdata_out,
  output logic master_done,
  output logic master_error
);
  
  reg [1:0]state,next;
  
  localparam IDLE = 2'b00;
  localparam SETUP = 2'b01;
  localparam ACCESS = 2'b10;
  
  always@(posedge pclk or negedge presetn) begin 
    if(!presetn) 
      state <= 0;
    else 
      state <= next;
  end
  
  always@(*) begin
       next = state;
       psel = 0;
       penable = 0;
    
    case(state) 
      IDLE : begin
        psel = 0;
        penable = 0;
        
        if(start)
          next = SETUP;
        else
          next = IDLE;
      end
      
      SETUP : begin
        psel = 0;
        penable = 1;
        
        next = ACCESS;
      end
      
      ACCESS : begin
        psel = 1;
        penable = 1;
        
        if(pready)
          next = IDLE;
        else
          next = ACCESS;
      end
      
      default : begin
        next = IDLE;
      end
      endcase
      
    end
      
   always@(posedge pclk or negedge presetn) begin
        if(!presetn) begin
        paddr  <= 0;
        pwdata <= 0;
        pwrite <= 0;
     end
     else if(state == SETUP) begin
        paddr  <= addr;
        pwdata <= wdata;
        pwrite <= write;
     end
   end
      
  always @(posedge pclk or negedge presetn) begin
    if (!presetn) begin
        prdata_out <= 0;
        master_done       <= 0;
        master_error      <= 0;
    end
    else begin
        master_done  <= 0;
        master_error <= 0;

        if (state == ACCESS && pready) begin
            if (!pwrite)
                prdata_out <= prdata;

            master_done  <= 1'b1;
            master_error <= pslvrr;
        end
    end
  end
  
endmodule
