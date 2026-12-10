`default_nettype none

module Fetch_Cycle(clk, rst_n, boot, InstrcD, PCD, Instrc_MemWE, Word_Address, Write_Instrc, PC_SrcE, PC_TargetE, PC_Plus4D);

input clk, rst_n,boot, Instrc_MemWE, PC_SrcE;
input [2:0] Word_Address;
input [31:0] Write_Instrc, PC_TargetE;
output [31:0] PC_Plus4D, InstrcD, PCD;
    
    wire clk, rst_n,boot, Instrc_MemWE, PC_SrcE;
    wire [2:0] Word_Address;
    wire[31:0] PCF, PC_Plus4F, Write_Instrc, PC_TargetE, PC_Next, InstrcF;

    reg [31:0] InstrcF_reg, PCF_reg, PC_Plus4F_reg;

    PC PC (
           .clk(clk),
           .rst_n(rst_n),
           .boot(boot),
           .PC(PCF),
           .PC_Next(PC_Next)
         );
    

    PC_Mux PC_Mux (
                   .PCSrcE(PC_SrcE), 
                   .PC_Plus4F(PC_Plus4F), 
                   .PC_TargetE(PC_TargetE), 
                   .PCF(PC_Next)
                  );

    PC_Adder PC_Adder (
                       .PCF(PCF),
                       .PC_Plus4F (PC_Plus4F)
                      );

    Instruction_MEM Instruction_MEM ( 
                                     .clk(clk),
                                     .rst_n(rst_n),
                                     .Instrc_MemWE (Instrc_MemWE),
                                     .Word_Address(Word_Address),
                                     .Write_Instrc(Write_Instrc),
                                     .Instrc_Address(PCF),
                                     .Instrc_RD(InstrcF)
                                    );

    always @(posedge clk or negedge rst_n)
        begin
            if (rst_n == 1'b0)
                begin
                    InstrcF_reg <= 32'h00000013;
                    PCF_reg<= 32'h00000000;
                    PC_Plus4F_reg<= 32'h00000000;
                end
            else if (boot || PC_SrcE)
                begin
                    InstrcF_reg <= 32'h00000013;
                    PCF_reg <= 32'h00000000;
                    PC_Plus4F_reg <= 32'h00000000;
                end
            else
                begin
                    InstrcF_reg <= InstrcF;
                    PCF_reg <= PCF;
                    PC_Plus4F_reg <= PC_Plus4F;
                end
        end

    assign InstrcD = InstrcF_reg;
    assign PCD  = PCF_reg;
    assign PC_Plus4D = PC_Plus4F_reg;        

endmodule

module Decode_Cycle(clk, rst_n, Flush, InstrcD, PCD, PC_Plus4D, Reg_WriteW, RDW, ResultW, Reg_WriteE, ALU_ControlE, BranchE, ALU_SrcE, Mem_WriteE, Result_SrcE, RD1E, RD2E, RDE, PCE, PC_Plus4E, Imm_ExtE, RS1E, RS2E);

input clk, rst_n, Reg_WriteW, Flush;
input [4:0] RDW;
input [31:0] InstrcD, PCD, PC_Plus4D, ResultW;
output Reg_WriteE, ALU_SrcE, Mem_WriteE, BranchE;
output [1:0] Result_SrcE;
output [2:0] ALU_ControlE;
output [4:0] RS1E, RS2E, RDE;
output [31:0] RD1E, RD2E, Imm_ExtE, PCE, PC_Plus4E;

wire clk, rst_n, Reg_WriteW, Flush, Reg_WriteD, ALU_SrcD, Mem_WriteD, BranchD;
wire [1:0] Imm_SrcD, Result_SrcD, ALU_OPD, Result_SrcE;
wire [2:0] ALU_ControlD, ALU_ControlE;
wire [31:0] RD1D, RD2D, Imm_ExtD, InstrcD, PCD, PC_Plus4D, ResultW, RD1E, RD2E, Imm_ExtE, PCE, PC_Plus4E;
wire [4:0] RS1E, RS2E, RDE, RDW;

reg Reg_WriteD_reg, ALU_SrcD_reg, Mem_WriteD_reg, BranchD_reg;
reg [1:0] Result_SrcD_reg;reg [2:0] ALU_ControlD_reg;
reg [4:0] RDD_reg, RS1D_reg, RS2D_reg;
reg [31:0] RD1D_reg, RD2D_reg, Imm_ExtD_reg, PCD_reg, PC_Plus4D_reg;

    Control_Unit Control_Unit (
                               .OP(InstrcD[6:0]),
                               .zero (1'b0),
                               .PC_Src(),
                               .Result_Src(Result_SrcD),
                               .Mem_Write(Mem_WriteD),
                               .ALU_Src(ALU_SrcD),
                               .Imm_Src(Imm_SrcD),
                               .Reg_Write(Reg_WriteD),
                               .ALU_OP(ALU_OPD)
                              );
    assign BranchD = (InstrcD[6:0] == 7'b1100011);
    
    ALU_Control_Unit u_alu_ctrl (
                                  .ALU_OP (ALU_OPD),
                                  .funct3 (InstrcD[14:12]),
                                  .funct7 (InstrcD[30]),
                                  .OP (InstrcD[5]),
                                  .ALU_Control (ALU_ControlD)
                                );

    Register_File Register_File (
                                 .clk(clk),
                                 .rst_n(rst_n),
                                 .Address1(InstrcD[19:15]),
                                 .Address2(InstrcD[24:20]),
                                 .Address3(RDW),
                                 .WE(Reg_WriteW),
                                 .WD(ResultW),
                                 .Reg_RD1(RD1D),
                                 .Reg_RD2(RD2D)
                                );

    Imm_Extender Imm_Extender (
                               .Imm_SrcD(Imm_SrcD),
                               .InstrcD(InstrcD),
                               .Imm_ExtD(Imm_ExtD)
                              );

always @(posedge clk or negedge rst_n)
        begin
            if (rst_n == 1'b0)
                begin
                    Reg_WriteD_reg   <= 1'b0;
                    ALU_SrcD_reg     <= 1'b0;
                    Mem_WriteD_reg   <= 1'b0;
                    Result_SrcD_reg  <= 2'b00;
                    BranchD_reg      <= 1'b0;
                    ALU_ControlD_reg <= 3'b000;
                    RD1D_reg         <= 32'h00000000;
                    RD2D_reg         <= 32'h00000000;
                    RS1D_reg         <= 5'd0;
                    RS2D_reg         <= 5'd0;
                    Imm_ExtD_reg     <= 32'h00000000;
                    RDD_reg          <= 5'b00000;
                    PCD_reg          <= 32'h00000000;
                    PC_Plus4D_reg    <= 32'h00000000;
                end
            else if (Flush)
                begin
                    Reg_WriteD_reg   <= 1'b0;
                    ALU_SrcD_reg     <= 1'b0;
                    Mem_WriteD_reg   <= 1'b0;
                    Result_SrcD_reg  <= 2'b00;
                    BranchD_reg      <= 1'b0;
                    ALU_ControlD_reg <= 3'b000;
                    RD1D_reg         <= 32'h00000000;
                    RD2D_reg         <= 32'h00000000;
                    RS1D_reg         <= 5'd0;
                    RS2D_reg         <= 5'd0;
                    Imm_ExtD_reg     <= 32'h00000000;
                    RDD_reg          <= 5'b00000;
                    PCD_reg          <= 32'h00000000;
                    PC_Plus4D_reg    <= 32'h00000000;
                end
            else
                begin
                    Reg_WriteD_reg   <= Reg_WriteD;
                    ALU_SrcD_reg     <= ALU_SrcD;
                    Mem_WriteD_reg   <= Mem_WriteD;
                    Result_SrcD_reg  <= Result_SrcD;
                    BranchD_reg      <= BranchD;
                    ALU_ControlD_reg <= ALU_ControlD;
                    RD1D_reg         <= RD1D;
                    RD2D_reg         <= RD2D;
                    RDD_reg          <= InstrcD[11:7];
                    RS1D_reg         <= InstrcD[19:15];
                    RS2D_reg         <= InstrcD[24:20];
                    Imm_ExtD_reg     <= Imm_ExtD;
                    PCD_reg          <= PCD;
                    PC_Plus4D_reg    <= PC_Plus4D;
                end
        end

    assign Reg_WriteE = Reg_WriteD_reg;
    assign ALU_SrcE = ALU_SrcD_reg;
    assign Mem_WriteE = Mem_WriteD_reg;
    assign Result_SrcE = Result_SrcD_reg;
    assign BranchE = BranchD_reg;
    assign ALU_ControlE = ALU_ControlD_reg;
    assign RD1E = RD1D_reg;
    assign RD2E = RD2D_reg;
    assign RDE = RDD_reg;
    assign RS1E = RS1D_reg;
    assign RS2E = RS2D_reg;
    assign PCE = PCD_reg;
    assign PC_Plus4E = PC_Plus4D_reg;
    assign Imm_ExtE = Imm_ExtD_reg;


endmodule

module Execute_Cycle(clk, rst_n, Reg_WriteE, ALU_SrcE, Mem_WriteE, Result_SrcE, BranchE, ALU_ControlE, RD1E, RD2E, RDE, PCE, PC_Plus4E, Imm_ExtE, Forward_AE, Forward_BE, ResultW, Result_FwdM, PC_SrcE, PC_TargetE, Reg_WriteM, Mem_WriteM, Result_SrcM, RDM, ALU_OPM, RD2M, PC_Plus4M);

input clk, rst_n, Reg_WriteE, ALU_SrcE, Mem_WriteE, BranchE;
input [1:0] Forward_AE, Forward_BE, Result_SrcE;
input [2:0] ALU_ControlE;
input [4:0] RDE;
input [31:0] RD1E, RD2E, PCE, PC_Plus4E, Imm_ExtE, ResultW, Result_FwdM;
output PC_SrcE, Reg_WriteM, Mem_WriteM;
output [1:0] Result_SrcM;
output [4:0] RDM;
output [31:0] PC_TargetE, ALU_OPM, RD2M, PC_Plus4M;

wire clk, rst_n, Reg_WriteE, ALU_SrcE, Mem_WriteE, BranchE, PC_SrcE, Reg_WriteM, Mem_WriteM, zero_E;
wire [1:0] Forward_AE, Forward_BE, Result_SrcE, Result_SrcM;
wire [4:0] RDE, RDM;
wire [31:0] RD1E, RD2E, PCE, PC_Plus4E, Imm_ExtE, ResultW, Result_FwdM, PC_TargetE, ALU_OPM, RD2M, PC_Plus4M, SrcA, SrcB_Forwarded, SrcB, RD_E;

reg Reg_WriteE_reg, Mem_WriteE_reg;
reg [1:0]  Result_SrcE_reg;
reg [4:0]  RDE_reg;
reg [31:0] ALU_ResultE_reg, RD2E_reg, PC_Plus4E_reg;

    Hazard_Mux Hazard_MuxA (
                            .RD1 (RD1E),
                            .ResultW (ResultW),
                            .ALU_OPM (Result_FwdM),
                            .Forward_AE (Forward_AE),
                            .SrcA(SrcA)
                           );

    Hazard_Mux Hazard_MuxB (
                             .RD1(RD2E),
                             .ResultW (ResultW),
                             .ALU_OPM (Result_FwdM),
                             .Forward_AE (Forward_BE),
                             .SrcA (SrcB_Forwarded)
                           );

    ALU ALU (
             .ALU_Control(ALU_ControlE),
             .RS1(SrcA),
             .RS2(SrcB),
             .RD(RD_E),
             .zero (zero_E)
            );

    ALU_Mux ALU_Mux (
                     .ALU_SrcE(ALU_SrcE),
                     .RD2E(SrcB_Forwarded),
                     .Imm_ExtE(Imm_ExtE),
                     .ALU_B(SrcB)
                    );

    Adder1 Adder1 (
                   .PCE(PCE),
                   .Imm_ExtE(Imm_ExtE),
                   .PC_TargetE(PC_TargetE)
                  );

    assign PC_SrcE = BranchE & zero_E;

always @(posedge clk or negedge rst_n)
    begin

        if(rst_n == 1'b0)
            begin
                Reg_WriteE_reg <= 1'b0;
                Mem_WriteE_reg <= 1'b0;
                Result_SrcE_reg <= 2'b00;
                RDE_reg <= 5'b00000;
                RD2E_reg <= 32'h00000000;
                ALU_ResultE_reg <= 32'h00000000;
                PC_Plus4E_reg <= 32'h00000000;
            end
        else
            begin
                Reg_WriteE_reg <= Reg_WriteE;
                Mem_WriteE_reg <= Mem_WriteE;
                Result_SrcE_reg <= Result_SrcE;
                RDE_reg <= RDE;
                RD2E_reg <= SrcB_Forwarded;
                ALU_ResultE_reg <= RD_E;
                PC_Plus4E_reg <= PC_Plus4E;
            end

    end

    assign Reg_WriteM = Reg_WriteE_reg;
    assign Mem_WriteM = Mem_WriteE_reg;
    assign Result_SrcM = Result_SrcE_reg;
    assign RDM = RDE_reg;
    assign RD2M = RD2E_reg;
    assign ALU_OPM = ALU_ResultE_reg;
    assign PC_Plus4M = PC_Plus4E_reg;

endmodule

module Memory_Cycle(clk, rst_n, Result_SrcW, Reg_WriteM, Result_SrcM, Mem_WriteM, ALU_OPM, RD2M, PC_Plus4M, RDM, Reg_WriteW, Read_Data_W, RDW, ALU_OPW, PC_Plus4W, MMIO_Select, MMIO_Offset, MMIO_WriteEN, MMIO_ReadEN, MMIO_Write, MMIO_Read);

input clk, rst_n, Reg_WriteM, Mem_WriteM;
input [1:0] Result_SrcM;
input [4:0] RDM;
input [31:0] ALU_OPM, RD2M, PC_Plus4M, MMIO_Read;
output Reg_WriteW, MMIO_Select, MMIO_WriteEN, MMIO_ReadEN;
output [1:0] Result_SrcW;
output [4:0] RDW, MMIO_Offset;
output [31:0] ALU_OPW, PC_Plus4W, MMIO_Write, Read_Data_W;

wire clk, rst_n, Reg_WriteM, Mem_WriteM, Reg_WriteW, MMIO_Select, MMIO_WriteEN, MMIO_ReadEN, DMem_WE;
wire [1:0] Result_SrcM, Result_SrcW;
wire [4:0] RDM, RDW;
wire [31:0] ALU_OPM, RD2M, PC_Plus4M, ALU_OPW, PC_Plus4W, MMIO_Write, MMIO_Read, DMEM_R, Read_Sel;

reg Reg_WriteM_reg;
reg [1:0] Result_SrcM_reg;
reg [4:0] RDM_reg;
reg [31:0] ALU_OPM_reg, PC_Plus4M_reg, Read_DataM_reg;

    Data_MEM Data_MEM (
                       .clk(clk),
                       .rst_n(rst_n),
                       .Data_Address(ALU_OPM),
                       .WE1(DMem_WE),
                       .WD1(RD2M),
                       .Data_RD(DMEM_R)
                       );
    
    assign Read_Sel = MMIO_Select ? MMIO_Read : DMEM_R;

always @(posedge clk or negedge rst_n)
    begin
       
       if(rst_n == 1'b0)
            begin
                Reg_WriteM_reg <= 1'b0;
                Result_SrcM_reg <= 2'b00;
                RDM_reg <= 5'b000;
                PC_Plus4M_reg <= 32'h00000000;
                ALU_OPM_reg <= 32'h00000000;
                Read_DataM_reg <= 32'h00000000;
            end
        else
            begin
                Reg_WriteM_reg <= Reg_WriteM;
                Result_SrcM_reg <= Result_SrcM;
                RDM_reg <= RDM;
                PC_Plus4M_reg <= PC_Plus4M;
                ALU_OPM_reg <= ALU_OPM;
                Read_DataM_reg <= Read_Sel;
            end
    end
    
    assign MMIO_Select = (ALU_OPM[31:8] == 24'h000001);
    assign MMIO_Offset = ALU_OPM[4:0];
    assign MMIO_WriteEN = MMIO_Select && Mem_WriteM;
    assign MMIO_ReadEN = MMIO_Select && (!Mem_WriteM) && (Result_SrcM == 2'b01);
    assign MMIO_Write = RD2M;
    assign DMem_WE = (!MMIO_Select) && Mem_WriteM;
    assign Reg_WriteW  = Reg_WriteM_reg;
    assign Result_SrcW = Result_SrcM_reg;
    assign RDW = RDM_reg;
    assign ALU_OPW = ALU_OPM_reg;
    assign Read_Data_W = Read_DataM_reg;
    assign PC_Plus4W = PC_Plus4M_reg;

endmodule

module WriteBack_Cycle( Result_SrcW, ALU_OPW, Read_Data_W, PC_Plus4W, ResultW);

input [1:0] Result_SrcW;
input [31:0] ALU_OPW, Read_Data_W, PC_Plus4W;
output [31:0] ResultW;

    Result_Mux Result_Mux (
                           .Result_SrcW(Result_SrcW),
                           .ALU_OPW(ALU_OPW),
                           .Read_Data_W(Read_Data_W),
                           .ResultW(ResultW),
                           .PC_Plus4W(PC_Plus4W)
                           );

endmodule
