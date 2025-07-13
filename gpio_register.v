`define RGPIO_IN        32'h0
`define RGPIO_OUT       32'h4
`define RGPIO_OE        32'h8
`define RGPIO_INTE      32'hc
`define RGPIO_PTRIG     32'h10
`define RGPIO_AUX       32'h14
`define RGPIO_CTRL      32'h18
`define RGPIO_INTS      32'h1C
`define RGPIO_ECLK      32'h20
`define RGPIO_NEC       32'h24

`define RGPIO_CTRL_INTE 0
`define RGPIO_CTRL_INTS 1

module gpio_register (
    input wire         sysclk,
    input wire         sysrst,
    input wire         gpio_we,
    input wire [31:0]  gpio_addr,
    input wire [31:0]  gpio_data_i,
    input wire [31:0]  in_pad_i,
    input wire         gpio_eclk,
    input wire [31:0]  aux_i,
    output reg         gpio_inta_o,
    output reg [31:0]  gpio_dat_o,
    output wire [31:0] out_pad_o,
    output wire [31:0] oen_padoe_o
);

reg [31:0] rgpio_in;
reg [31:0] rgpio_out;
reg [31:0] rgpio_oe;
reg [31:0] rgpio_inte;
reg [31:0] rgpio_ptrig;
reg [31:0] rgpio_aux;
reg [1:0]  rgpio_ctrl;
reg [31:0] rgpio_ints;
reg [31:0] rgpio_eclk;
reg [31:0] rgpio_nec;

reg [31:0] pextc_sampled;
reg [31:0] nextc_sampled;
reg [31:0] data_reg;

wire [31:0] extc_in = (~rgpio_nec & pextc_sampled) | (rgpio_nec & nextc_sampled);
wire [31:0] in_m = (rgpio_eclk & extc_in) | (~rgpio_eclk & in_pad_i);

always @(posedge sysclk or posedge sysrst) begin
    if (sysrst)
        rgpio_out <= 32'b0;
    else if ((gpio_addr == `RGPIO_OUT) && gpio_we)
        rgpio_out <= gpio_data_i;
end

always @(posedge sysclk or posedge sysrst) begin
    if (sysrst)
        rgpio_oe <= 32'b0;
    else if ((gpio_addr == `RGPIO_OE) && gpio_we)
        rgpio_oe <= gpio_data_i;
end

always @(posedge sysclk or posedge sysrst) begin
    if (sysrst)
        rgpio_inte <= 32'b0;
    else if ((gpio_addr == `RGPIO_INTE) && gpio_we)
        rgpio_inte <= gpio_data_i;
end

always @(posedge sysclk or posedge sysrst) begin
    if (sysrst)
        rgpio_ptrig <= 32'b0;
    else if ((gpio_addr == `RGPIO_PTRIG) && gpio_we)
        rgpio_ptrig <= gpio_data_i;
end

always @(posedge sysclk or posedge sysrst) begin
    if (sysrst)
        rgpio_aux <= 32'b0;
    else if ((gpio_addr == `RGPIO_AUX) && gpio_we)
        rgpio_aux <= gpio_data_i;
end

always @(posedge sysclk or posedge sysrst) begin
    if (sysrst)
        rgpio_eclk <= 32'b0;
    else if ((gpio_addr == `RGPIO_ECLK) && gpio_we)
        rgpio_eclk <= gpio_data_i;
end

always @(posedge sysclk or posedge sysrst) begin
    if (sysrst)
        rgpio_nec <= 32'b0;
    else if ((gpio_addr == `RGPIO_NEC) && gpio_we)
        rgpio_nec <= gpio_data_i;
end

always @(posedge sysclk or posedge sysrst) begin
    if (sysrst)
        rgpio_ctrl <= 2'b00;
    else if ((gpio_addr == `RGPIO_CTRL) && gpio_we)
        rgpio_ctrl <= gpio_data_i[1:0];
end

always @(posedge gpio_eclk or posedge sysrst) begin
    if (sysrst)
        pextc_sampled <= 32'b0;
    else
        pextc_sampled <= in_pad_i;
end

always @(negedge gpio_eclk or posedge sysrst) begin
    if (sysrst)
        nextc_sampled <= 32'b0;
    else
        nextc_sampled <= in_pad_i;
end

always @(posedge sysclk or posedge sysrst) begin
    if (sysrst)
        rgpio_in <= 32'b0;
    else
        rgpio_in <= in_m;
end

wire [31:0] edge_trigger = (rgpio_ptrig & (~rgpio_in) & in_m);
wire [31:0] irq_pending = rgpio_inte & edge_trigger;

