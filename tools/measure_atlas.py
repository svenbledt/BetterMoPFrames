"""Decode a BLP (uncompressed BGRA or DXT1/3/5) or TGA (raw or RLE, 24/32-bit) texture.

Prints the bounding boxes of its opaque pieces, so skin and widget coordinates are
measured from the art itself. With --png it also writes a PNG preview.

    python -I tools/measure_atlas.py Media/ForeverUI/controls-basic.tga [--png out.png] [--alpha 40]
"""
import struct
import sys
import zlib


def read_tga(d):
    idlen, cmtype, itype = d[0], d[1], d[2]
    w, h, bpp, desc = struct.unpack('<HHBB', d[12:18])
    px = bpp // 8
    pos = 18 + idlen + (struct.unpack('<H', d[5:7])[0] * (d[7] // 8) if cmtype else 0)
    n = w * h
    out = bytearray(n * 4)
    i = 0

    def put(j, b):
        bgr = b[:3]
        a = b[3] if px == 4 else 255
        out[j * 4:j * 4 + 4] = bytes((bgr[2], bgr[1], bgr[0], a))

    if itype == 2:
        for j in range(n):
            put(j, d[pos + j * px:pos + j * px + px])
    elif itype == 10:
        while i < n:
            head = d[pos]
            pos += 1
            count = (head & 0x7F) + 1
            if head & 0x80:
                b = d[pos:pos + px]
                pos += px
                for _ in range(count):
                    put(i, b)
                    i += 1
            else:
                for _ in range(count):
                    put(i, d[pos:pos + px])
                    pos += px
                    i += 1
    else:
        raise SystemExit('unsupported TGA type %d' % itype)
    if not desc & 0x20:  # bottom-up
        rows = [out[r * w * 4:(r + 1) * w * 4] for r in range(h)]
        out = bytearray(b''.join(reversed(rows)))
    return w, h, out


def rgb565(c):
    return ((c >> 11) & 31) * 255 // 31, ((c >> 5) & 63) * 255 // 63, (c & 31) * 255 // 31


def read_blp(d):
    enc, adepth, aenc = d[8], d[9], d[10]
    w, h = struct.unpack('<II', d[12:20])
    off = struct.unpack('<16I', d[20:84])[0]
    out = bytearray(w * h * 4)
    if enc == 3:
        for j in range(w * h):
            b, g, r, a = d[off + j * 4:off + j * 4 + 4]
            out[j * 4:j * 4 + 4] = bytes((r, g, b, a))
        return w, h, out
    if enc != 2:
        raise SystemExit('unsupported BLP encoding %d' % enc)
    bsize = 8 if aenc == 0 else 16
    bw = (w + 3) // 4
    for by in range((h + 3) // 4):
        for bx in range(bw):
            blk = d[off + (by * bw + bx) * bsize:off + (by * bw + bx + 1) * bsize]
            cb = blk[bsize - 8:]
            c0, c1 = struct.unpack('<HH', cb[:4])
            p0, p1 = rgb565(c0), rgb565(c1)
            if c0 > c1 or bsize == 16:
                pal = [p0, p1, tuple((2 * a + b) // 3 for a, b in zip(p0, p1)),
                       tuple((a + 2 * b) // 3 for a, b in zip(p0, p1))]
            else:
                pal = [p0, p1, tuple((a + b) // 2 for a, b in zip(p0, p1)), (0, 0, 0)]
            bits = struct.unpack('<I', cb[4:])[0]
            alphas = [255] * 16
            if bsize == 8 and c0 <= c1:
                alphas = [0 if (bits >> 2 * k) & 3 == 3 else 255 for k in range(16)]
            elif aenc == 1:
                alphas = [((blk[k // 2] >> 4 * (k % 2)) & 15) * 17 for k in range(16)]
            elif aenc == 7:
                a0, a1 = blk[0], blk[1]
                ab = int.from_bytes(blk[2:8], 'little')
                if a0 > a1:
                    ap = [a0, a1] + [((7 - k) * a0 + k * a1) // 7 for k in range(1, 7)]
                else:
                    ap = [a0, a1] + [((5 - k) * a0 + k * a1) // 5 for k in range(1, 5)] + [0, 255]
                alphas = [ap[(ab >> 3 * k) & 7] for k in range(16)]
            for k in range(16):
                x, y = bx * 4 + k % 4, by * 4 + k // 4
                if x < w and y < h:
                    r, g, b = pal[(bits >> 2 * k) & 3]
                    out[(y * w + x) * 4:(y * w + x) * 4 + 4] = bytes((r, g, b, alphas[k]))
    return w, h, out


def components(w, h, px, threshold):
    seen = bytearray(w * h)
    boxes = []
    for start in range(w * h):
        if seen[start] or px[start * 4 + 3] <= threshold:
            continue
        stack = [start]
        seen[start] = 1
        x0 = y0 = 10 ** 9
        x1 = y1 = -1
        count = 0
        while stack:
            j = stack.pop()
            x, y = j % w, j // w
            count += 1
            x0, x1, y0, y1 = min(x0, x), max(x1, x), min(y0, y), max(y1, y)
            for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                if 0 <= nx < w and 0 <= ny < h:
                    k = ny * w + nx
                    if not seen[k] and px[k * 4 + 3] > threshold:
                        seen[k] = 1
                        stack.append(k)
        if count >= 16:
            boxes.append((x0, y0, x1 + 1, y1 + 1))
    return sorted(boxes, key=lambda b: (b[1], b[0]))


def write_png(path, w, h, px):
    raw = b''.join(b'\x00' + bytes(px[y * w * 4:(y + 1) * w * 4]) for y in range(h))

    def chunk(tag, data):
        c = struct.pack('>I', len(data)) + tag + data
        return c + struct.pack('>I', zlib.crc32(tag + data) & 0xffffffff)

    with open(path, 'wb') as f:
        f.write(b'\x89PNG\r\n\x1a\n' + chunk(b'IHDR', struct.pack('>IIBBBBB', w, h, 8, 6, 0, 0, 0))
                + chunk(b'IDAT', zlib.compress(raw, 9)) + chunk(b'IEND', b''))


def main(argv):
    path = argv[1]
    threshold = int(argv[argv.index('--alpha') + 1]) if '--alpha' in argv else 40
    d = open(path, 'rb').read()
    w, h, px = read_blp(d) if d[:4] == b'BLP2' else read_tga(d)
    print('%s %dx%d' % (path, w, h))
    for x0, y0, x1, y1 in components(w, h, px, threshold):
        print('  x %4d-%4d  y %4d-%4d  (%dx%d)' % (x0, x1, y0, y1, x1 - x0, y1 - y0))
    if '--png' in argv:
        write_png(argv[argv.index('--png') + 1], w, h, px)


if __name__ == '__main__':
    main(sys.argv)
