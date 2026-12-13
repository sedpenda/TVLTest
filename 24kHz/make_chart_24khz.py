import math
from PIL import Image

FONT5 = {
    ' ':"0"*35,'A':"01110100011000111111100011000110001",'B':"11110100011000111110100011000111110",'C':"01110100011000010000100001000101110",
    'D':"11100100101000110001100011001011100",'E':"11111100001000011110100001000011111",'F':"11111100001000011110100001000010000",'G':"01110100011000010111100011000101111",
    'H':"10001100011000111111100011000110001",'I':"11111001000010000100001000010011111",'K':"10001100101010011000101001001010001",'L':"10000100001000010000100001000011111",
    'M':"10001110111010110101100011000110001",'N':"10001110011010110011100011000110001",'O':"01110100011000110001100011000101110",'P':"11110100011000111110100001000010000",
    'Q':"01110100011000110001101011001001101",'R':"11110100011000111110101001001010001",'S':"01111100001000001110000010000111110",'T':"11111001000010000100001000010000100",
    'U':"10001100011000110001100011000101110",'V':"10001100011000110001100010101000100",'W':"10001100011000110101101011101110001",'Y':"10001100010101000100001000010000100",
    'Z':"11111000010001000100010001000011111",'a':"00000000000111000001011111000101111",'b':"10000100001111010001100011000111110",'c':"00000000000111010001100001000101110",
    'e':"00000000000111010001111111000001110",'i':"00100000000110000100001000010001110",'m':"00000000001101010101101011000110001",'r':"00000000001011011001100001000010000",
    's':"00000000000111110000011100000111110",'t':"01000010001111001000010000100100110",'w':"00000000001000110001101011010101010",'y':"00000000001000110001011110000101110",
    '0':"01110100111010110101110011000101110",'1':"00100011000010000100001000010001110",'2':"01110100010000100110010001000011111",'3':"11110000010000101110000010000111110",
    '4':"00010001100101010010111110001000010",'5':"11111100001111000001000011000101110",'7':"11111000010001000100010000100001000",'8':"01110100011000101110100011000101110",
    '.':"0"*27+"11000110",',':"0"*22+"1100010001000",':':"0"*6+"11000110"+"0"*7+"11000110"+"0"*6,'-':"0"*15+"11111"+"0"*15,
    '/':"00001000100001000100010000100010000",'(':"00010001000100001000010000010000010",')':"01000001000001000010000100010001000",
    '%':"11001110100010000100010111001100000",'&':"01100100101010001000101011001001101",
}

def put(g, x, y, v=1):
    if 0 <= x < len(g[0]) and 0 <= y < len(g):
        g[y][x] = v

def write_mif(filename, grid, w, h, bit_width=1):
    with open(filename, "w") as f:
        f.write(f"DEPTH = {w*h};\nWIDTH = {bit_width};\nADDRESS_RADIX = DEC;\nDATA_RADIX = {'DEC' if bit_width>1 else 'BIN'};\nCONTENT BEGIN\n")
        addr = 0
        for row in grid:
            for val in row:
                f.write(f"{addr} : {val};\n")
                addr += 1
        f.write("END;\n")

W, H, AX = 2880, 192, 5.625
img = [[0]*W for _ in range(H)]

def circle_top(cx, cy, rl, th=1.92):
    r1, r2 = (rl - th/2.0)**2, (rl + th/2.0)**2
    for y in range(max(0, int(cy-rl-th)), min(H, int(cy+rl+th+1))):
        for x in range(max(0, int(cx-(rl+th)*AX)), min(W, int(cx+(rl+th)*AX+1))):
            if r1 <= ((x-cx)/AX)**2 + (y-cy)**2 <= r2:
                put(img, x, y, 15)

for x in range(W):
    put(img, x, 0, 15)
    put(img, x, 1, 15)
    if x % 18 < 9:
        put(img, x, H-1, 15)
