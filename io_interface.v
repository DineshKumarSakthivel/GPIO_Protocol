module io_interface (
    input  wire [31:0] out_pad_o,
    input  wire [31:0] oen_padoe_o,
    output wire [31:0] in_pad_i,
    inout  wire [31:0] io_pad,
    input  wire        ext_clk_pad_i,
    output wire        gpio_eclk
);

genvar i;
generate
    for (i = 0; i < 32; i = i + 1) begin : io_buf
        assign io_pad[i]   = (oen_padoe_o[i] ? out_pad_o[i] : 1'bz);
        assign in_pad_i[i] = io_pad[i];
    end
endgenerate

assign gpio_eclk = ext_clk_pad_i;

endmodule

module io_interface_tb;

    reg  [31:0] out_pad_o;
    reg  [31:0] oen_padoe_o;
    reg  [31:0] external_drv;
    reg         ext_clk_pad_i;

    wire [31:0] in_pad_i;
    wire [31:0] io_pad;
    wire        gpio_eclk;

    io_interface dut (
        .out_pad_o      (out_pad_o),
        .oen_padoe_o    (oen_padoe_o),
        .in_pad_i       (in_pad_i),
        .io_pad         (io_pad),
        .ext_clk_pad_i  (ext_clk_pad_i),
        .gpio_eclk      (gpio_eclk)
    );

    genvar j;
    generate
        for (j = 0; j < 32; j = j + 1) begin : ext_drv
            assign io_pad[j] = (~oen_padoe_o[j] ? external_drv[j] : 1'bz);
        end
    endgenerate

    initial begin
        out_pad_o      = 32'hAAAAAAAA;
        external_drv   = 32'h55555555;
        ext_clk_pad_i  = 1'b0;
        oen_padoe_o    = 32'hFFFFFFFF;
        #10;
        $display("[T=%0t] Case1: io_pad=0x%h, in_pad_i=0x%h", $time, io_pad, in_pad_i);

        oen_padoe_o    = 32'h00000000;
        #10;
        $display("[T=%0t] Case2: io_pad=0x%h, in_pad_i=0x%h", $time, io_pad, in_pad_i);

        oen_padoe_o    = 32'hF0F0F0F0;
        out_pad_o      = 32'h12345678;
        external_drv   = 32'h87654321;
        #10;
        $display("[T=%0t] Case3: io_pad=0x%h, in_pad_i=0x%h", $time, io_pad, in_pad_i);

        #5  ext_clk_pad_i = 1'b1;
        #5  ext_clk_pad_i = 1'b0;
        $display("[T=%0t] gpio_eclk = %b", $time, gpio_eclk);

        $finish;
    end

endmodule

