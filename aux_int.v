module aux_int (
    input  wire        sys_clk,
    input  wire        sys_rst,
    input  wire [31:0] aux_in,
    output wire [31:0] aux_ip
);

    reg [31:0] aux_reg;

    always @(posedge sys_clk) begin
        aux_reg <= aux_in;
    end

    assign aux_ip = sys_rst ? 32'b0 : aux_reg;

endmodule

`timescale 1ns/1ps


module aux_int_tb;

    reg         sys_clk = 0;
    reg         sys_rst;
    reg  [31:0] aux_in;
    wire [31:0] aux_ip;

    aux_int dut (
        .sys_clk(sys_clk),
        .sys_rst(sys_rst),
        .aux_in(aux_in),
        .aux_ip(aux_ip)
    );

    always #5 sys_clk = ~sys_clk;

    initial begin
        $dumpfile("wave.vcd");
        $dumpvars(0, aux_int_tb);
    end

    initial begin
        sys_rst = 1;
        aux_in  = 32'hDEADBEEF;
        @(posedge sys_clk); #1;
        sys_rst = 0;
        aux_in  = 32'hCAFEBABE;
        @(posedge sys_clk); #1;
        aux_in = 32'h12345678;
        @(posedge sys_clk); #1;
        sys_rst = 1;
        @(posedge sys_clk); #1;
    end

    always @(posedge sys_clk)
        $display("CLK RISE at %t | aux_in = %h | aux_ip = %h | rst = %b", $time, aux_in, aux_ip, sys_rst);

    initial begin
        #100 $finish;
    end

endmodule
