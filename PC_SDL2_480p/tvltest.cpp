#define SDL_MAIN_HANDLED
#include <SDL.h>
#include <cstdio>
#include <cstdint>
#include <cstring>
#include <fstream>
#include <string>
#include <vector>

static const int W = 2880;
static const int H = 480;

static std::vector<uint8_t> load_mif(const std::string& path, size_t count) {
    std::vector<uint8_t> data(count, 0);
    std::ifstream in(path);
    if (!in) {
        std::fprintf(stderr, "Missing MIF file: %s\n", path.c_str());
        return data;
    }
    std::string line;
    bool in_content = false;
    while (std::getline(in, line)) {
        if (line.find("CONTENT BEGIN") != std::string::npos) {
            in_content = true;
            continue;
        }
        if (!in_content) continue;
        if (line.find("END;") != std::string::npos) break;
        size_t colon = line.find(':');
        if (colon == std::string::npos) continue;
        size_t addr = std::stoul(line.substr(0, colon));
        unsigned int val = std::stoul(line.substr(colon + 1));
        if (addr < count) data[addr] = static_cast<uint8_t>(val);
    }
    return data;
}

static const uint16_t GLYPH_DIGITS[10] = {
    0b111101101101111, // 0
    0b010110010010111, // 1
    0b111001111100111, // 2
    0b111001111001111, // 3
    0b101101111001001, // 4
    0b111100111001111, // 5
    0b111100111101111, // 6
    0b111001001010010, // 7
    0b111101111101111, // 8
    0b111101111001111  // 9
};

static const uint64_t ALPHA5[17] = {
    0ULL,
    0b01110100011000111111100011000110001ULL, // 1: A
    0b01110100011000010000100001000101110ULL, // 2: C
    0b11111100001000011110100001000011111ULL, // 3: E
    0b10001100011000111111100011000110001ULL, // 4: H
    0b11111001000010000100001000010011111ULL, // 5: I
    0b10000100001000010000100001000011111ULL, // 6: L
    0b10001110111010110101100011000110001ULL, // 7: M
    0b10001110011010110011100011000110001ULL, // 8: N
    0b01110100011000110001100011000101110ULL, // 9: O
    0b11110100011000111110100001000010000ULL, // 10: P
    0b11110100011000111110101001001010001ULL, // 11: R
    0b01111100001000001110000010000111110ULL, // 12: S
    0b11111001000010000100001000010000100ULL, // 13: T
    0b10001100011000110001100011000101110ULL, // 14: U
    0b10001100011000110101101011101110001ULL, // 15: W
    0b11111000010001000100010001000011111ULL  // 16: Z
};

static void draw_digit3x5(uint8_t* luma, int x0, int y0, int sx, int sy, int d, uint8_t val) {
    if (d < 0 || d > 9) return;
    uint16_t g = GLYPH_DIGITS[d];
    for (int r = 0; r < 5; r++) {
        for (int c = 0; c < 3; c++) {
            if ((g >> (14 - (r * 3 + c))) & 1) {
                for (int dy = 0; dy < sy; dy++) {
                    for (int dx = 0; dx < sx; dx++) {
                        int px = x0 + c * sx + dx;
                        int py = y0 + r * sy + dy;
                        if (px >= 0 && px < W && py >= 0 && py < H)
                            luma[py * W + px] = val;
                    }
                }
            }
        }
    }
}

static void draw_num_right_aligned(uint8_t* luma, int x_right, int yc, int sx, int sy, int num, uint8_t val) {
    int digs[4] = {0, 0, 0, 0};
    int n = 0;
    int t = num;
    do { digs[n++] = t % 10; t /= 10; } while (t > 0 && n < 4);
    int step = sx * 3 + sx;
    int y0 = yc - (5 * sy) / 2;
    for (int i = 0; i < n; i++) {
        draw_digit3x5(luma, x_right - (i + 1) * step + sx, y0, sx, sy, digs[i], val);
    }
}

static void draw_num_left_aligned(uint8_t* luma, int x_left, int yc, int sx, int sy, int num, uint8_t val) {
    int digs[4] = {0, 0, 0, 0};
    int n = 0;
    int t = num;
    do { digs[n++] = t % 10; t /= 10; } while (t > 0 && n < 4);
    int step = sx * 3 + sx;
    int y0 = yc - (5 * sy) / 2;
    for (int i = 0; i < n; i++) {
        draw_digit3x5(luma, x_left + i * step, y0, sx, sy, digs[n - 1 - i], val);
    }
}

