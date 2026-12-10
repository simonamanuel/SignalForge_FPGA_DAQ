![Angled top-side KiCad render of SignalForge](images/SignalForge_3D_Top_Angled.png)

# SignalForge — FPGA Data Acquisition PCB

I designed SignalForge to get hands-on experience taking an FPGA-based mixed-signal board from the schematic stage through PCB layout and manufacturing files. The idea was to bring two analog input channels into an ADC, connect that data path to an FPGA, and provide a USB interface to a host computer.

The PCB design is complete, and the final KiCad checks report **zero unconnected items, zero DRC violations, and zero schematic mismatches**. I also prepared the Gerbers, drill files, BOM, placement files, and fabrication drawings. **I haven't fabricated or tested the board yet**, so the results here describe the design and CAD verification—not measured hardware performance.

## What I built

The design uses two BNC inputs, analog conditioning, an ADS7253 ADC, a Lattice ECP5 FPGA, and an FT232H USB interface. I also included the power supplies, voltage reference, FPGA configuration memory, JTAG/debug connections, and test points.

```text
BNC input 1 -> Analog front end --\
                                +--> ADS7253 ADC --> ECP5 FPGA --> FT232H --> USB-B
BNC input 2 -> Analog front end --/                      |
                                                     SPI flash / JTAG
5 V input ------> Regulators and reference -----------> support circuits
```

I organized the schematic into a top-level sheet and eight child sheets. Keeping the power, FPGA core, FPGA configuration, analog channels, ADC, USB, and debug circuitry separate made the design easier to work through and check.

| Area | Main components |
| --- | --- |
| Analog inputs | Two BNC connectors; OPA2320AIDR and OPA320AIDBVR stages |
| ADC and reference | ADS7253IPWR; REF5025AIDR |
| FPGA | Lattice LFE5U-25F-7BG256I (ECP5, BGA-256) |
| USB | FT232HL, USB-B connector, 93LC56BT-I/OT EEPROM |
| Configuration | W25Q128JVSIQ flash; JTAG |
| Power | Three TPS62130ARGTR regulators, inductors, and decoupling |

## PCB layout

I laid out the design on a **six-layer, 1.6 mm FR4 board**. The dense FPGA breakout and the mix of analog and digital circuits made routing a much bigger part of the project than it would be on a simple two-layer board.

| Setting | Value |
| --- | --- |
| Copper layers | F.Cu, In1.Cu, In2.Cu, In3.Cu, In4.Cu, B.Cu |
| Nominal copper thickness | 0.035 mm per layer |
| Minimum trace width / clearance | 0.15 mm / 0.15 mm |
| Standard breakout via | 0.40 mm diameter / 0.20 mm drill |
| Finish selected | ENIG |
| Solder mask | Top and bottom; vias tented on both sides |

These are the settings used in KiCad. The exact stackup, tolerances, and process details would still need to be confirmed with the board manufacturer.

## The routing problem I had to work through

Near the end, I had one connection left open: **`FTDI_WR_N` at FPGA `U11.G13`**. The available escape routes were boxed in by the nearby `FTDI_D4` and `FTDI_RXF_N` tracks, an inner-layer `DEBUG_0` route, and decoupling components on the back of the board.

Rather than disturbing the completed routing elsewhere, I focused the changes around that area. The final repair moved C51 by 0.24 mm, rebuilt the local `FTDI_D4` breakout, adjusted part of `DEBUG_0` on In2.Cu, and took `FTDI_WR_N` through In2.Cu and In3.Cu to its existing connection. It used ordinary through-vias—no microvias or schematic changes.

The preservation check shows that **1,991 of 2,012 original routing objects were unchanged**. More importantly, the final connection was closed without introducing new DRC errors.

## How I checked the design

I ran KiCad's native design-rule and schematic-parity checks on the saved PCB and kept the reports with the project.

| Check | Before final repair | After |
| --- | ---: | ---: |
| Unconnected items | 1 | **0** |
| DRC errors/warnings | 0 | **0** |
| Schematic mismatches | 0 | **0** |

I also checked the final net connections and reviewed the exported Gerbers and drill files. This confirms the CAD design is connected and passes the enabled KiCad checks; it doesn't replace electrical testing, FPGA timing analysis, or a manufacturer review.

## Manufacturing files

I put together a separate manufacturing package so the design is ready to send for a fabrication quote or review. It contains 13 Gerber layers and a Gerber job file, PTH/NPTH drill files, a grouped BOM, three fabrication drawings, fabrication notes, and separate top/bottom placement files.

The placement files contain **151 top-side and 51 bottom-side entries**. I checked that U8, U9, and U10 were included even though their SMD packages have thermal vias. R50 and R51 are marked **Do Not Populate** and excluded from placement.

## What still needs to be done

The next stage would be to review the stackup and manufacturing tolerances with a fabricator, decide how to handle the exposed-pad thermal vias and stencil openings, and complete the BOM with orderable part numbers. The DNP pad openings also need to be reviewed before producing a stencil.

If I have the PCB made, I'd start with assembly inspection and rail checks, then work through the clock, JTAG/FPGA programming, ADC communication, and USB transfer. After that, I could measure the actual analog performance and check timing and signal integrity. **None of those hardware tests are being claimed as complete.**

## Project files

```text
SignalForge/
├── README.md
├── design/          # KiCad schematic, PCB, and custom libraries
├── verification/    # DRC reports, netlist, and connectivity evidence
├── manufacturing/   # Gerbers, drill files, BOM, drawings, placement files
└── portfolio/       # Short case study and presentation
```

**Short project description:** Designed and verified a six-layer FPGA data acquisition PCB in KiCad, integrating dual analog front ends, an ADS7253 ADC, Lattice ECP5 FPGA, FT232H USB interface, and regulated power. Completed the final FPGA breakout with localized multilayer rerouting, reached zero open connections and DRC violations in KiCad, and prepared the fabrication and assembly files for manufacturer review.


## Portfolio and documents

[View Project on Portfolio](https://simonamanuel.github.io/signalforge.html) · [Engineering case study](portfolio/SignalForge_Engineering_Case_Study.pdf) · [Presentation](portfolio/SignalForge_Portfolio_Presentation.pdf)

## Source and export revision note

The archived KiCad source records copper finish "None", while the supplied Gerber job specifies ENIG. I have preserved both original revisions; the selected manufacturing finish is ENIG. The source and exports are not claimed to be binary-identical. Manufacturer review is required before ordering.
