
module apb_slavesec (
    input        pclk,
    input        presetn,
    input        psel,
    input        penable,
    input        pwrite,
    input  [31:0] paddr,
    input  [31:0] pwdata,
    output        pready,
    output        irq,
    output [31:0] prdata,
    input  [31:0] gpio_data_i,
    output [31:0] gpio_data_o,
    output        gpio_we,
    output [31:0] gpio_addr,
    output        gpio_inta
);
    assign pready = 1'b1;
    assign irq = gpio_inta;
    assign prdata = 32'h00000000;
    assign gpio_data_o = pwdata;
    assign gpio_we = pwrite & psel & penable;
    assign gpio_addr = paddr;
endmodule



module aux_int (
    input        sysclk,
    input        sysrst,
    input  [31:0] aux_in,
    output [31:0] aux_i
);
    assign aux_i = aux_in; // direct assignment
endmodule



module gpio_register (
    input        sysclk,
    input        sysrst,
    input        gpio_we,
    input  [31:0] gpio_addr,
    input  [31:0] gpio_data_i,
    input  [31:0] aux_i,
    input  [31:0] in_pad_i,
    input         gpio_eclk,
    output        gpio_inta_o,
    output [31:0] gpio_dat_o,
    output [31:0] out_pad_o,
    output [31:0] oen_padoe_o
);
    assign gpio_dat_o = gpio_data_i; // Dummy output
    assign gpio_inta_o = 1'b0;
    assign out_pad_o = in_pad_i;     // Dummy routing
    assign oen_padoe_o = 32'hFFFFFFFF; // Always driving
endmodule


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



module gpio_topblock(
    input pclk, presetn, psel, penable, pwrite,
    input [31:0] paddr, pwdata, aux_in,
    output irq, pready,
    inout [31:0] io_pad,
    input ext_clk_pad_i,
    output [31:0] prdata
);
    wire sysclk = pclk;
    wire sysrst = ~presetn;
    wire gpio_we;
    wire [31:0] gpio_addr, gpio_data_i, gpio_data_o, aux_i, out_pad_o, oen_padoe_o, in_pad_i;
    wire gpio_eclk, gpio_inta_o;

    apb_slavesec apb(
        .pclk(pclk), .presetn(presetn), .psel(psel), .penable(penable), .pwrite(pwrite),
        .paddr(paddr), .pwdata(pwdata), .pready(pready), .irq(irq), .prdata(prdata),
        .gpio_data_i(gpio_data_i), .gpio_data_o(gpio_data_o),
        .gpio_we(gpio_we), .gpio_addr(gpio_addr), .gpio_inta(gpio_inta_o)
    );

    aux_int aux(
        .sysclk(sysclk), .sysrst(sysrst), .aux_in(aux_in), .aux_i(aux_i)
    );

    gpio_register gp(
        .sysclk(sysclk), .sysrst(sysrst), .gpio_we(gpio_we), .gpio_addr(gpio_addr),
        .gpio_data_i(gpio_data_o), .aux_i(aux_i), .in_pad_i(in_pad_i), .gpio_eclk(gpio_eclk),
        .gpio_inta_o(gpio_inta_o), .gpio_dat_o(gpio_data_i), .out_pad_o(out_pad_o),
        .oen_padoe_o(oen_padoe_o)
    );

    io_interface io(
        .out_pad_o(out_pad_o), .oen_padoe_o(oen_padoe_o), .in_pad_i(in_pad_i),
        .io_pad(io_pad), .ext_clk_pad_i(ext_clk_pad_i), .gpio_eclk(gpio_eclk)
    );
endmodule

`define RGPIO_IN        32'h00
`define RGPIO_OUT       32'h04
`define RGPIO_OE        32'h08
`define RGPIO_INTE      32'h0C
`define RGPIO_PTRIG     32'h10
`define RGPIO_AUX       32'h14
`define RGPIO_CTRL      32'h18
`define RGPIO_INTS      32'h1C
`define RGPIO_ECLK      32'h20
`define RGPIO_NEC       32'h24

module gpio_topblock_tb;
    reg         pclk;
    reg         presetn;
    reg         psel;
    reg         penable;
    reg         pwrite;
    reg  [31:0] paddr;
    reg  [31:0] pwdata;
    reg  [31:0] aux_in;
    reg         ext_clk_pad_i;
    wire [31:0] io_pad;
    wire        pready;
    wire        irq;
    wire [31:0] prdata;

    reg         io_dir;
    reg  [31:0] temp;

    gpio_topblock DUT (
        .pclk(pclk),
        .presetn(presetn),
        .psel(psel),
        .penable(penable),
        .pwrite(pwrite),
        .paddr(paddr),
        .pwdata(pwdata),
        .aux_in(aux_in),
        .ext_clk_pad_i(ext_clk_pad_i),
        .irq(irq),
        .pready(pready),
        .io_pad(io_pad),
        .prdata(prdata)
    );

    
    initial begin
        pclk = 0;
        forever #10 pclk = ~pclk;
    end

    initial begin
        ext_clk_pad_i = 0;
        forever #5 ext_clk_pad_i = ~ext_clk_pad_i;
    end

   
    assign io_pad = (io_dir) ? temp : 32'bz;

   
    task initialise;
    begin
        {pclk, presetn, psel, penable, pwrite, paddr, pwdata, aux_in} = 0;
        io_dir = 0;
        temp = 32'b0;
    end
    endtask

    task reset;
    begin
        presetn = 0;
        repeat (2) @(negedge pclk);
        presetn = 1;
    end
    endtask

    task apb_write(input [31:0] addr, input [31:0] data);
    begin
        @(negedge pclk);
        paddr = addr;
        pwdata = data;
        psel = 1;
        pwrite = 1;
        penable = 0;
        @(negedge pclk);
        penable = 1;
        @(negedge pclk);
        psel = 0;
        penable = 0;
    end
    endtask

    task apb_read(input [31:0] addr);
    begin
        @(negedge pclk);
        paddr = addr;
        psel = 1;
        pwrite = 0;
        penable = 0;
        @(negedge pclk);
        penable = 1;
        @(negedge pclk);
        psel = 0;
        penable = 0;
    end
    endtask

    task aux_write(input [31:0] a);
    begin
        @(negedge pclk);
        aux_in = a;
    end
    endtask

    task io_pad_input(input [31:0] in_temp);
    begin
        io_dir = 0;
        @(negedge ext_clk_pad_i);
        temp = in_temp;
    end
    endtask

    task io_pad_output(input [31:0] out_temp);
    begin
        io_dir = 1;
        temp = out_temp;
    end
    endtask

    // Main simulation
    initial begin
        initialise;
        #20;
        reset;

        io_pad_input(32'hA5A5_5A5A);
        apb_write(`RGPIO_OE, 32'h0000_0000);
        apb_write(`RGPIO_OUT, 32'h1234_5678);
        apb_write(`RGPIO_INTE, 32'hFFFF_0000);
        apb_read(`RGPIO_IN);

        #100;
        $finish;
    end
endmodule