for y in range(H):
    for t in range(6):
        put(img, t, y, 15)
        put(img, W-1-t, y, 15)
    if y % 6 < 3:
        for t in range(-2, 3):
            put(img, W//2+t, y, 15)

circle_top(W//2, 192.0, 182.4, 2.4)
circle_top(330, 67.2, 51.2, 1.92)
circle_top(W-330, 67.2, 51.2, 1.92)
for cx in (330, W-330):
    for dx in range(-144, 145):
        put(img, cx+dx, 67, 15)
        put(img, cx+dx, 68, 15)
    for dy in range(-29, 30):
        for t in range(-3, 4):
            put(img, cx+t, 67+dy, 15)

CX = W / 2.0
for y in range(22, 183):
    tvl = 200.0 + (y - 22) * 6.25
    bw = 2160.0 / tvl
    ht = 4.5 * bw
    for x in range(max(0, int(CX-ht-2)), min(W, int(CX+ht+3))):
        hits = sum(1 for s in range(8) if abs(x+(s+0.5)/8.0-CX) <= ht and int((abs(x+(s+0.5)/8.0-CX)+0.5*bw)/bw) <= 4 and int((abs(x+(s+0.5)/8.0-CX)+0.5*bw)/bw)%2 == 0)
        put(img, x, y, int(round((hits/8.0)*15.0)))

for tvl in range(200, 1201, 50):
    yt = int(round(22 + (tvl - 200) / 6.25))
    hs = int(round(4.5 * (2160.0 / tvl)))
    if tvl % 100 == 0:
        for dx in range(12, 45):
            put(img, W//2-hs-dx, yt, 15)
            put(img, W//2-hs-dx, yt+1, 15)
    else:
        for dx in range(12, 36):
            put(img, W//2+hs+dx, yt, 15)
            put(img, W//2+hs+dx, yt+1, 15)

write_mif("eia_chart.mif", img, W, H, bit_width=4)

with open("sweep_row.mif", "w") as f:
    f.write("DEPTH = 1440;\nWIDTH = 3;\nADDRESS_RADIX = DEC;\nDATA_RADIX = DEC;\nCONTENT BEGIN\n")
    for x in range(1440):
        val = max(0, min(7, int(round(sum(3.5+3.5*math.cos(math.pi*(200.0*(x+(s+0.5)/8.0-90.0)+400.0*((x+(s+0.5)/8.0-90.0)**2)/1260.0)/1080.0) for s in range(8))/8.0)))) if 90 <= x <= 1350 else 0
        f.write(f"{x} : {val};\n")
    f.write("END;\n")

HW, HH = 320, 192
himg = [[0]*HW for _ in range(HH)]
pvm_bg = Image.new("RGBA", Image.open("pvm.png").size, (0,0,0,255))
pvm_small = Image.alpha_composite(pvm_bg, Image.open("pvm.png").convert("RGBA")).convert("L").resize((44,36), Image.NEAREST)
for py in range(36):
    for px in range(44):
        if pvm_small.getpixel((px, py)) > 90:
            put(himg, 250+px, 150+py, 1)

for x in range(HW):
    put(himg, x, 0, 1)
    put(himg, x, HH-1, 1)
    put(himg, x, 17, 1)
for y in range(HH):
    put(himg, 0, y, 1)
    put(himg, HW-1, y, 1)

def draw_str5(txt, x0, y0, halo=False):
    if halo:
        for i, ch in enumerate(txt):
            bits = FONT5.get(ch, "0"*35).ljust(35, '0')
            for r in range(7):
                for c in range(5):
                    if bits[r*5+c] == '1':
                        for dy in (-1,0,1):
                            for dx in (-1,0,1):
                                put(himg, x0+i*7+c+dx, y0+r+dy, 0)
    for i, ch in enumerate(txt):
        bits = FONT5.get(ch, "0"*35).ljust(35, '0')
        for r in range(7):
            for c in range(5):
                if bits[r*5+c] == '1':
                    put(himg, x0+i*7+c, y0+r, 1)

title = "TVL MEASUREMENT GUIDE (24KHZ)"
draw_str5(title, (HW - (len(title)*7 - 2)) // 2, 5)
LINES = [
    (22,  "1. SET 75 IRE & SOFT FILTER IN THE"),
    (30,  "   MISTER CORE MENU AND SET CRT"),
    (38,  "   CONTRAST TO AROUND 50%."),
    (49,  "2. LINE UP FRAME WITH EDGES OF SCREEN,"),
    (57,  "   VERIFY CIRCLES ARE PROPERLY CIRCULAR"),
    (65,  "   ON THE EIA CHART SCREEN."),
    (76,  "3. FIND WHERE ALL LINES ARE STILL"),
    (84,  "   SEPARATE WITH THEIR OWN DISTINCT RGB"),
    (92,  "   PHOSPHOR TRIO, THIS IS YOUR TVL"),
    (100, "   RATING."),
    (111, "4. SELECT EIA CHART."),
    (124, "NOTE: GREEN ONLY MODE MAY BE USED IF"),
    (132, "      CONVERGENCE IS POOR, FOR A 5-10%"),
    (140, "      LESS ACCURATE RESULT."),
]
for yp, txt in LINES:
    draw_str5(txt, 14, yp)

draw_str5("TVLTest by", 240, 168, halo=True)
draw_str5("HermesTwiceGreat", 198, 179, halo=True)
write_mif("help_screen.mif", himg, HW, HH, bit_width=1)
print("24 kHz .mif assets generated!")
