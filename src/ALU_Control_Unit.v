`default_nettype none

module ALU_Control_Unit (ALU_OP, funct3, funct7, OP, ALU_Control);

input [1:0] ALU_OP;
input [2:0] funct3;
input funct7, OP;
output [2:0] ALU_Control;

reg [2:0] ALU_Control;

always @(*)
    begin

        case (ALU_OP)
            2'b00: ALU_Control = 3'b000;
            2'b01: ALU_Control = 3'b001;
            2'b10:
                begin
                    case (funct3)
                        3'b000:  ALU_Control = ({OP, funct7} == 2'b11) ? 3'b001 : 3'b000;
                        3'b010:  ALU_Control = 3'b101;
                        3'b110:  ALU_Control = 3'b011; 
                        3'b111:  ALU_Control = 3'b010;
                        default: ALU_Control = 3'b000;
                    endcase
                end

            default: ALU_Control = 3'b000;
        endcase
        
    end

endmodule