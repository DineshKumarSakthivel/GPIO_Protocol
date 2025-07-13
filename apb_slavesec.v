module apb_slavesec(
  input pclk, presetn, psel, penable, pwrite,
  input [31:0] paddr, pwdata, gpio_data_op,
  input gpio_inta_op,
  output pready, sysclk, sysrst,
  output reg gpio_we,
  output [31:0] gpio_addr,
  output reg [31:0] gpio_data_ip, prdata,
  output irq
);

parameter IDLE = 2'b00,
          ENABLE = 2'b10,
          SETUP = 2'b01;

reg [1:0] ps, ns;

initial begin
  prdata = 32'b0;
  gpio_data_ip = 32'b0;
  gpio_we = 1'b0;
end

always @(posedge pclk) begin
  if (!presetn)
    ps <= IDLE;
  else
    ps <= ns;
end

always @(*) begin
  ns = IDLE;
  case (ps)
    IDLE:   if (psel && !penable) ns = SETUP;
           else if (!psel && !penable) ns = IDLE;
    SETUP:  if (psel && penable) ns = ENABLE;
           else if (psel && !penable) ns = SETUP;
    ENABLE: if (psel && penable) ns = ENABLE;
           else if (!psel && !penable) ns = IDLE;
           else if (psel && !penable) ns = SETUP;
  endcase
end

assign sysclk = pclk;
assign sysrst = ~presetn;
assign gpio_addr = paddr;
assign irq = gpio_inta_op;

always @(*) begin
  if (pwrite && ps == ENABLE) begin
    gpio_data_ip = pwdata;
    gpio_we = 1'b1;
    prdata = prdata;
  end else if (!pwrite && ps == ENABLE) begin
    prdata = gpio_data_op;
    gpio_data_ip = gpio_data_ip;
    gpio_we = 1'b0;
  end else begin
    gpio_data_ip = 32'b0;
    prdata = 32'b0;
    gpio_we = 1'b0;
  end
end

assign pready = (ps == ENABLE) ? 1'b1 : 1'b0;

endmodule


module apb_slave_int_tb();

  reg pclk, presetn, psel, penable, pwrite;
  reg [31:0] paddr, pwdata, gpio_data_op;
  reg gpio_inta_op;

  wire pready, sysclk, sysrst, gpio_we;
  wire [31:0] gpio_addr, gpio_data_ip, prdata;
  wire irq;

  apb_slavesec DUT (
    .pclk(pclk), .presetn(presetn), .psel(psel), .penable(penable), .pwrite(pwrite),
    .paddr(paddr), .pwdata(pwdata), .gpio_data_op(gpio_data_op), .gpio_inta_op(gpio_inta_op),
    .pready(pready), .sysclk(sysclk), .sysrst(sysrst), .gpio_we(gpio_we),
    .gpio_addr(gpio_addr), .gpio_data_ip(gpio_data_ip), .prdata(prdata), .irq(irq)
  );

  initial begin
    pclk = 0;
    forever #5 pclk = ~pclk;
  end

  initial begin
    $dumpfile("apb_wave.vcd");
    $dumpvars(0, apb_slave_int_tb);
  end

  task r();
  begin
    @(negedge pclk);
    presetn = 1'b0;
    @(negedge pclk);
    presetn = 1'b1;
  end
  endtask

  task in(input p, q, r, input [31:0] pa, pw);
  begin
    @(negedge pclk);
    psel = p;
    penable = q;
    pwrite = r;
    paddr = pa;
    pwdata = pw;
  end
  endtask

  task res(input [31:0] g, input a);
  begin
    @(negedge pclk);
    gpio_data_op = g;
    gpio_inta_op = a;
  end
  endtask

  initial begin
    presetn = 1;
    psel = 0; penable = 0; pwrite = 0;
    paddr = 0; pwdata = 0;
    gpio_data_op = 0; gpio_inta_op = 0;

    r;

    in(1'b1, 1'b0, 1'b1, 32'h34567812, 32'h46789971);
    #20;
    in(1'b1, 1'b1, 1'b1, 32'h34567812, 32'h34578912);
    #20;

    in(1'b1, 1'b0, 1'b0, 32'h34567812, 32'h00000000);
    res(32'hABCD1234, 1'b1);
    #20;
    in(1'b1, 1'b1, 1'b0, 32'h34567812, 32'h00000000);
    #20;

    #100;
    $finish;
  end

endmodule

