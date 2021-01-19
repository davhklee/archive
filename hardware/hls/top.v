module top(
//    input wire i_clk
);

    wire i_clk;
    wire reset;

    // instantiate reset_release
    reset_release u0 (
        .ninit_done (reset)
    );

    config_clock u1 (
        .clkout (i_clk)
    );

    wire [32-1:0] master_address_;
    wire [32-1:0] master_readdata_;
    wire          master_read_;
    wire          master_write_;
    wire [32-1:0] master_writedata_;
    wire          master_waitrequest_;
    wire          master_readdatavalid_;
    wire [4-1:0]  master_byteenable_;

    // instantiate jtag_avmm_bridge
    jtag_avmm_bridge u2 (
        .clk_clk               (i_clk),
	.clk_reset_reset       (reset),
	.master_reset_reset    (master_reset_reset_),
	.master_address        (master_address_),
	.master_readdata       (master_readdata_),
	.master_read           (master_read_),
	.master_write          (master_write_),
	.master_writedata      (master_writedata_),
	.master_waitrequest    (master_waitrequest_),
	.master_readdatavalid  (master_readdatavalid_),
	.master_byteenable     (master_byteenable_)
    );

    wire [32*10-1:0] i_data;
    wire [32*10-1:0] o_data;

    // instantiate avmm_regmap
    avmm_regmap #(
        .NUM_READ_WRITE_REG (10),
        .NUM_READ_ONLY_REG (10),
    ) u3 (
	.clk               (i_clk),
	.reset             (reset),
	.sl_address        (master_address_),
	.sl_readdata       (master_readdata_),
	.sl_read           (master_read_),
	.sl_write          (master_write_),
	.sl_writedata      (master_writedata_),
	.sl_waitrequest    (master_waitrequest_),
	.sl_readdatavalid  (master_readdatavalid_),
	.sl_byteenable     (master_byteenable_),
	.i_read_write      (i_data),
	.o_read_only       (o_data)
    );

    // instantiate avmmtest
    avmmtest u4 (
        .clock     (i_clk),
	.resetn    (!reset),
	.returndata(o_data),
	.x         (i_data)
    );

endmodule