static uint64_t get_toast_glyph(char ch) {
    switch (ch) {
        case '0': return 0b01110100111010110101110011000101110ULL;
        case '1': return 0b00100011000010000100001000010001110ULL;
        case '5': return 0b11111100001111000001000011000101110ULL;
        case '7': return 0b11111000010001000100010000100001000ULL;
        case 'A': return 0b01110100011000111111100011000110001ULL;
        case 'E': return 0b11111100001000011110100001000011111ULL;
        case 'F': return 0b11111100001000011110100001000010000ULL;
        case 'G': return 0b01110100011000010111100011000101111ULL;
        case 'H': return 0b10001100011000111111100011000110001ULL;
        case 'I': return 0b11111001000010000100001000010011111ULL;
        case 'N': return 0b10001110011010110011100011000110001ULL;
        case 'O': return 0b01110100011000110001100011000101110ULL;
        case 'P': return 0b11110100011000111110100001000010000ULL;
        case 'R': return 0b11110100011000111110101001001010001ULL;
        case 'S': return 0b01111100001000001110000010000111110ULL;
        case 'T': return 0b11111001000010000100001000010000100ULL;
        default:  return 0ULL;
    }
}

static void draw_toast(uint8_t* luma, uint8_t* badge_mask, const char* msg) {
    int len = 0;
    while (msg[len] != '\0') len++;
    int min_x = 45, max_x = min_x + len * 42 + 12, y_top = 432, y_bot = 470;
    for (int y = y_top; y <= y_bot; y++) {
        for (int x = min_x; x < max_x; x++) {
            luma[y * W + x] = 0;
            badge_mask[y * W + x] = 1;
        }
    }
    int tx = min_x + 12;
    for (int i = 0; i < len; i++) {
        uint64_t g = get_toast_glyph(msg[i]);
        for (int r = 0; r < 7; r++) {
            for (int c = 0; c < 5; c++) {
                if ((g >> (34 - (r * 5 + c))) & 1ULL) {
                    for (int dy = 0; dy < 4; dy++) {
                        for (int dx = 0; dx < 6; dx++) {
                            int px = tx + i * 42 + c * 6 + dx;
                            int py = y_top + 6 + r * 4 + dy;
                            if (px < max_x - 6 && py <= y_bot - 6) luma[py * W + px] = 255;
                        }
                    }
                }
            }
        }
    }
}

static void draw_badge(uint8_t* luma, uint8_t* badge_mask, int pat) {
    if (pat == 0) return;
    const uint8_t eia_str[]   = {3, 5, 1, 0, 2, 4, 1, 11, 13};
    const uint8_t sweep_str[] = {4, 9, 11, 5, 16, 9, 8, 13, 1, 6, 0, 12, 15, 3, 3, 10};
    const uint8_t multi_str[] = {7, 14, 6, 13, 5};
    const uint8_t* str = (pat == 1) ? eia_str : (pat == 2) ? sweep_str : multi_str;
    int len = (pat == 1) ? 9 : (pat == 2) ? 16 : 5;
    int min_x = (pat == 1) ? 2430 : (pat == 2) ? 2136 : 2598;
    int y_top = (pat == 2) ? 408 : 432;
    int y_bot = y_top + 38;

    for (int y = y_top; y <= y_bot; y++) {
        for (int x = min_x; x < 2835; x++) {
            luma[y * W + x] = 0;
            badge_mask[y * W + x] = 1;
        }
    }
    int tx = min_x + 12;
    for (int i = 0; i < len; i++) {
        uint64_t g = ALPHA5[str[i]];
        for (int r = 0; r < 7; r++) {
            for (int c = 0; c < 5; c++) {
                if ((g >> (34 - (r * 5 + c))) & 1ULL) {
                    for (int dy = 0; dy < 4; dy++) {
                        for (int dx = 0; dx < 6; dx++) {
                            int px = tx + i * 42 + c * 6 + dx;
                            int py = y_top + 6 + r * 4 + dy;
                            if (px < 2823 && py <= y_bot - 6) luma[py * W + px] = 255;
                        }
                    }
                }
            }
        }
    }
}

