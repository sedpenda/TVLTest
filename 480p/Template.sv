module emu
(
	`include "sys/emu_ports.vh"
);

assign LED_USER  = 1'b0;
assign LED_DISK  = 2'b00;
assign LED_POWER = 2'b00;
assign BUTTONS   = 2'b00;

assign VIDEO_ARX = 12'd4;
assign VIDEO_ARY = 12'd3;

assign AUDIO_S   = 1'b0;
assign AUDIO_L   = 16'd0;
assign AUDIO_R   = 16'd0;
assign AUDIO_MIX = 2'd0;

assign VGA_SCALER         = 1'b0;
assign VGA_DISABLE        = 1'b0;
assign VGA_SL             = 2'd0;
assign VGA_F1             = 1'b0;

`include "build_id.v"
localparam CONF_STR = {
    "TVLTEST480P;;",
    "-;",
    "O12,Pattern,Calibration Guide,EIA Chart,Horizontal Sweep,Multi;",
    "O5,Contrast,75 IRE,100 IRE;",
    "O6,Edge Filter,Soft (Analog),Sharp (Digital);",
    "O7,Channel,White (RGB),Green Only;",
    "-;",
    "O8C,H-Pos (Right/Left),0,+1,+2,+3,+4,+5,+6,+7,+8,+9,+10,+11,-11,-10,-9,-8,-7,-6,-5,-4,-3,-2,-1;",
    "ODG,V-Pos (Down/Up),0,+1,+2,+3,+4,+5,+6,+7,-7,-6,-5,-4,-3,-2,-1;",
    "-;",
    "R0,Reset;",
    "V,v",`BUILD_DATE
};

wire [63:0] status;
wire  [1:0] buttons;
wire        forced_scandoubler;
wire        ioctl_download;
wire        ioctl_wr;
wire [24:0] ioctl_addr;
wire  [7:0] ioctl_dout;
wire  [7:0] ioctl_index;
wire [31:0] joystick_0;
wire [31:0] joystick_1;

hps_io #(.CONF_STR(CONF_STR)) hps_io
(
    .clk_sys(clk_54m),
    .HPS_BUS(HPS_BUS),
    .buttons(buttons),
    .status(status),
    .forced_scandoubler(forced_scandoubler),
    .ioctl_download(ioctl_download),
    .ioctl_wr(ioctl_wr),
    .ioctl_addr(ioctl_addr),
    .ioctl_dout(ioctl_dout),
    .ioctl_index(ioctl_index),
    .joystick_0(joystick_0),
    .joystick_1(joystick_1)
);

wire clk_54m;
wire pll_locked;

pll pll
(
    .refclk(CLK_50M),
    .rst(1'b0),
    .outclk_0(clk_54m),
    .locked(pll_locked)
);

// D-Pad Left / Right Pattern Cycling + OSD Menu Sync
wire [31:0] joy_any   = joystick_0 | joystick_1;
wire        joy_right = joy_any[0];
wire        joy_left  = joy_any[1];

reg [1:0] osd_pat_prev;
reg       joy_r_prev, joy_l_prev;
reg [1:0] active_pat;

always @(posedge clk_54m) begin
    if (RESET | status[0] | ~pll_locked) begin
        osd_pat_prev <= status[2:1];
        joy_r_prev   <= 1'b0;
        joy_l_prev   <= 1'b0;
        active_pat   <= status[2:1];
    end else begin
        osd_pat_prev <= status[2:1];
        joy_r_prev   <= joy_right;
        joy_l_prev   <= joy_left;

        if (status[2:1] != osd_pat_prev)
            active_pat <= status[2:1];
        else if (joy_right && !joy_r_prev)
            active_pat <= active_pat + 2'd1;
        else if (joy_left && !joy_l_prev)
            active_pat <= active_pat - 2'd1;
    end
end

assign CLK_VIDEO = clk_54m;
assign CE_PIXEL  = 1'b1;

wire       hsync, vsync;
wire       hblank, vblank;
wire [7:0] r_out, g_out, b_out;

tvl_gen tvl_gen_inst
(
    .clk         (clk_54m),
    .reset       (RESET | status[0] | ~pll_locked),
    .pattern_sel ({2'd0, active_pat}),
    .ire_75      (~status[5]),
    .soft_edge   (~status[6]),
    .green_only  (status[7]),
    .h_pos       (status[12:8]),
    .v_pos       (status[16:13]),
    .hsync       (hsync),
    .vsync       (vsync),
    .hblank      (hblank),
    .vblank      (vblank),
    .r           (r_out),
    .g           (g_out),
    .b           (b_out)
);

assign VGA_HS = hsync;
assign VGA_VS = vsync;
assign VGA_DE = ~(hblank | vblank);
assign VGA_R  = r_out;
assign VGA_G  = g_out;
assign VGA_B  = b_out;

endmodule
