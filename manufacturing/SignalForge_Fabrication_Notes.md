# SignalForge — PCB Fabrication and Assembly Notes

**Status:** Design documentation for manufacturer review; not a fabrication approval.

## Board construction (KiCad design settings)

- Board type: Six-layer rigid FR-4 PCB.
- Nominal finished thickness: **1.60 mm** (subject to manufacturer's stackup and tolerance approval).
- Copper layers, top to bottom: **F.Cu / In1.Cu / In2.Cu / In3.Cu / In4.Cu / B.Cu**.
- KiCad nominal copper thickness: **0.035 mm** for each of the six copper layers. Manufacturer to confirm achievable finished outer-layer plating thickness.
- Dielectrics, top to bottom: 0.100 mm FR-4 prepreg / 0.535 mm FR-4 core / 0.100 mm FR-4 prepreg / 0.535 mm FR-4 core / 0.100 mm FR-4 prepreg.
- KiCad solder mask thickness setting: 0.010 mm per side.
- Controlled-impedance option: **not enabled**. No controlled-impedance fabrication requirement has been established.

## Surface finish and features

- Copper surface finish: **ENIG**, as selected in KiCad Board Setup.
- Top and bottom solder mask and silkscreen layers provided.
- Standard via tenting: enabled on **front and back**; confirm with the manufacturer for any exceptions and via process limitations.
- Plated board edges: **not specified**.
- Edge-card contacts: **none**.
- Board profile and holes: follow **Edge.Cuts** Gerber and separate **PTH/NPTH Excellon** drill files. The drill outputs distinguish plated and non-plated holes.
- Solder mask expansion, minimum web and mask-to-copper clearance: **0 mm in KiCad** (defaults, **not** explicit manufacturing clearance specifications). Manufacturer to confirm mask expansion, solder-mask dams, and registration tolerances for fine-pitch packages.
- Solder paste: use supplied F.Paste and B.Paste outputs. Stencil aperture adjustments must be confirmed for component/paste process.

## Design-rule and assembly context

- PCB routing design used a 0.150 mm minimum trace width and 0.150 mm clearance constraint. The repaired FTDI_WR_N area uses standard through-vias of 0.400 mm diameter / 0.200 mm drill; these figures are **not** a replacement for a complete board-wide drill table.
- No microvias were used in the final routing repair.
- Two-sided SMD placement files are provided.
- **R50 and R51 are DNP (do not populate)**; omit from assembly. Retain their pad geometry on the bare board.
- The routing verification report supplied with the project reported **0 unconnected items, 0 DRC violations, and 0 schematic mismatches** on the verified baseline. Revalidate native DRC/outputs if making subsequent electrical or geometrical changes.

## Manufacturer sign-off items

Before ordering fabrication or PCBA, confirm the actual six-layer stackup and finished thickness tolerance; copper weight/plating, drill finished sizes and tolerances, minimum annular rings and mask-web capabilities, ENIG specification, solder-mask color and legend color, outline tolerances, assembly placement coordinate/rotation conventions, and component procurement/MPN completeness. The BOM is a component summary and does not itself establish sourceable manufacturer part numbers for every item.

## Deliverables to provide

- Gerber X2 outputs for the six copper layers, F/B.Mask, F/B.Paste, F/B.Silkscreen and Edge.Cuts, together with the Gerber job file.
- Excellon PTH and NPTH drill files.
- Top and bottom component placement CSV files.
- BOM CSV with explicit DNP information.
- F.Fab, B.Fab, and Edge.Cuts drawing PDFs.
- KiCad project and latest native DRC verification report if requested by fabricator/assembler.
