`default_nettype none

module PC(clk, rst_n, boot, PC, PC_Next);

    input clk, rst_n, boot;
    input [31:0] PC_Next;
    output reg [31:0] PC;

    wire clk, rst_n, boot;
    wire [31:0] PC_Next;

    always @(posedge clk or negedge rst_n)
        begin

            if (rst_n == 1'b0)
                begin
                    PC <= 32'h00000000;
                end
            else
                if (boot)
                    begin
                        PC <= 32'h00000000;
                    end
                else
                    begin
                    PC <= PC_Next;
                    end

        end

endmodule