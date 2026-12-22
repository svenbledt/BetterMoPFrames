"""Converts a retail BLP2 texture to an RLE TGA the 5.4.8 client reads.

Retail ships many sheets as raw BGRA (encoding 3), which neither Pillow nor 5.4.8 decodes; DXT ones go through
Pillow. Usage: python tools/blp2tga.py in.blp out.tga
"""
import struct
import sys

from PIL import Image


def load(path):
    data = open(path, 'rb').read()
    if data[:4] != b'BLP2':
        raise ValueError(path + ': not a BLP2 file')
    width, height = struct.unpack('<II', data[12:20])
    offset = struct.unpack('<16I', data[20:84])[0]
    if data[8] == 3:
        return Image.frombytes('RGBA', (width, height), data[offset:offset + width * height * 4], 'raw', 'BGRA')
    return Image.open(path).convert('RGBA')


if __name__ == '__main__':
    load(sys.argv[1]).save(sys.argv[2], compression='tga_rle')
