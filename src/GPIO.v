`default_nettype none

module In_Shift_Latch (clk, rst_n, ui_in, In_Valid, Mode, Pulse, MMIO_RE, Read_Word, Read_Byte, In_Ready, In_Full);

input clk, rst_n, In_Valid, Pulse, MMIO_RE;
input [1:0] Mode;
input [7:0] ui_in;
output In_Ready, In_Full;
output [31:0] Read_Word, Read_Byte;

localparam [1:0] MODE_CASE2_DIR = 2'b10;

wire clk, rst_n, In_Valid, Pulse, MMIO_RE, In_Ready, In_Full, In_Push, In_Pop;
wire [1:0] Mode;
wire [7:0] ui_in; 
wire [31:0] Read_Word, Read_Byte;
wire In_Enable = (Mode != MODE_CASE2_DIR);

reg [1:0] In_ByteCnt;
reg [1:0] In_Count;
reg In_WritePtr;
reg In_ReadPtr;
reg [23:0] In_Shift;

reg [31:0] In_Latch [0:1];

always @(posedge clk or negedge rst_n)
    begin
        if (!rst_n)
            begin
                In_Latch[0] <= 32'h00000000;
                In_Latch[1] <= 32'h00000000;
                In_Shift <= 24'h000000;
                In_ByteCnt <= 2'd0;
                In_WritePtr <= 1'b0;
                In_ReadPtr <= 1'b0;
                In_Count<= 2'd0;
            end
        else
            begin
                if (Pulse)
                    begin
                        In_Shift <= 24'h000000;
                        In_ByteCnt <= 2'd0;
                    end
                else
                    if (In_Enable && In_Valid && !In_Full)
                        begin
                            if (In_ByteCnt == 2'd3)
                                begin
                                    In_Latch[In_WritePtr] <= {ui_in, In_Shift};
                                    In_WritePtr <= ~In_WritePtr;
                                    In_ByteCnt<= 2'd0;
                                end
                            else
                                begin
                                    In_Shift    <= {ui_in, In_Shift[23:8]};
                                    In_ByteCnt <= In_ByteCnt + 2'd1;
                                end
                        end

                if (In_Pop)
                    begin
                        In_ReadPtr <= ~In_ReadPtr;
                    end

    In_Count <= In_Count + {1'b0, In_Push} - {1'b0, In_Pop};

        end

    end

    assign In_Ready = (In_Count != 2'd0);
    assign In_Full= (In_Count == 2'd2);
    assign Read_Word = In_Latch[In_ReadPtr];
    assign Read_Byte = {24'd0, ui_in};
    assign In_Push = In_Enable && In_Valid && (In_ByteCnt == 2'd3) && (!In_Full);
    assign In_Pop  = MMIO_RE && In_Ready;

endmodule

module Out_Shift_Latch (clk, rst_n, ui_in, uo_out, MMIO_WriteEN, MMIO_Control, MMIO_Write, Out_Bsy, Out_Full, In_Valid, Mode);

input clk, rst_n, MMIO_WriteEN, MMIO_Control, In_Valid;
input [7:0] ui_in;
input [31:0] MMIO_Write;
output Out_Bsy, Out_Full;
output [1:0] Mode;
output [7:0] uo_out;

localparam [1:0] MODE_NORMAL = 2'b00;
localparam [1:0] MODE_CASE1_TEE = 2'b01;
localparam [1:0] MODE_CASE2_DIR = 2'b10;

wire clk, rst_n, MMIO_WriteEN, MMIO_Control, Out_Bsy, Out_Full, Out_pop, Out_Push;
wire [7:0] ui_in, Byte_Shift;
wire [31:0] MMIO_Write, Crr_Out;

wire Out_EN = (Mode == MODE_CASE1_TEE) || (Mode == MODE_CASE2_DIR);

reg Out_WritePtr, Out_ReadPtr;
reg [1:0]  Out_ByteCnt, Out_Count, Mode;
reg [7:0] uo_out;
reg [31:0] Out_Latch [0:1];

always @(posedge clk or negedge rst_n)
    begin

        if (!rst_n)
            begin
                uo_out <= 8'h00;
                Mode <= MODE_NORMAL;
                Out_Latch[0] <= 32'h00000000;
                Out_Latch[1] <= 32'h00000000;
                Out_ByteCnt <= 2'd0;
                Out_WritePtr <= 1'b0;
                Out_ReadPtr <= 1'b0;
                Out_Count <= 2'd0;
            end
        else
            begin
                if (MMIO_Control)
                    begin
                        Mode <= MMIO_Write[1:0];
                    end

                if (Out_EN)
                    begin
                         uo_out <= In_Valid ? ui_in : 8'h00;
                    end
                else
                    if (Out_Bsy)
                        begin
                            uo_out <= Byte_Shift;

                        if (Out_ByteCnt == 2'd3)
                            begin
                                Out_ByteCnt <= 2'd0;
                                Out_ReadPtr <= ~Out_ReadPtr;
                            end
                        else
                            begin
                                Out_ByteCnt <= Out_ByteCnt + 2'd1;
                            end
                        end
                    else
                        begin
                            uo_out <= 8'h00;
                        end
            
                if (Out_Push)
                    begin
                         Out_Latch[Out_WritePtr] <= MMIO_Write;
                         Out_WritePtr <= ~Out_WritePtr;
                    end

    Out_Count <= Out_Count + {1'b0, Out_Push} - {1'b0, Out_pop};
        end

    end

    assign Out_Bsy = (Out_Count != 2'd0);
    assign Out_Full = (Out_Count == 2'd2);
    assign Out_Push = MMIO_WriteEN && (!Out_Full);
    assign Out_pop = (!Out_EN) && Out_Bsy && (Out_ByteCnt == 2'd3);
    assign Crr_Out = Out_Latch[Out_ReadPtr];
    assign Byte_Shift = (Out_ByteCnt == 2'd0) ? Crr_Out[7:0] : (Out_ByteCnt == 2'd1) ? Crr_Out[15:8] :
                        (Out_ByteCnt == 2'd2) ? Crr_Out[23:16] :Crr_Out[31:24];

endmodule
