#!/usr/bin/env python3
"""Generate a simple DAWG app icon PNG using only Python stdlib."""
import struct
import zlib
import math
import os

def create_png(width, height, pixels):
    """Create a PNG file from RGBA pixel data."""
    def chunk(name, data):
        c = struct.pack('>I', len(data)) + name + data
        return c + struct.pack('>I', zlib.crc32(name + data) & 0xffffffff)

    raw = b''
    for row in pixels:
        raw += b'\x00'  # filter type none
        for r, g, b, a in row:
            raw += bytes([r, g, b, a])

    ihdr = struct.pack('>IIBBBBB', width, height, 8, 2, 0, 0, 0)
    # Use RGBA (color type 6)
    ihdr = struct.pack('>II', width, height) + bytes([8, 6, 0, 0, 0])

    compressed = zlib.compress(raw, 9)

    png = b'\x89PNG\r\n\x1a\n'
    png += chunk(b'IHDR', ihdr)
    png += chunk(b'IDAT', compressed)
    png += chunk(b'IEND', b'')
    return png

def lerp_color(c1, c2, t):
    return tuple(int(c1[i] + (c2[i] - c1[i]) * t) for i in range(4))

def dist(x1, y1, x2, y2):
    return math.sqrt((x2-x1)**2 + (y2-y1)**2)

def generate_icon(size=1024):
    pixels = []
    cx = size / 2
    cy = size / 2
    r = size / 2

    bg_dark = (10, 10, 10, 255)
    orange = (255, 87, 34, 255)
    orange_light = (255, 138, 101, 255)
    white = (255, 255, 255, 255)
    transparent = (0, 0, 0, 0)

    for y in range(size):
        row = []
        for x in range(size):
            nx = (x - cx) / r  # -1 to 1
            ny = (y - cy) / r  # -1 to 1
            d = math.sqrt(nx*nx + ny*ny)

            # Rounded square shape (superellipse)
            n = 4
            shape = abs(nx)**n + abs(ny)**n
            if shape > 0.88**n:
                row.append(transparent)
                continue

            # Background gradient
            t = (ny + 1) / 2
            pixel = lerp_color((20, 20, 20, 255), (10, 10, 10, 255), t)

            # Orange glow at edges
            edge = max(abs(nx), abs(ny))
            if edge > 0.72:
                glow_t = (edge - 0.72) / 0.15
                pixel = lerp_color(pixel, orange, min(glow_t * 0.4, 0.4))

            # Dog head — circle in center-upper area
            head_cx, head_cy = 0.0, -0.05
            head_r = 0.32
            head_d = dist(nx, ny, head_cx, head_cy)

            if head_d < head_r:
                # Orange head
                t2 = head_d / head_r
                pixel = lerp_color(orange, (200, 60, 20, 255), t2)

                # Eyes
                for ex, ey in [(-0.11, -0.09), (0.11, -0.09)]:
                    if dist(nx, ny, head_cx + ex, head_cy + ey) < 0.045:
                        pixel = white

                # Nose
                if dist(nx, ny, head_cx, head_cy + 0.1) < 0.05 and abs(nx - head_cx) < 0.07:
                    pixel = (30, 30, 30, 255)

                # Snout area
                snout_d = dist(nx, ny, head_cx, head_cy + 0.12)
                if snout_d < 0.13 and ny > head_cy + 0.04:
                    pixel = lerp_color(pixel, (200, 70, 30, 255), 0.5)

            # Ears — triangular
            # Left ear
            ear_lx, ear_ly = head_cx - 0.28, head_cy - 0.38
            if (nx < head_cx - 0.08 and ny < head_cy - 0.08 and
                nx > ear_lx - 0.08 and ny > ear_ly - 0.05 and
                (ny - head_cy + 0.08) < -2.0 * (nx - (head_cx - 0.08))):
                pixel = orange

            # Right ear
            ear_rx, ear_ry = head_cx + 0.28, head_cy - 0.38
            if (nx > head_cx + 0.08 and ny < head_cy - 0.08 and
                nx < ear_rx + 0.08 and ny > ear_ry - 0.05 and
                (ny - head_cy + 0.08) < 2.0 * (nx - (head_cx + 0.08))):
                pixel = orange

            # DAWG text area — simple bar at bottom
            if ny > 0.45 and ny < 0.65:
                if abs(nx) < 0.55:
                    bar_t = (ny - 0.45) / 0.2
                    pixel = lerp_color(orange, (200, 60, 20, 255), bar_t)

            row.append(pixel)
        pixels.append(row)
    return pixels

if __name__ == '__main__':
    os.makedirs('assets', exist_ok=True)
    print('Generating icon...')
    pixels = generate_icon(1024)
    png_data = create_png(1024, 1024, pixels)
    with open('assets/icon.png', 'wb') as f:
        f.write(png_data)
    # Also save a copy as foreground
    with open('assets/icon_foreground.png', 'wb') as f:
        f.write(png_data)
    print('Done! assets/icon.png created')
