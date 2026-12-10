`default_nettype none

module Register_File(clk, rst_n,  Address1, Address2, Address3, WE, WD, Reg_RD1, Reg_RD2);

    input clk, rst_n, WE;
    input [4:0] Address1, Address2, Address3;
    input [31:0] WD;
    output [31:0] Reg_RD1, Reg_RD2;

    wire clk, rst_n, WE;
    wire [4:0] Address1, Address2, Address3;
    wire [31:0] WD, Reg_RD1, Reg_RD2;

    reg [31:0] Registers [15:0];

    assign Reg_RD1 = ((!rst_n) || (Address1[3:0] == 4'd0)) ? 32'h00000000 : (WE && (Address3 == Address1)) ? WD : Registers[Address1[3:0]];
    assign Reg_RD2 = ((!rst_n) || (Address2[3:0] == 4'd0)) ? 32'h00000000 : (WE && (Address3 == Address2)) ? WD : Registers[Address2[3:0]];
    
    integer i;
    always @(posedge clk or negedge rst_n)
        begin

            if (rst_n == 1'b0)
                begin
                    for (i = 0; i < 16; i = i + 1)
                        begin
                            Registers[i] <= 32'h00000000;
                        end
                end
            else
                if (WE && (Address3[3:0] != 4'd0))
                    begin
                        Registers[Address3[3:0]] <= WD;
                    end
        
        end

endmodule
