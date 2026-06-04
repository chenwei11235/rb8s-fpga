# RB8S FPGA (Vivado)

Xilinx KU060 RB8S MAX HDMI 2.0 / UHD-SDI FPGA design (Vivado 2022.2).

## Layout

| Path | Description |
|------|-------------|
| `rb8s_hdmi20/vivado/` | Main Vivado project (`rb8s_hdmi20.xpr`) |
| `rb8s_src/` | Product top, constraints, product definitions |
| `src_common/` | Shared RTL, IP cores, constraints |
| `prj_hdmi20/` | Legacy / reference HDMI project |
| `tools/` | Build and utility scripts |
| `FPGA_寄存器列表.xlsx` | Register map (source for `host/scripts/gen_regs_from_xlsx.py`) |

Host driver and SDK live in a separate repo: [rb8s-host](https://github.com/chenwei11235/rb8s-host).

## Open in Vivado

1. Install **Vivado 2022.2** (part: `xcku060-ffva1156-2-e`).
2. Open `rb8s_hdmi20/vivado/rb8s_hdmi20.xpr`.
3. Reset output products / run synthesis & implementation as needed (`.runs/` and bitstreams are not in git).

## Bitstream / MCS

Generate locally via `rb8s_hdmi20/files_generation/` scripts after implementation, or use your release flow.

## Related

- Register headers in host: generated from `FPGA_寄存器列表.xlsx`
- Verified host capture: UHD bulk C2H ~50/60 fps on RB8S hardware (see rb8s-host)
