#!/usr/bin/env python3
"""
Patches Noctalia binary to support per-workspace distinct Pac-Man ghost colors.
Colors:
- Workspace 1: Blinky (Red: #ff3b30)
- Workspace 2: Pinky (Pink: #ec4899)
- Workspace 3: Inky (Cyan: #48d0e0)
- Workspace 4: Clyde (Orange: #fb8f6f)
- Workspace 5: Scared Blue (#38bdf8)
- Workspace 6: Sue (#c084fc)
- Workspace 7: Funky (#4ade80)
- Workspace 8: Blinky (#ff3b30)
"""
import struct
import shutil
import subprocess
import os

SRC_BIN = "/usr/bin/noctalia"
DST_BIN = os.path.expanduser("~/.local/lib/noctalia/noctalia")
DST_TMP = DST_BIN + ".new"

# Code cave 1 (at 0x10e0800): for hook 1 at 0xc91ea2
asm_cave1 = """
.intel_syntax noprefix
.text
_start:
    mov rdx, QWORD PTR [rbx+0x698]
    mov QWORD PTR [rbp-0x6b0], rdx
    movss xmm5, DWORD PTR [rip + float_one]
    movss DWORD PTR [rbp-0x6f0], xmm5
    mov rax, QWORD PTR [rbp-0x708]
    mov rcx, QWORD PTR [rax]
    movzx ecx, BYTE PTR [rcx]
    sub ecx, 0x31
    and ecx, 0x07
    shl rcx, 4
    lea rdx, [rip + ghost_table1]
    movdqu xmm1, XMMWORD PTR [rdx + rcx]
    movaps XMMWORD PTR [rbp-0x6c0], xmm1
    movss xmm0, DWORD PTR [rbp-0x6f0]
    .byte 0xe9, 0x00, 0x00, 0x00, 0x00

float_one:
    .long 0x3f800000

.align 16
ghost_table1:
    .long 0x00000000, 0x3f800000, 0x3e6ceced, 0x3e40c0c1
    .long 0x00000000, 0x3f6ceced, 0x3e909091, 0x3f19999a
    .long 0x00000000, 0x3e909091, 0x3f50d0d1, 0x3f60e0e1
    .long 0x00000000, 0x3f7bfbfc, 0x3f0f8f90, 0x3edededf
    .long 0x00000000, 0x3e60e0e1, 0x3f3dbdbe, 0x3f78f8f9
    .long 0x00000000, 0x3f408485, 0x3f048485, 0x3f7cfcfe
    .long 0x00000000, 0x3e94de80, 0x3f5ede80, 0x3f008081
    .long 0x00000000, 0x3f800000, 0x3e6ceced, 0x3e40c0c1
"""

# Code cave 2 (at 0x10e0900): for hook 2 at 0xd23aa6
asm_cave2 = """
.intel_syntax noprefix
.text
_start:
    mov rcx, QWORD PTR [rdx]
    movzx ecx, BYTE PTR [rcx]
    sub ecx, 0x31
    and ecx, 0x07
    shl rcx, 4
    lea r8, [rip + ghost_table2]
    movdqu xmm0, XMMWORD PTR [r8 + rcx]
    movups XMMWORD PTR [rax], xmm0
    mov rcx, QWORD PTR [rsi + 0x7a8]
    mov QWORD PTR [rax + 0x10], rcx
    .byte 0xe9, 0x00, 0x00, 0x00, 0x00

.align 16
ghost_table2:
    .long 0x00000000, 0x3f800000, 0x3e6ceced, 0x3e40c0c1
    .long 0x00000000, 0x3f6ceced, 0x3e909091, 0x3f19999a
    .long 0x00000000, 0x3e909091, 0x3f50d0d1, 0x3f60e0e1
    .long 0x00000000, 0x3f7bfbfc, 0x3f0f8f90, 0x3edededf
    .long 0x00000000, 0x3e60e0e1, 0x3f3dbdbe, 0x3f78f8f9
    .long 0x00000000, 0x3f408485, 0x3f048485, 0x3f7cfcfe
    .long 0x00000000, 0x3e94de80, 0x3f5ede80, 0x3f008081
    .long 0x00000000, 0x3f800000, 0x3e6ceced, 0x3e40c0c1
"""

def assemble(code):
    s_path = "/tmp/_cave.s"
    o_path = "/tmp/_cave.o"
    bin_path = "/tmp/_cave.bin"
    with open(s_path, "w") as f:
        f.write(code)
    subprocess.run(["as", "-o", o_path, s_path], check=True)
    subprocess.run(["objcopy", "-O", "binary", "-j", ".text", o_path, bin_path], check=True)
    with open(bin_path, "rb") as f:
        return bytearray(f.read())

def main():
    os.makedirs(os.path.dirname(DST_BIN), exist_ok=True)
    shutil.copyfile(SRC_BIN, DST_TMP)

    # Build cave 1
    cave1_bytes = assemble(asm_cave1)
    cave1_base = 0x10e0800
    jmp1_off = cave1_bytes.find(b"\xe9\x00\x00\x00\x00")
    rel1 = 0xc91645 - (cave1_base + jmp1_off + 5)
    cave1_bytes[jmp1_off+1:jmp1_off+5] = struct.pack("<i", rel1)

    # Build cave 2
    cave2_bytes = assemble(asm_cave2)
    cave2_base = 0x10e0900
    jmp2_off = cave2_bytes.find(b"\xe9\x00\x00\x00\x00")
    rel2 = 0xd23a08 - (cave2_base + jmp2_off + 5)
    cave2_bytes[jmp2_off+1:jmp2_off+5] = struct.pack("<i", rel2)

    with open(DST_TMP, "r+b") as f:
        # Expand LOAD 3 Phdr
        f.seek(64 + 3 * 56)
        ph = f.read(56)
        p_type, p_flags, p_offset, p_vaddr, p_paddr, p_filesz, p_memsz, p_align = struct.unpack("<IIQQQQQQ", ph)
        f.seek(64 + 3 * 56)
        f.write(struct.pack("<IIQQQQQQ", p_type, p_flags, p_offset, p_vaddr, p_paddr, 0x10af000, 0x10af000, p_align))

        # Write caves
        f.seek(cave1_base)
        f.write(cave1_bytes)
        f.seek(cave2_base)
        f.write(cave2_bytes)

        # Hook 1
        h1_rel = cave1_base - (0xc91ea2 + 5)
        h1_bytes = b"\xe9" + struct.pack("<i", h1_rel) + b"\x90" * (58 - 5)
        f.seek(0xc91ea2)
        f.write(h1_bytes)

        # Hook 2
        h2_rel = cave2_base - (0xd23aa6 + 5)
        h2_bytes = b"\xe9" + struct.pack("<i", h2_rel) + b"\x90" * (34 - 5)
        f.seek(0xd23aa6)
        f.write(h2_bytes)

        # Expand section 12 in section headers
        f.seek(21305208 + 12 * 64)
        sh = f.read(64)
        name, stype, flags, addr, offset, size, link, info, addralign, entsize = struct.unpack("<IIQQQQIIQQ", sh)
        f.seek(21305208 + 12 * 64)
        f.write(struct.pack("<IIQQQQIIQQ", name, stype, flags, addr, offset, 0x890, link, info, addralign, entsize))

    os.chmod(DST_TMP, 0o755)
    os.replace(DST_TMP, DST_BIN)
    print("Successfully patched Noctalia at", DST_BIN)

if __name__ == "__main__":
    main()
