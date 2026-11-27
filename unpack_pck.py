import os, struct, sys

pck_path, out_dir = sys.argv[1], sys.argv[2]
with open(pck_path, "rb") as f:
    assert f.read(4) == b"GDPC", "Invalid PCK"
    ver, maj, min_v, patch, flags = struct.unpack("<IIIII", f.read(20))
    files_base = struct.unpack("<Q", f.read(8))[0]
    f.seek(16 * 4, 1)
    count = struct.unpack("<I", f.read(4))[0]
    entries = []
    for _ in range(count):
        plen = struct.unpack("<I", f.read(4))[0]
        raw_path = f.read(plen).rstrip(b"\x00").decode("utf-8")
        rel_path = raw_path.replace("res://", "")
        ofs, size = struct.unpack("<QQ", f.read(16))
        f.seek(16 + 4, 1)
        entries.append((rel_path, files_base + ofs, size))
    for rel_path, abs_ofs, size in entries:
        dest = os.path.join(out_dir, rel_path)
        os.makedirs(os.path.dirname(dest), exist_ok=True)
        f.seek(abs_ofs)
        with open(dest, "wb") as out_f:
            out_f.write(f.read(size))
print(f"Unpacked {len(entries)} files into {out_dir}")
