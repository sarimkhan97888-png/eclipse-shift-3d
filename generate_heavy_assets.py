import os, math, struct, wave, zlib

os.makedirs("assets/textures", exist_ok=True)
os.makedirs("assets/audio", exist_ok=True)
os.makedirs("assets/models", exist_ok=True)

def write_png(path, w, h, rgb_bytes):
    raw = bytearray()
    stride = w * 3
    for y in range(h):
        raw.append(0)
        raw.extend(rgb_bytes[y*stride:(y+1)*stride])
    comp = zlib.compress(bytes(raw), level=1)
    def chunk(tag, data):
        return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", zlib.crc32(tag + data) & 0xffffffff)
    ihdr = struct.pack(">IIBBBBB", w, h, 8, 2, 0, 0, 0)
    with open(path, "wb") as f:
        f.write(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", ihdr) + chunk(b"IDAT", comp) + chunk(b"IEND", b""))

# Generate 4 high-detail 2048x2048 PBR textures (~12MB each, ~48MB total)
w, h = 2048, 2048
for idx, (name, base_r, base_g, base_b) in enumerate([
    ("obsidian_albedo.png", 28, 34, 52),
    ("obsidian_normal.png", 128, 128, 255),
    ("eclipse_metal_roughness.png", 90, 140, 210),
    ("nebula_sky_panorama.png", 18, 12, 42),
]):
    buf = bytearray(w * h * 3)
    for y in range(h):
        row_off = y * w * 3
        v = (y * 13 + idx * 37) & 255
        for x in range(w):
            i = row_off + x * 3
            n = ((x * 73 + y * 151 + idx * 97) ^ (x >> 2)) & 63
            buf[i] = (base_r + n + (v >> 2)) & 255
            buf[i+1] = (base_g + ((x ^ y) & 63)) & 255
            buf[i+2] = (base_b + n) & 255
    write_png(f"assets/textures/{name}", w, h, buf)

# Generate high-poly 3D OBJ arena & monolith meshes (~25MB total)
for m_idx, m_name in enumerate(["eclipse_citadel.obj", "gravity_rings.obj"]):
    with open(f"assets/models/{m_name}", "w") as f:
        f.write(f"# High-poly procedural mesh {m_name}\n")
        segs = 520
        rings = 520
        for r in range(rings):
            phi = (r / rings) * math.pi
            for s in range(segs):
                theta = (s / segs) * 2.0 * math.pi
                rad = 12.0 + math.sin(theta * 6 + m_idx) * 1.5
                x = rad * math.sin(phi) * math.cos(theta)
                y = rad * math.cos(phi)
                z = rad * math.sin(phi) * math.sin(theta)
                f.write(f"v {x:.4f} {y:.4f} {z:.4f}\n")
        for r in range(rings - 1):
            for s in range(segs - 1):
                a = r * segs + s + 1
                b = a + 1
                c = a + segs
                d = c + 1
                f.write(f"f {a} {b} {d}\nf {a} {d} {c}\n")

# Generate uncompressed 48kHz stereo WAV soundtrack & SFX (~42MB total)
sr = 48000
for a_idx, (a_name, dur, freq) in enumerate([
    ("eclipse_main_theme.wav", 150, 110.0),
    ("gravity_shift_sfx_bank.wav", 70, 220.0),
]):
    total_samples = sr * dur
    with wave.open(f"assets/audio/{a_name}", "wb") as wf:
        wf.setnchannels(2)
        wf.setsampwidth(2)
        wf.setframerate(sr)
        chunk_samples = 48000
        for start in range(0, total_samples, chunk_samples):
            count = min(chunk_samples, total_samples - start)
            frames = bytearray(count * 4)
            for i in range(count):
                t = (start + i) / sr
                val = int(14000 * math.sin(2 * math.pi * freq * t) * math.cos(0.5 * t))
                struct.pack_into("<hh", frames, i * 4, val, -val)
            wf.writeframes(frames)

print("Heavy assets generated successfully!")
