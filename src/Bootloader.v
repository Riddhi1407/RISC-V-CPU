`default_nettype none

module Bootloader(clk, rst_n, boot, reload, RX_Ready, RX_ReadData, Boot_RXRE, IMem_WriteEN, IMem_Address, IMem_Write);
    
input clk, rst_n, reload, RX_Ready;
input [31:0] RX_ReadData;
output boot, IMem_WriteEN, Boot_RXRE;
output [3:0] IMem_Address;
output [31:0] IMem_Write;

wire clk, rst_n, reload, RX_Ready, Boot_RXRE;

reg boot, IMem_WriteEN;
reg [1:0] Reload_Syn;
reg [3:0] IMem_Address, Word_IDX;
reg [31:0] IMem_Write;

    assign Boot_RXRE = boot && RX_Ready;

always @(posedge clk or negedge rst_n)
    begin
        if (!rst_n)
            begin
                boot <= 1'b1;
                IMem_WriteEN <= 1'b0;
                IMem_Address <= 4'd0;
                IMem_Write <= 32'h00000013;
                Word_IDX <= 4'd0;
                Reload_Syn <= 2'b00;
            end
        else
            begin
            Reload_Syn <= {Reload_Syn[0], reload};
            IMem_WriteEN <= 1'b0;

                if (Reload_Syn == 2'b01)
                    begin
                        boot <= 1'b1;
                        Word_IDX <= 4'd0;
                    end
                else
                    if (Boot_RXRE)
                        begin
                            IMem_WriteEN <= 1'b1;
                            IMem_Address <= Word_IDX;
                            IMem_Write <= RX_ReadData;

                                    if (Word_IDX == 4'd31)
                                        begin
                                            boot <= 1'b0;
                                            Word_IDX <= 4'd0;
                                        end
                                    else
                                        begin
                                            Word_IDX <= Word_IDX + 4'd1;
                                        end
                        end
                        
                    end
    end 

endmodule