int main(int argc, char** argv) {
    if (SDL_Init(SDL_INIT_VIDEO) != 0) {
        std::fprintf(stderr, "SDL_Init error: %s\n", SDL_GetError());
        return 1;
    }

    std::string base_dir = "./";
    char* sdl_base = SDL_GetBasePath();
    if (sdl_base) {
        base_dir = sdl_base;
        SDL_free(sdl_base);
    }

    auto eia_rom   = load_mif(base_dir + "eia_chart.mif", W * 240);
    auto wedge_rom = load_mif(base_dir + "wedge_rom.mif", 64 * 201);
    auto help_rom  = load_mif(base_dir + "help_screen.mif", 320 * 240);
    auto sweep_rom = load_mif(base_dir + "sweep_row.mif", 1440);

    SDL_SetHint(SDL_HINT_RENDER_SCALE_QUALITY, "0");

    bool windowed = (argc > 1 && std::strcmp(argv[1], "--window") == 0);

    SDL_Window* win = SDL_CreateWindow(
        "TVLTest (2880x480p)",
        SDL_WINDOWPOS_CENTERED, SDL_WINDOWPOS_CENTERED,
        windowed ? 1280 : W, windowed ? 720 : H,
        SDL_WINDOW_SHOWN
    );

    if (!windowed) {
        SDL_DisplayMode target, closest;
        SDL_zero(target);
        target.w = W;
        target.h = H;
        target.refresh_rate = 60;
        if (SDL_GetClosestDisplayMode(0, &target, &closest)) {
            SDL_SetWindowDisplayMode(win, &closest);
        } else {
            SDL_SetWindowDisplayMode(win, &target);
        }
        SDL_SetWindowFullscreen(win, SDL_WINDOW_FULLSCREEN);
        SDL_ShowCursor(SDL_DISABLE);
    }

    SDL_Renderer* ren = SDL_CreateRenderer(win, -1, SDL_RENDERER_ACCELERATED | SDL_RENDERER_PRESENTVSYNC);
    SDL_Texture* tex = SDL_CreateTexture(ren, SDL_PIXELFORMAT_ARGB8888, SDL_TEXTUREACCESS_STREAMING, W, H);

    std::vector<uint8_t> base_luma(W * H, 0);
    std::vector<uint8_t> badge_mask(W * H, 0);
    std::vector<uint32_t> fb(W * H, 0);

    int pat = 0;
    bool ire_75 = true;
    bool soft_edge = true;
    bool green_only = false;
    uint32_t toast_until = 0;
    int toast_type = 0;
    bool dirty = true;
    bool running = true;
    SDL_Event e;

    while (running) {
        while (SDL_PollEvent(&e)) {
            if (e.type == SDL_QUIT) running = false;
            if (e.type == SDL_KEYDOWN) {
                switch (e.key.keysym.sym) {
                    case SDLK_ESCAPE:
                    case SDLK_q:     running = false; break;
                    case SDLK_RIGHT: pat = (pat + 1) & 3; dirty = true; break;
                    case SDLK_LEFT:  pat = (pat + 3) & 3; dirty = true; break;
                    case SDLK_c:     ire_75 = !ire_75; toast_type = 1; toast_until = SDL_GetTicks() + 1000; dirty = true; break;
                    case SDLK_f:     soft_edge = !soft_edge; toast_type = 2; toast_until = SDL_GetTicks() + 1000; dirty = true; break;
                    case SDLK_g:     green_only = !green_only; toast_type = 3; toast_until = SDL_GetTicks() + 1000; dirty = true; break;
                }
            }
        }

        if (toast_type != 0 && SDL_GetTicks() >= toast_until) { toast_type = 0; dirty = true; }
        if (dirty) {
            std::fill(base_luma.begin(), base_luma.end(), 0);
            std::fill(badge_mask.begin(), badge_mask.end(), 0);

            if (pat == 0) {
                for (int y = 0; y < H; y++) {
                    int hy = y / 2;
                    for (int x = 0; x < W; x++) {
                        int hx = x / 9;
                        base_luma[y * W + x] = help_rom[hy * 320 + hx] ? 255 : 0;
                    }
                }
            } else if (pat == 1) {
                for (int y = 0; y < H; y++) {
                    int ey = (y < 240) ? y : (479 - y);
                    for (int x = 0; x < W; x++) {
                        int dx = (x >= 1440) ? (x - 1440) : (1439 - x);
                        uint8_t v = (y >= 120 && y <= 320 && dx < 56)
                                    ? (wedge_rom[(y - 120) * 64 + dx] & 0xF)
                                    : (eia_rom[ey * W + x] & 0xF);
                        base_luma[y * W + x] = (v << 4) | v;
                    }
                }
                for (int tvl = 200; tvl <= 1200; tvl += 50) {
                    int yt = 120 + (tvl - 200) / 5;
                    int hs = static_cast<int>(4.5 * (2160.0 / tvl) + 0.5);
                    if (tvl % 100 == 0) {
                        for (int dy = 0; dy < 2; dy++)
                            for (int dx = 12; dx < 45; dx++)
                                base_luma[(yt + dy) * W + (W / 2 - hs - dx)] = 255;
                        int xr = W / 2 - hs - 54;
                        draw_num_right_aligned(base_luma.data(), xr, yt, 6, 2, tvl, 255);
                    } else {
                        for (int dy = 0; dy < 2; dy++)
                            for (int dx = 12; dx < 36; dx++)
                                base_luma[(yt + dy) * W + (W / 2 + hs + dx)] = 255;
                        int xl = W / 2 + hs + 45;
                        draw_num_left_aligned(base_luma.data(), xl, yt, 6, 2, tvl, 255);
                    }
                }
            } else if (pat == 2) {
                for (int y = 88; y <= 391; y++) {
                    for (int x = 0; x < W; x++) {
                        uint8_t s = sweep_rom[x / 2] & 0x7;
                        base_luma[y * W + x] = (s << 5) | (s << 2) | (s >> 1);
                    }
                }
                for (int x = 180; x <= 2701; x++) {
                    for (int d = 0; d < 2; d++) { base_luma[(82 + d) * W + x] = 255; base_luma[(396 + d) * W + x] = 255; }
                }
                for (int idx = 0; idx <= 8; idx++) {
                    int tvl = 200 + idx * 100;
int tx = 180 + idx * 315;
for (int dx = 0; dx < 4; dx++) {
for (int y = 44; y <= 80; y++) base_luma[y * W + tx + dx] = 255;
for (int y = 398; y <= 434; y++) base_luma[y * W + tx + dx] = 255;
}
draw_num_left_aligned(base_luma.data(), tx - 38, 28, 6, 2, tvl, 255);
draw_num_left_aligned(base_luma.data(), tx - 38, 450, 6, 2, tvl, 255);
if (idx < 8) {
for (int q = 1; q <= 3; q++) {
int qx = tx + (q * 315) / 4;
int h_tick = (q == 2) ? 26 : 14;
for (int dx = 0; dx < 2; dx++) {
for (int d = 0; d < h_tick; d++) {
base_luma[(80 - d) * W + qx + dx] = 255;
base_luma[(398 + d) * W + qx + dx] = 255;
}
}
}
}
}
} else {
const int tvls[7]   = {240, 360, 432, 540, 600, 720, 1080};
const int half_w[7] = {9, 6, 5, 4, 0, 3, 1};
const uint8_t pat600[18] = {15,15,15,9,0,0,0,12,15,15,12,0,0,0,9,15,15,0};
for (int b = 0; b < 7; b++) {
int y0 = b * 68;
for (int yl = 0; yl < 68 && (y0 + yl) < H; yl++) {
int y = y0 + yl;
if (yl >= 66 && b != 6) continue;
for (int x = 0; x < W; x++) {
uint8_t g4 = 0;
if (b == 4) {
g4 = pat600[x % 18];
} else {
g4 = ((x / half_w[b]) % 2 == 0) ? 15 : 0;
}
base_luma[y * W + x] = (g4 << 4) | g4;
}
}
for (int y = y0 + 14; y < y0 + 52; y++)
for (int x = 45; x < 255; x++)
base_luma[y * W + x] = 0;
draw_num_right_aligned(base_luma.data(), 240, y0 + 32, 12, 6, tvls[b], 255);
}
}
draw_badge(base_luma.data(), badge_mask.data(), pat);
        if (toast_type != 0) {
            const char* tmsg = (toast_type == 1) ? (ire_75 ? "75 IRE" : "100 IRE") :
                               (toast_type == 2) ? (soft_edge ? "SOFT" : "SHARP") :
                                                   (green_only ? "GREEN ON" : "GREEN OFF");
            draw_toast(base_luma.data(), badge_mask.data(), tmsg);
        }
for (int y = 0; y < H; y++) {
for (int x = 0; x < W; x++) {
uint8_t l_prev = (x > 0) ? base_luma[y * W + (x - 1)] : 0;
uint8_t l_curr = base_luma[y * W + x];
uint8_t l_next = (x + 1 < W) ? base_luma[y * W + (x + 1)] : 0;
uint8_t r_prev = ire_75 ? static_cast<uint8_t>((uint32_t(l_prev) * 3) >> 2) : l_prev;
uint8_t r_curr = ire_75 ? static_cast<uint8_t>((uint32_t(l_curr) * 3) >> 2) : l_curr;
uint8_t r_next = ire_75 ? static_cast<uint8_t>((uint32_t(l_next) * 3) >> 2) : l_next;
uint8_t out = r_curr;
if (soft_edge && pat != 0 && !badge_mask[y * W + x]) {
out = static_cast<uint8_t>((uint32_t(r_prev) + (uint32_t(r_curr) << 1) + uint32_t(r_next)) >> 2);
}
uint8_t r = green_only ? 0 : out;
uint8_t g = out;
uint8_t b = green_only ? 0 : out;
fb[y * W + x] = 0xFF000000u | (uint32_t(r) << 16) | (uint32_t(g) << 8) | uint32_t(b);
}
}
SDL_UpdateTexture(tex, nullptr, fb.data(), W * sizeof(uint32_t));
dirty = false;
}
SDL_RenderClear(ren);
SDL_RenderCopy(ren, tex, nullptr, nullptr);
SDL_RenderPresent(ren);
}
SDL_DestroyTexture(tex);
SDL_DestroyRenderer(ren);
SDL_DestroyWindow(win);
SDL_Quit();
return 0;
}
