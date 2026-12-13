# TVLTest for MiSTer FPGA

A broadcast-calibrated **2880 × 240p (54.000 MHz)** Television Lines (TVL) resolution and geometry test utility for MiSTer FPGA, designed for 4:3 CRTs, PVMs, BVMs, and arcade monitors.

## Patterns
- **Calibration Guide (240p):** Step-by-step setup instructions on boot.
- **EIA Chart (200–1200 TVL):** 4-bit anti-aliased converging resolution wedges (100 TVL left, 50 TVL right) and 1:1 4:3 aspect circles.
- **Horizontal Sweep (200–1000 TVL):** Continuous horizontal frequency sweep with 25 / 50 / 100 TVL top and bottom rulers.
- **Multi (7-Band Reference):** Simultaneous 240, 360, 432, 540, 600, 720, and 1080 TVL square-wave reference bands.

## Installation
1. Download `TVLTest_20261209.rbf` from the **Releases** page.
2. Copy it to `/media/fat/_Utility/` on your MiSTer SD card.
3. Launch **TVLTest** from the **Utility** menu.

## How TVLTest Guarantees Mathematical Accuracy

TVLTest runs on a 54.000 MHz pixel clock to produce a broadcast-standard 2880 × 240p active raster (3432 × 262 total clocks = 15.734 kHz horizontal, 60.05 Hz vertical).

# Exact 4:3 Picture Height Reference (2,160.0 Clocks)
By definition, TVL measures alternating black and white lines across a horizontal span equal to one vertical picture height (1 PH):

• On a 4:3 raster with 2,880 active horizontal clocks, one picture height equals:
(\text{1\ Picture\ Height}=2880\times \frac{3}{4}=2,160.0\text{\ clocks})

• Each vertical scanline height equals 2160 ÷ 240 = 9.0 clocks, ensuring all circles and typography maintain a true 1:1 geometric aspect ratio on a 4:3 CRT.

# Bar Width & Frequency Calibration
Every pattern in the core is derived directly from the 2,160.0-clock picture height constant:

• EIA Chart (200–1200 TVL): Each vertical bar (one half-cycle) has an exact width of 2160.0 ÷ TVL clocks (10.80 clocks/bar at 200 TVL, 3.60 at 600 TVL, 1.80 at 1200 TVL), rendered with 8× sub-pixel anti-aliasing (4-bit grayscale) to prevent edge moiré.

• Horizontal Sweep (200–1000 TVL): A continuous linear chirp across 2,520 clocks (x = 180 to 2700) generated from the exact phase integral (\phi(u) = \frac{\pi}{2160}\left(200u + \frac{400u^2}{2520}\right)), guaranteeing that the instantaneous spatial frequency (\frac{1}{\pi}\frac{d\phi}{dx}) matches every 25 / 50 / 100 TVL ruler tick to sub-clock precision.

• Multi (7-Band Reference): Pure synchronous integer clock dividers (2160 ÷ N clocks/bar for N = 9, 6, 5, 4, 3, 2 yielding exact 240, 360, 432, 540, 720, and 1080 TVL square waves, plus an 18-clock 5-bar anti-aliased sequence for exact 600 TVL).

*Created by HermesTwiceGreat.*

<img width="960" height="720" alt="guide_preview" src="https://github.com/user-attachments/assets/8fa28565-0168-4bb0-bfe0-819e3e3e728b" />
<img width="960" height="720" alt="eia_preview" src="https://github.com/user-attachments/assets/e7b0efd6-b112-4cdd-9c39-d3b7c8eb7faa" />

## Pro tips:
If you are having trouble making a good reading, lower contrast as low as you can and take a picture with manual focus at 1/60 shutter speed. I find this to be helpful.
What you are looking for here are the final 5, separated RGB phosphor triads. The moire starts creating a rainbow-like sheen and sometimes gray appearance as the TVL gets out of range. Included is a Horizontal Sweep pattern that shows this well.
The top and bottom readings of the EIA chart rarely match perfectly. CRT's are analog, they are not perfectly symmetrical or uniform.
If your CRT is not reading as high as it should, there are many factors that can lead to this. Convergence, geometry, and focus being the biggest factors. MAKE SURE to set IRE to 75 and filter to analog. This will be made default in future builds.

## I've included a couple of test images here for your viewing pleasure:
One is a trisync Makvision arcade monitor(traditional shadow mask) testing at ~450-500tvl, one is a professional Panasonic medical monitor(dot mask) testing at ~850tvl (you may have to zoom in for this one). Camera focus is not great due to a cracked lens. Hopefully some folks in the community will send me crispy pictures of their monitors to show a few off here.

<img width="3024" height="4032" alt="500tvl LOWER EDIT" src="https://github.com/user-attachments/assets/f184ba7b-29bb-48f6-9d9e-653ceed8cc98" />
<img width="3024" height="4032" alt="850tvl upper EDIT" src="https://github.com/user-attachments/assets/4cfea7f8-a66a-4921-806e-9f7ea619f4e5" />