always @(posedge sysclk or posedge sysrst) begin
    if (sysrst)
        rgpio_ints <= 32'b0;
    else
        rgpio_ints <= irq_pending;
end

always @(*) begin
    if (rgpio_ctrl[`RGPIO_CTRL_INTE])
        gpio_inta_o = |irq_pending;
    else
        gpio_inta_o = 1'b0;
end

assign out_pad_o   = rgpio_out;
assign oen_padoe_o = rgpio_oe;

always @(*) begin
    case (gpio_addr)
        `RGPIO_IN     : data_reg = rgpio_in;
        `RGPIO_OUT    : data_reg = rgpio_out;
        `RGPIO_OE     : data_reg = rgpio_oe;
        `RGPIO_INTE   : data_reg = rgpio_inte;
        `RGPIO_PTRIG  : data_reg = rgpio_ptrig;
        `RGPIO_AUX    : data_reg = rgpio_aux;
        `RGPIO_CTRL   : data_reg = {30'b0, rgpio_ctrl};
        `RGPIO_INTS   : data_reg = rgpio_ints;
        `RGPIO_ECLK   : data_reg = rgpio_eclk;
        `RGPIO_NEC    : data_reg = rgpio_nec;
        default       : data_reg = 32'b0;
    endcase
end

always @(posedge sysclk or posedge sysrst) begin
    if (sysrst)
        gpio_dat_o <= 32'b0;
    else
        gpio_dat_o <= data_reg;
end

endmodule
`timescale 1ns/1ps

module gpio_register_tb;

reg         sysclk;
reg         sysrst;
reg         gpio_we;
reg  [31:0] gpio_addr;
reg  [31:0] gpio_data_i;
reg  [31:0] in_pad_i;
reg         gpio_eclk;
reg  [31:0] aux_i;

wire        gpio_inta_o;
wire [31:0] gpio_dat_o;
wire [31:0] out_pad_o;
wire [31:0] oen_padoe_o;

gpio_register uut (
    .sysclk      (sysclk),
    .sysrst      (sysrst),
    .gpio_we     (gpio_we),
    .gpio_addr   (gpio_addr),
    .gpio_data_i (gpio_data_i),
    .in_pad_i    (in_pad_i),
    .gpio_eclk   (gpio_eclk),
    .aux_i       (aux_i),
    .gpio_inta_o (gpio_inta_o),
    .gpio_dat_o  (gpio_dat_o),
    .out_pad_o   (out_pad_o),
    .oen_padoe_o (oen_padoe_o)
);

initial begin
    sysclk = 0;
    forever #10 sysclk = ~sysclk;
end

initial begin
    sysrst      = 1;
    gpio_we     = 0;
    gpio_addr   = 0;
    gpio_data_i = 0;
    in_pad_i    = 0;
    gpio_eclk   = 0;
    aux_i       = 0;

    repeat (5) @(posedge sysclk);
    sysrst = 0;
    @(posedge sysclk);

    write_reg(`RGPIO_OUT,   32'hA5A5A5A5);
    write_reg(`RGPIO_OE,    32'h0000FFFF);
    write_reg(`RGPIO_INTE,  32'h00000001);
    write_reg(`RGPIO_PTRIG, 32'h00000001);
    write_reg(`RGPIO_CTRL,  {30'b0, 2'b01});
    write_reg(`RGPIO_ECLK,  32'h00000001);
    write_reg(`RGPIO_NEC,   32'h00000000);

    in_pad_i = 32'h1;
    #25;
    in_pad_i = 32'h0;
    #25;

    gpio_eclk = 1; #15;
    gpio_eclk = 0; #15;

    read_reg(`RGPIO_INTS);
    read_reg(`RGPIO_IN);
    read_reg(`RGPIO_OUT);
    read_reg(`RGPIO_OE);

    #50;
    $finish;
end

task write_reg(input [31:0] addr, input [31:0] data);
begin
    @(posedge sysclk);
    gpio_addr   = addr;
    gpio_data_i = data;
    gpio_we     = 1;
    @(posedge sysclk);
    gpio_we     = 0;
    gpio_addr   = 0;
    gpio_data_i = 0;
end
endtask

task read_reg(input [31:0] addr);
begin
    @(posedge sysclk);
    gpio_addr = addr;
    @(posedge sysclk);
    $display("%0t ns | Read Addr=0x%0h -> Data=0x%0h", $time, addr, gpio_dat_o);
    gpio_addr = 0;
end
endtask

initial begin
    $dumpfile("gpio_register_tb.vcd");
    $dumpvars(0, gpio_register_tb);
end

endmodule

