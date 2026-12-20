module tvl_gen
(
    input  wire       clk,
    input  wire       reset,
    input  wire [3:0] pattern_sel,
    input  wire       ire_75,
    input  wire       soft_edge,
    input  wire       green_only,
    input  wire [4:0] h_pos,
    input  wire [3:0] v_pos,
    output reg        hsync,
    output reg        vsync,
    output reg        hblank,
    output reg        vblank,
    output reg  [7:0] r,
    output reg  [7:0] g,
    output reg  [7:0] b
);

// 2880 x 384p @ 85.500 MHz (3432 x 416 = 24.913 kHz HSync, 59.89 Hz VSync)
localparam H_ACTIVE = 12'd2880;
localparam H_FP     = 12'd156;
localparam H_SYNC   = 12'd252;
localparam H_TOTAL  = 12'd3432;

localparam V_ACTIVE = 9'd384;
localparam V_FP     = 9'd8;
localparam V_SYNC   = 9'd3;
localparam V_TOTAL  = 9'd416;

reg [11:0] h_cnt;
reg  [8:0] v_cnt;
reg  [3:0] sub9;
reg  [8:0] help_x;

always @(posedge clk) begin
    if (reset) begin
        h_cnt  <= 12'd0;
        v_cnt  <= 9'd0;
        sub9   <= 4'd0;
        help_x <= 9'd0;
    end else if (h_cnt == H_TOTAL - 12'd1) begin
        h_cnt  <= 12'd0;
        sub9   <= 4'd0;
        help_x <= 9'd0;
        if (v_cnt == V_TOTAL - 9'd1)
            v_cnt <= 9'd0;
        else
            v_cnt <= v_cnt + 9'd1;
    end else begin
        h_cnt <= h_cnt + 12'd1;
        if (h_cnt < H_ACTIVE - 12'd1) begin
            if (sub9 == 4'd8) begin
                sub9   <= 4'd0;
                help_x <= help_x + 9'd1;
            end else begin
                sub9 <= sub9 + 4'd1;
            end
        end else begin
            sub9   <= 4'd0;
            help_x <= 9'd0;
        end
    end
end

reg signed [8:0] h_off_target;
always @(*) begin
    case (h_pos)
        5'd0:    h_off_target =  9'sd0;
        5'd1:    h_off_target =  9'sd10;
        5'd2:    h_off_target =  9'sd20;
        5'd3:    h_off_target =  9'sd30;
        5'd4:    h_off_target =  9'sd40;
        5'd5:    h_off_target =  9'sd50;
        5'd6:    h_off_target =  9'sd60;
        5'd7:    h_off_target =  9'sd70;
        5'd8:    h_off_target =  9'sd80;
        5'd9:    h_off_target =  9'sd90;
        5'd10:   h_off_target =  9'sd100;
        5'd11:   h_off_target =  9'sd110;
        5'd12:   h_off_target = -9'sd110;
        5'd13:   h_off_target = -9'sd100;
        5'd14:   h_off_target = -9'sd90;
5'd15:   h_off_target = -9'sd80;
5'd16:   h_off_target = -9'sd70;
5'd17:   h_off_target = -9'sd60;
5'd18:   h_off_target = -9'sd50;
5'd19:   h_off_target = -9'sd40;
5'd20:   h_off_target = -9'sd30;
5'd21:   h_off_target = -9'sd20;
5'd22:   h_off_target = -9'sd10;
default: h_off_target =  9'sd0;
endcase
end
reg signed [5:0] v_off;
always @(*) begin
case (v_pos)
4'd0:    v_off =  6'sd0;
4'd1:    v_off =  6'sd2;
4'd2:    v_off =  6'sd4;
4'd3:    v_off =  6'sd6;
4'd4:    v_off =  6'sd8;
4'd5:    v_off =  6'sd10;
4'd6:    v_off =  6'sd12;
4'd7:    v_off =  6'sd14;
4'd8:    v_off = -6'sd14;
4'd9:    v_off = -6'sd12;
4'd10:   v_off = -6'sd10;
4'd11:   v_off = -6'sd8;
4'd12:   v_off = -6'sd6;
4'd13:   v_off = -6'sd4;
4'd14:   v_off = -6'sd2;
default: v_off =  6'sd0;
endcase
end
reg signed [8:0] h_off_cur;
always @(posedge clk) begin
if (reset) begin
h_off_cur <= 9'sd0;
end else if (h_cnt == 12'd0 && v_cnt == 9'd0) begin
if (h_off_cur < h_off_target)
h_off_cur <= h_off_cur + 9'sd2;
else if (h_off_cur > h_off_target)
h_off_cur <= h_off_cur - 9'sd2;
end
end
wire signed [12:0] hs_start = $signed({1'b0, H_ACTIVE + H_FP}) - {{4{h_off_cur[8]}}, h_off_cur};
wire signed [12:0] hs_end   = hs_start + $signed({1'b0, H_SYNC});
wire signed [9:0]  vs_start = $signed({1'b0, V_ACTIVE + V_FP}) - {{4{v_off[5]}}, v_off};
wire signed [9:0]  vs_end   = vs_start + $signed({1'b0, V_SYNC});
wire active_h  = (h_cnt < H_ACTIVE);
wire active_v  = (v_cnt < V_ACTIVE);
wire active    = active_h & active_v;
wire hsync_raw = ~(($signed({1'b0, h_cnt}) >= hs_start) && ($signed({1'b0, h_cnt}) < hs_end));
wire vsync_raw = ~(($signed({1'b0, v_cnt}) >= vs_start) && ($signed({1'b0, v_cnt}) < vs_end));
// Vertical Mirroring for Full 2880x384 EIA Chart + Line-Doubled 320x192 Guide
wire [7:0] help_y = v_cnt[8:1];
wire [7:0] eia_y  = (v_cnt < 9'd192) ? v_cnt[7:0] : (9'd383 - v_cnt);
(* ram_init_file = "eia_chart.mif" *)   reg [3:0] eia_rom   [0:552959];
reg [19:0] rom_addr;
reg  [3:0] eia_val;

(* ram_init_file = "wedge_rom.mif" *)   reg [3:0] wedge_rom [0:10303];
reg [13:0] wedge_addr;
reg  [3:0] wedge_val;
reg  [3:0] wedge_val_d1;
wire [7:0] wedge_wy  = v_cnt - 9'd96;
wire [11:0] wedge_dx = (h_cnt >= 12'd1440) ? (h_cnt - 12'd1440) : (12'd1439 - h_cnt);
wire in_wedge_box    = (v_cnt >= 9'd96) && (v_cnt <= 9'd256) && (wedge_dx < 12'd56);
reg in_wedge_d1, in_wedge_d2;
(* ram_init_file = "help_screen.mif" *) reg       help_rom  [0:61439];
reg [15:0] help_addr;
reg        help_bit;
(* ram_init_file = "sweep_row.mif" *)   reg [2:0] sweep_rom [0:1439];
reg  [2:0] sweep_row_val;
wire [10:0] zone_x = h_cnt[11:1];
always @(posedge clk) begin
rom_addr      <= ({12'd0, eia_y} << 11) + ({12'd0, eia_y} << 9) + ({12'd0, eia_y} << 8) + ({12'd0, eia_y} << 6) + {8'd0, h_cnt};
    eia_val       <= eia_rom[rom_addr];
    wedge_addr    <= ({6'd0, wedge_wy} << 6) + {8'd0, wedge_dx[5:0]};
    wedge_val     <= wedge_rom[wedge_addr];
help_addr     <= ({8'd0, help_y} << 8) + ({8'd0, help_y} << 6) + {8'd0, help_x};
help_bit      <= help_rom[help_addr];
sweep_row_val <= sweep_rom[zone_x];
end
// 384p (24 kHz) Hardware 25/50/100 TVL Ruler for Horizontal Sweep
wire in_h_span = (h_cnt >= 12'd180) && (h_cnt <= 12'd2701);
wire h_base    = in_h_span && ((v_cnt == 9'd66) || (v_cnt == 9'd67) || (v_cnt == 9'd316) || (v_cnt == 9'd317));
reg [8:0] mod315;
always @(posedge clk) begin
if (h_cnt < 12'd180)
mod315 <= 9'd0;
else if (mod315 == 9'd314)
mod315 <= 9'd0;
else
mod315 <= mod315 + 9'd1;
end
wire tick_100 = in_h_span && (mod315 <= 9'd3);
wire tick_50  = in_h_span && ((mod315 == 9'd157) || (mod315 == 9'd158));
wire tick_25  = in_h_span && ((mod315 == 9'd78)  || (mod315 == 9'd79) || (mod315 == 9'd236) || (mod315 == 9'd237));
wire in_tick_y100 = ((v_cnt >= 9'd35) && (v_cnt <= 9'd65)) || ((v_cnt >= 9'd318) && (v_cnt <= 9'd348));
wire in_tick_y50  = ((v_cnt >= 9'd45) && (v_cnt <= 9'd65)) || ((v_cnt >= 9'd318) && (v_cnt <= 9'd338));
wire in_tick_y25  = ((v_cnt >= 9'd55) && (v_cnt <= 9'd65)) || ((v_cnt >= 9'd318) && (v_cnt <= 9'd328));
wire in_lbl_y = ((v_cnt >= 9'd18) && (v_cnt <= 9'd27)) || ((v_cnt >= 9'd356) && (v_cnt <= 9'd365));
wire [2:0] h_lbl_row = (v_cnt <= 9'd27) ? ((v_cnt - 9'd18) >> 1) : ((v_cnt - 9'd356) >> 1);
wire [12:0] h_shifted = {1'b0, h_cnt} + 13'd40;
reg  [8:0]  lbl_mod;
reg  [3:0]  lbl_idx;
always @(posedge clk) begin
if (h_shifted < 13'd180) begin
lbl_mod <= 9'd0;
lbl_idx <= 4'd0;
end else if (lbl_mod == 9'd314) begin
lbl_mod <= 9'd0;
lbl_idx <= lbl_idx + 4'd1;
end else begin
lbl_mod <= lbl_mod + 9'd1;
end
end
function [14:0] get_glyph;
input [3:0] d;
begin
case (d)
4'd0:    get_glyph = 15'b111_101_101_101_111;
4'd1:    get_glyph = 15'b010_110_010_010_111;
4'd2:    get_glyph = 15'b111_001_111_100_111;
4'd3:    get_glyph = 15'b111_001_111_001_111;
4'd4:    get_glyph = 15'b101_101_111_001_001;
4'd5:    get_glyph = 15'b111_100_111_001_111;
4'd6:    get_glyph = 15'b111_100_111_101_111;
4'd7:    get_glyph = 15'b111_001_001_010_010;
4'd8:    get_glyph = 15'b111_101_111_101_111;
4'd9:    get_glyph = 15'b111_101_111_001_111;
default: get_glyph = 15'b000_000_000_000_000;
endcase
end
endfunction
wire in_hlbl_box = in_lbl_y && (h_shifted >= 13'd180) && (lbl_idx <= 4'd8) && (lbl_mod < 9'd88);
wire [1:0] h_cidx = (lbl_mod < 9'd22) ? 2'd0 : (lbl_mod < 9'd44) ? 2'd1 : (lbl_mod < 9'd66) ? 2'd2 : 2'd3;
wire [4:0] h_cx   = (h_cidx == 2'd0) ? lbl_mod[4:0] : (h_cidx == 2'd1) ? (lbl_mod - 9'd22) : (h_cidx == 2'd2) ? (lbl_mod - 9'd44) : (lbl_mod - 9'd66);
wire [1:0] h_ccol = (h_cx < 5'd6) ? 2'd0 : (h_cx < 5'd12) ? 2'd1 : 2'd2;
wire h_cin = in_hlbl_box && (h_cx < 5'd18);
reg [15:0] h_lbl_digits;
always @(*) begin
case (lbl_idx)
4'd0:    h_lbl_digits = {4'd2, 4'd0, 4'd0, 4'd15};
4'd1:    h_lbl_digits = {4'd3, 4'd0, 4'd0, 4'd15};
4'd2:    h_lbl_digits = {4'd4, 4'd0, 4'd0, 4'd15};
4'd3:    h_lbl_digits = {4'd5, 4'd0, 4'd0, 4'd15};
4'd4:    h_lbl_digits = {4'd6, 4'd0, 4'd0, 4'd15};
4'd5:    h_lbl_digits = {4'd7, 4'd0, 4'd0, 4'd15};
4'd6:    h_lbl_digits = {4'd8, 4'd0, 4'd0, 4'd15};
4'd7:    h_lbl_digits = {4'd9, 4'd0, 4'd0, 4'd15};
default: h_lbl_digits = {4'd1, 4'd0, 4'd0, 4'd0};
endcase
end
wire [3:0] h_cdigit  = (h_cidx == 2'd0) ? h_lbl_digits[15:12] : (h_cidx == 2'd1) ? h_lbl_digits[11:8] : (h_cidx == 2'd2) ? h_lbl_digits[7:4] : h_lbl_digits[3:0];
wire [14:0] h_cglyph = get_glyph(h_cdigit);
wire [3:0] h_bpos    = 4'd14 - (({1'b0, h_lbl_row} << 1) + {1'b0, h_lbl_row} + {2'b0, h_ccol});
wire h_ruler_px      = h_base || (tick_100 && in_tick_y100) || (tick_50 && in_tick_y50) || (tick_25 && in_tick_y25) || (h_cin && h_cglyph[h_bpos]);
wire in_sweep_band   = (v_cnt >= 9'd70) && (v_cnt <= 9'd313);
// 7-Band Multi Sweep (384p)
reg [3:0] cnt_240;
reg [2:0] cnt_360, cnt_432;
reg [1:0] cnt_540, cnt_720;
reg [4:0] cnt_600;
reg bar_240, bar_360, bar_432, bar_540, bar_720;
wire bar_1080 = ~h_cnt[1];
always @(posedge clk) begin
if (!active_h) begin
cnt_240 <= 4'd0; bar_240 <= 1'b1; cnt_360 <= 3'd0; bar_360 <= 1'b1;
cnt_432 <= 3'd0; bar_432 <= 1'b1; cnt_540 <= 2'd0; bar_540 <= 1'b1;
cnt_600 <= 5'd0;                  cnt_720 <= 2'd0; bar_720 <= 1'b1;
end else begin
if (cnt_240 == 4'd8) begin cnt_240 <= 4'd0; bar_240 <= ~bar_240; end else cnt_240 <= cnt_240 + 4'd1;
if (cnt_360 == 3'd5) begin cnt_360 <= 3'd0; bar_360 <= ~bar_360; end else cnt_360 <= cnt_360 + 3'd1;
if (cnt_432 == 3'd4) begin cnt_432 <= 3'd0; bar_432 <= ~bar_432; end else cnt_432 <= cnt_432 + 3'd1;
if (cnt_540 == 2'd3) begin cnt_540 <= 2'd0; bar_540 <= ~bar_540; end else cnt_540 <= cnt_540 + 2'd1;
if (cnt_720 == 2'd2) begin cnt_720 <= 2'd0; bar_720 <= ~bar_720; end else cnt_720 <= cnt_720 + 2'd1;
if (cnt_600 == 5'd17) cnt_600 <= 5'd0; else cnt_600 <= cnt_600 + 5'd1;
end
end
reg [3:0] bar_600_gray4;
always @(*) begin
case (cnt_600)
5'd0, 5'd1, 5'd2, 5'd8, 5'd9, 5'd15, 5'd16: bar_600_gray4 = 4'd15;
5'd7, 5'd10:                                bar_600_gray4 = 4'd12;
5'd3, 5'd14:                                bar_600_gray4 = 4'd9;
default:                                    bar_600_gray4 = 4'd0;
endcase
end
wire [2:0] band_idx = (v_cnt < 9'd54)  ? 3'd0 : (v_cnt < 9'd108) ? 3'd1 : (v_cnt < 9'd162) ? 3'd2 :
(v_cnt < 9'd216) ? 3'd3 : (v_cnt < 9'd270) ? 3'd4 : (v_cnt < 9'd324) ? 3'd5 : 3'd6;
wire [8:0] band_y0  = ({6'd0, band_idx} << 5) + ({6'd0, band_idx} << 4) + ({6'd0, band_idx} << 2) + ({6'd0, band_idx} << 1);
wire [5:0] y_local  = v_cnt - band_y0;
wire [3:0] sweep_bar4 = (band_idx == 3'd0) ? (bar_240  ? 4'd15 : 4'd0) :
(band_idx == 3'd1) ? (bar_360  ? 4'd15 : 4'd0) :
(band_idx == 3'd2) ? (bar_432  ? 4'd15 : 4'd0) :
(band_idx == 3'd3) ? (bar_540  ? 4'd15 : 4'd0) :
(band_idx == 3'd4) ? bar_600_gray4             :
(band_idx == 3'd5) ? (bar_720  ? 4'd15 : 4'd0) :
(bar_1080 ? 4'd15 : 4'd0);
wire sweep_sep = (y_local >= 6'd52) && (band_idx != 3'd6);
reg [15:0] band_digits;
always @(*) begin
case (band_idx)
3'd0:    band_digits = {4'd15, 4'd2, 4'd4, 4'd0};
3'd1:    band_digits = {4'd15, 4'd3, 4'd6, 4'd0};
3'd2:    band_digits = {4'd15, 4'd4, 4'd3, 4'd2};
3'd3:    band_digits = {4'd15, 4'd5, 4'd4, 4'd0};
3'd4:    band_digits = {4'd15, 4'd6, 4'd0, 4'd0};
3'd5:    band_digits = {4'd15, 4'd7, 4'd2, 4'd0};
default: band_digits = {4'd1,  4'd0, 4'd8, 4'd0};
endcase
end
wire in_label_box = (h_cnt >= 12'd45) && (h_cnt < 12'd255) && (y_local >= 6'd11) && (y_local < 6'd41);
wire [2:0] font_row = (y_local < 6'd19) ? 3'd0 : (y_local < 6'd24) ? 3'd1 : (y_local < 6'd29) ? 3'd2 : (y_local < 6'd34) ? 3'd3 : 3'd4;
wire [1:0] char_idx = (h_cnt < 12'd105) ? 2'd0 : (h_cnt < 12'd150) ? 2'd1 : (h_cnt < 12'd195) ? 2'd2 : 2'd3;
wire [5:0] char_x   = (char_idx == 2'd0) ? (h_cnt - 12'd60) : (char_idx == 2'd1) ? (h_cnt - 12'd105) : (char_idx == 2'd2) ? (h_cnt - 12'd150) : (h_cnt - 12'd195);
wire in_char_area   = (h_cnt >= 12'd60) && (h_cnt < 12'd240) && (y_local >= 6'd14) && (y_local < 6'd39) && (char_x < 6'd36);
wire [1:0] font_col = (char_x < 6'd12) ? 2'd0 : (char_x < 6'd24) ? 2'd1 : 2'd2;
wire [3:0] cur_digit = (char_idx == 2'd0) ? band_digits[15:12] : (char_idx == 2'd1) ? band_digits[11:8] : (char_idx == 2'd2) ? band_digits[7:4] : band_digits[3:0];
wire [14:0] cur_glyph = get_glyph(cur_digit);
wire [3:0]  bit_pos   = 4'd14 - (({1'b0, font_row} << 1) + {1'b0, font_row} + {2'b0, font_col});
wire        label_px  = in_char_area && cur_glyph[bit_pos];
wire [3:0] sweep_gray4 = sweep_sep ? 4'd0 : in_label_box ? (label_px ? 4'd15 : 4'd0) : sweep_bar4;
// Bottom-Right Pattern Name Badge (384p, fixed E glyph)
function [34:0] get_alpha5;
input [4:0] ch;
begin
case (ch)
5'd1:  get_alpha5 = 35'b01110_10001_10001_11111_10001_10001_10001;
5'd2:  get_alpha5 = 35'b01110_10001_10000_10000_10000_10001_01110;
5'd3:  get_alpha5 = 35'b11111_10000_10000_11110_10000_10000_11111;
5'd4:  get_alpha5 = 35'b10001_10001_10001_11111_10001_10001_10001;
5'd5:  get_alpha5 = 35'b11111_00100_00100_00100_00100_00100_11111;
5'd6:  get_alpha5 = 35'b10000_10000_10000_10000_10000_10000_11111;
5'd7:  get_alpha5 = 35'b10001_11011_10101_10101_10001_10001_10001;
5'd8:  get_alpha5 = 35'b10001_11001_10101_10011_10001_10001_10001;
5'd9:  get_alpha5 = 35'b01110_10001_10001_10001_10001_10001_01110;
5'd10: get_alpha5 = 35'b11110_10001_10001_11110_10000_10000_10000;
5'd11: get_alpha5 = 35'b11110_10001_10001_11110_10100_10010_10001;
5'd12: get_alpha5 = 35'b01111_10000_10000_01110_00001_00001_11110;
5'd13: get_alpha5 = 35'b11111_00100_00100_00100_00100_00100_00100;
5'd14: get_alpha5 = 35'b10001_10001_10001_10001_10001_10001_01110;
5'd15: get_alpha5 = 35'b10001_10001_10001_10101_10101_11011_10001;
5'd16: get_alpha5 = 35'b11111_00001_00010_00100_01000_10000_11111;
default: get_alpha5 = 35'd0;
endcase
end
endfunction
wire [11:0] badge_min_x = (pattern_sel == 4'd1) ? 12'd2430 :
(pattern_sel == 4'd2) ? 12'd2136 : 12'd2598;
wire [11:0] badge_txt_x = badge_min_x + 12'd12;
wire [8:0] badge_y_top = (pattern_sel == 4'd2) ? 9'd330 : 9'd352;
wire [8:0] badge_y_bot = (pattern_sel == 4'd2) ? 9'd349 : 9'd371;
wire in_badge_box = (pattern_sel != 4'd0) && (h_cnt >= badge_min_x) && (h_cnt < 12'd2835) &&
(v_cnt >= badge_y_top) && (v_cnt <= badge_y_bot);
reg [4:0] badge_cidx;
reg [5:0] badge_cx;
always @(posedge clk) begin
if (h_cnt < badge_txt_x) begin
badge_cidx <= 5'd0;
badge_cx   <= 6'd0;
end else if (badge_cx == 6'd41) begin
badge_cx   <= 6'd0;
badge_cidx <= badge_cidx + 5'd1;
end else begin
badge_cx   <= badge_cx + 6'd1;
end
end
reg [4:0] badge_ch;
always @(*) begin
if (pattern_sel == 4'd1) begin
case (badge_cidx)
5'd0: badge_ch = 5'd3;  5'd1: badge_ch = 5'd5;  5'd2: badge_ch = 5'd1;
5'd3: badge_ch = 5'd0;  5'd4: badge_ch = 5'd2;  5'd5: badge_ch = 5'd4;
5'd6: badge_ch = 5'd1;  5'd7: badge_ch = 5'd11; 5'd8: badge_ch = 5'd13;
default: badge_ch = 5'd0;
endcase
end else if (pattern_sel == 4'd2) begin
case (badge_cidx)
5'd0:  badge_ch = 5'd4;  5'd1:  badge_ch = 5'd9;  5'd2:  badge_ch = 5'd11;
5'd3:  badge_ch = 5'd5;  5'd4:  badge_ch = 5'd16; 5'd5:  badge_ch = 5'd9;
5'd6:  badge_ch = 5'd8;  5'd7:  badge_ch = 5'd13; 5'd8:  badge_ch = 5'd1;
5'd9:  badge_ch = 5'd6;  5'd10: badge_ch = 5'd0;  5'd11: badge_ch = 5'd12;
5'd12: badge_ch = 5'd15; 5'd13: badge_ch = 5'd3;  5'd14: badge_ch = 5'd3;
5'd15: badge_ch = 5'd10; default: badge_ch = 5'd0;
endcase
end else begin
case (badge_cidx)
5'd0: badge_ch = 5'd7;  5'd1: badge_ch = 5'd14; 5'd2: badge_ch = 5'd6;
5'd3: badge_ch = 5'd13; 5'd4: badge_ch = 5'd5;  default: badge_ch = 5'd0;
endcase
end
end
wire [8:0]  badge_dy    = v_cnt - (badge_y_top + 9'd3);
wire [2:0]  badge_row   = badge_dy[3:1];
wire [2:0]  badge_col   = (badge_cx < 6'd6) ? 3'd0 : (badge_cx < 6'd12) ? 3'd1 : (badge_cx < 6'd18) ? 3'd2 : (badge_cx < 6'd24) ? 3'd3 : 3'd4;
wire        in_badge_ch = (h_cnt >= badge_txt_x) && (h_cnt < 12'd2823) && (v_cnt >= badge_y_top + 9'd3) && (v_cnt <= badge_y_bot - 9'd3) && (badge_cx < 6'd30);
wire [34:0] badge_glyph = get_alpha5(badge_ch);
wire [5:0]  badge_bpos  = 6'd34 - (({3'd0, badge_row} << 2) + {3'd0, badge_row} + {3'd0, badge_col});
wire        badge_px    = in_badge_ch && badge_glyph[badge_bpos];
// Hardware Right-Side-Up EIA Wedge Numbers (Top & Bottom Halves, 384p - Non-Overlapping)
reg [3:0]  eia_lbl_idx;
reg        eia_lbl_right;
reg [11:0] eia_lbl_x0;
reg [8:0]  eia_lbl_yc;
always @(*) begin
    eia_lbl_idx   = 4'd15;
    eia_lbl_right = 1'b0;
    eia_lbl_x0    = 12'd0;
    eia_lbl_yc    = 9'd0;
    case (v_cnt)
        9'd94,9'd95,9'd96,9'd97,9'd98:         begin eia_lbl_idx=4'd0;  eia_lbl_yc=9'd96;  eia_lbl_x0=12'd1250; end
        9'd110,9'd111,9'd112,9'd113,9'd114: begin eia_lbl_idx=4'd1;  eia_lbl_yc=9'd112;  eia_lbl_x0=12'd1266; end
        9'd126,9'd127,9'd128,9'd129,9'd130: begin eia_lbl_idx=4'd2;  eia_lbl_yc=9'd128;  eia_lbl_x0=12'd1274; end
        9'd142,9'd143,9'd144,9'd145,9'd146: begin eia_lbl_idx=4'd3;  eia_lbl_yc=9'd144;  eia_lbl_x0=12'd1279; end
        9'd158,9'd159,9'd160,9'd161,9'd162: begin eia_lbl_idx=4'd4;  eia_lbl_yc=9'd160;  eia_lbl_x0=12'd1282; end
        9'd174,9'd175,9'd176,9'd177,9'd178: begin eia_lbl_idx=4'd5;  eia_lbl_yc=9'd176; eia_lbl_x0=12'd1284; end
        9'd190,9'd191,9'd192,9'd193,9'd194: begin eia_lbl_idx=4'd6;  eia_lbl_yc=9'd192; eia_lbl_x0=12'd1286; end
        9'd206,9'd207,9'd208,9'd209,9'd210: begin eia_lbl_idx=4'd7;  eia_lbl_yc=9'd208; eia_lbl_x0=12'd1287; end
        9'd222,9'd223,9'd224,9'd225,9'd226: begin eia_lbl_idx=4'd8;  eia_lbl_yc=9'd224; eia_lbl_x0=12'd1265; end
        9'd238,9'd239,9'd240,9'd241,9'd242: begin eia_lbl_idx=4'd9;  eia_lbl_yc=9'd240; eia_lbl_x0=12'd1266; end
        9'd254,9'd255,9'd256,9'd257,9'd258: begin eia_lbl_idx=4'd10; eia_lbl_yc=9'd256; eia_lbl_x0=12'd1267; end
        9'd102,9'd103,9'd104,9'd105,9'd106: begin eia_lbl_idx=4'd0;  eia_lbl_right=1'b1; eia_lbl_yc=9'd104;  eia_lbl_x0=12'd1524; end
        9'd118,9'd119,9'd120,9'd121,9'd122: begin eia_lbl_idx=4'd1;  eia_lbl_right=1'b1; eia_lbl_yc=9'd120;  eia_lbl_x0=12'd1513; end
        9'd134,9'd135,9'd136,9'd137,9'd138: begin eia_lbl_idx=4'd2;  eia_lbl_right=1'b1; eia_lbl_yc=9'd136;  eia_lbl_x0=12'd1507; end
        9'd150,9'd151,9'd152,9'd153,9'd154: begin eia_lbl_idx=4'd3;  eia_lbl_right=1'b1; eia_lbl_yc=9'd152;  eia_lbl_x0=12'd1503; end
        9'd166,9'd167,9'd168,9'd169,9'd170: begin eia_lbl_idx=4'd4;  eia_lbl_right=1'b1; eia_lbl_yc=9'd168;  eia_lbl_x0=12'd1500; end
        9'd182,9'd183,9'd184,9'd185,9'd186: begin eia_lbl_idx=4'd5;  eia_lbl_right=1'b1; eia_lbl_yc=9'd184; eia_lbl_x0=12'd1498; end
        9'd198,9'd199,9'd200,9'd201,9'd202: begin eia_lbl_idx=4'd6;  eia_lbl_right=1'b1; eia_lbl_yc=9'd200; eia_lbl_x0=12'd1496; end
        9'd214,9'd215,9'd216,9'd217,9'd218: begin eia_lbl_idx=4'd7;  eia_lbl_right=1'b1; eia_lbl_yc=9'd216; eia_lbl_x0=12'd1495; end
        9'd230,9'd231,9'd232,9'd233,9'd234: begin eia_lbl_idx=4'd8;  eia_lbl_right=1'b1; eia_lbl_yc=9'd232; eia_lbl_x0=12'd1494; end
        9'd246,9'd247,9'd248,9'd249,9'd250: begin eia_lbl_idx=4'd9;  eia_lbl_right=1'b1; eia_lbl_yc=9'd248; eia_lbl_x0=12'd1493; end
        default: begin eia_lbl_idx=4'd15; end
    endcase
end

reg [15:0] eia_lbl_digits;
always @(*) begin
    if (!eia_lbl_right) begin
        case (eia_lbl_idx)
            4'd0: eia_lbl_digits={4'd2,4'd0,4'd0,4'd15}; 4'd1: eia_lbl_digits={4'd3,4'd0,4'd0,4'd15};
            4'd2: eia_lbl_digits={4'd4,4'd0,4'd0,4'd15}; 4'd3: eia_lbl_digits={4'd5,4'd0,4'd0,4'd15};
            4'd4: eia_lbl_digits={4'd6,4'd0,4'd0,4'd15}; 4'd5: eia_lbl_digits={4'd7,4'd0,4'd0,4'd15};
            4'd6: eia_lbl_digits={4'd8,4'd0,4'd0,4'd15}; 4'd7: eia_lbl_digits={4'd9,4'd0,4'd0,4'd15};
            4'd8: eia_lbl_digits={4'd1,4'd0,4'd0,4'd0};  4'd9: eia_lbl_digits={4'd1,4'd1,4'd0,4'd0};
            default: eia_lbl_digits={4'd1,4'd2,4'd0,4'd0};
        endcase
    end else begin
        case (eia_lbl_idx)
            4'd0: eia_lbl_digits={4'd2,4'd5,4'd0,4'd15}; 4'd1: eia_lbl_digits={4'd3,4'd5,4'd0,4'd15};
            4'd2: eia_lbl_digits={4'd4,4'd5,4'd0,4'd15}; 4'd3: eia_lbl_digits={4'd5,4'd5,4'd0,4'd15};
            4'd4: eia_lbl_digits={4'd6,4'd5,4'd0,4'd15}; 4'd5: eia_lbl_digits={4'd7,4'd5,4'd0,4'd15};
            4'd6: eia_lbl_digits={4'd8,4'd5,4'd0,4'd15}; 4'd7: eia_lbl_digits={4'd9,4'd5,4'd0,4'd15};
            4'd8: eia_lbl_digits={4'd1,4'd0,4'd5,4'd0};  default: eia_lbl_digits={4'd1,4'd1,4'd5,4'd0};
        endcase
    end
end

wire [11:0] eia_lx    = h_cnt - eia_lbl_x0;
wire [8:0]  eia_ly    = v_cnt - (eia_lbl_yc - 9'd2);
wire [1:0]  eia_lcidx = (eia_lx < 12'd23) ? 2'd0 : (eia_lx < 12'd46) ? 2'd1 : (eia_lx < 12'd69) ? 2'd2 : 2'd3;
wire [4:0]  eia_lcx   = (eia_lcidx==2'd0)?eia_lx[4:0]:(eia_lcidx==2'd1)?(eia_lx-12'd23):(eia_lcidx==2'd2)?(eia_lx-12'd46):(eia_lx-12'd69);
wire [1:0]  eia_lccol = (eia_lcx < 5'd6) ? 2'd0 : (eia_lcx < 5'd12) ? 2'd1 : 2'd2;
wire [2:0]  eia_lrow  = eia_ly[2:0];
wire [3:0]  eia_ldig  = (eia_lcidx==2'd0)?eia_lbl_digits[15:12]:(eia_lcidx==2'd1)?eia_lbl_digits[11:8]:(eia_lcidx==2'd2)?eia_lbl_digits[7:4]:eia_lbl_digits[3:0];
wire [14:0] eia_lgly  = get_glyph(eia_ldig);
wire [3:0]  eia_lbpos = 4'd14 - (({1'b0, eia_lrow} << 1) + {1'b0, eia_lrow} + {2'b0, eia_lccol});
reg [11:0] eia_tick_x;
always @(*) begin
    if (!eia_lbl_right) begin
        case (eia_lbl_idx)
            4'd0: eia_tick_x = 12'd1346;
            4'd1: eia_tick_x = 12'd1363;
            4'd2: eia_tick_x = 12'd1371;
            4'd3: eia_tick_x = 12'd1376;
            4'd4: eia_tick_x = 12'd1379;
            4'd5: eia_tick_x = 12'd1381;
            4'd6: eia_tick_x = 12'd1383;
            4'd7: eia_tick_x = 12'd1384;
            4'd8: eia_tick_x = 12'd1385;
            4'd9: eia_tick_x = 12'd1386;
            default: eia_tick_x = 12'd1387;
        endcase
    end else begin
        case (eia_lbl_idx)
            4'd0: eia_tick_x = 12'd1491;
            4'd1: eia_tick_x = 12'd1480;
            4'd2: eia_tick_x = 12'd1474;
            4'd3: eia_tick_x = 12'd1470;
            4'd4: eia_tick_x = 12'd1467;
            4'd5: eia_tick_x = 12'd1465;
            4'd6: eia_tick_x = 12'd1463;
            4'd7: eia_tick_x = 12'd1462;
            4'd8: eia_tick_x = 12'd1461;
            default: eia_tick_x = 12'd1460;
        endcase
    end
end
wire [11:0] eia_tick_w = (!eia_lbl_right) ? 12'd33 : 12'd24;
wire        eia_tick_px = (pattern_sel == 4'd1) && (eia_lbl_idx != 4'd15) &&
                          ((v_cnt == eia_lbl_yc) || (v_cnt == eia_lbl_yc + 9'd1)) &&
                          (h_cnt >= eia_tick_x) && (h_cnt < eia_tick_x + eia_tick_w);
wire        eia_lbl_px = (pattern_sel == 4'd1) && (eia_lbl_idx != 4'd15) && (h_cnt >= eia_lbl_x0) && (eia_lx < 12'd87) && (eia_lcx < 5'd18) && (v_cnt >= eia_lbl_yc - 9'd2) && (eia_ly < 9'd5) && eia_lgly[eia_lbpos];

// Pipeline Alignment
reg [3:0] math_gray4_d1, math_gray4_d2;
reg [3:0] eia_val_d1;
reg [2:0] sweep_row_d1;
reg       h_ruler_d1;
reg       in_sweep_d1;
reg       help_bit_d1;
reg       in_badge_d1, in_badge_d2;
reg       badge_px_d1, badge_px_d2;
reg       eia_lbl_d1;
reg       active_d1, active_d2, active_d3;
reg       active_h_d1, active_h_d2, active_h_d3;
reg       active_v_d1, active_v_d2, active_v_d3;
reg       hsync_d1, hsync_d2, hsync_d3;
reg       vsync_d1, vsync_d2, vsync_d3;
always @(posedge clk) begin
math_gray4_d1 <= sweep_gray4;
math_gray4_d2 <= math_gray4_d1;
eia_val_d1    <= eia_val;
    wedge_val_d1  <= wedge_val;
    in_wedge_d1   <= in_wedge_box;
    in_wedge_d2   <= in_wedge_d1;
    eia_lbl_d1    <= (eia_lbl_px || eia_tick_px);
sweep_row_d1  <= sweep_row_val;
h_ruler_d1    <= h_ruler_px;
in_sweep_d1   <= in_sweep_band;
help_bit_d1   <= help_bit;
in_badge_d1   <= in_badge_box; in_badge_d2 <= in_badge_d1;
badge_px_d1   <= badge_px;     badge_px_d2 <= badge_px_d1;
active_d1     <= active;    active_d2   <= active_d1;   active_d3   <= active_d2;
active_h_d1   <= active_h;  active_h_d2 <= active_h_d1; active_h_d3 <= active_h_d2;
active_v_d1   <= active_v;  active_v_d2 <= active_v_d1; active_v_d3 <= active_v_d2;
hsync_d1      <= hsync_raw; hsync_d2    <= hsync_d1;    hsync_d3    <= hsync_d2;
vsync_d1      <= vsync_raw; vsync_d2    <= vsync_d1;    vsync_d3    <= vsync_d2;
end
wire [7:0] hsweep_100 = h_ruler_d1 ? 8'd255 : (in_sweep_d1 ? {sweep_row_d1, sweep_row_d1, sweep_row_d1[2:1]} : 8'd0);
wire [7:0] other_100  = (pattern_sel == 4'd0) ? (help_bit_d1 ? 8'd255 : 8'd0) :
(pattern_sel == 4'd1) ? (eia_lbl_d1 ? 8'd255 : (in_wedge_d2 ? {wedge_val_d1, wedge_val_d1} : {eia_val_d1, eia_val_d1})) :
{math_gray4_d2, math_gray4_d2};
wire [7:0] base_100   = (pattern_sel == 4'd2) ? hsweep_100 : other_100;
wire [7:0] luma_100   = in_badge_d2 ? (badge_px_d2 ? 8'd255 : 8'd0) : base_100;
wire [9:0] luma_75    = {2'd0, luma_100} + {1'd0, luma_100, 1'b0};
wire [7:0] raw_luma   = ire_75 ? luma_75[9:2] : luma_100;
reg [7:0] luma_p1, luma_p2;
always @(posedge clk) begin
luma_p1 <= active_d2 ? raw_luma : 8'd0;
luma_p2 <= luma_p1;
end
wire use_soft  = soft_edge && (pattern_sel != 4'd0) && !in_badge_d2;
wire [9:0] filt_sum = {2'd0, luma_p2} + {1'd0, luma_p1, 1'b0} + {2'd0, (active_d2 ? raw_luma : 8'd0)};
wire [7:0] luma_out = use_soft ? filt_sum[9:2] : luma_p1;
always @(posedge clk) begin
hsync  <= hsync_d3;
vsync  <= vsync_d3;
hblank <= ~active_h_d3;
vblank <= ~active_v_d3;
if (active_d3) begin
r <= green_only ? 8'd0 : luma_out;
g <= luma_out;
b <= green_only ? 8'd0 : luma_out;
end else begin
r <= 8'd0;
g <= 8'd0;
b <= 8'd0;
end
end
endmodule
