# SignalForge manufacturer engineering/DFM review request

**REVIEW ONLY — fabrication/assembly not authorized.** No manufacturer has approved this design. No order has been placed. No specific fabricator or assembler is selected. Return written deviations/stackup/CAM questions for approval before production; do not silently change layout, mask, drill size, copper weight or impedance geometry.

## Source authority and supplied files

Authoritative native board: `hardware/SignalForge/SignalForge.kicad_pcb`, SHA-256 `12706a5277bf1ee1ea003d4eaba58ce814957294f5eabd68d49a64d414ed6e72`.

Use **only `hardware/SignalForge/Manufacturing/`** for CAM/assembly exports. It contains 6 copper Gerbers, front/back mask/paste/legend, outline, Gerber job, PTH/NPTH drills, top/bottom CSV placement, fabrication drawings and the original value-only BOM. The native source includes all hierarchical schematics and custom libraries. `closure/procurement/ASSEMBLY_QUALIFICATION.csv` is the supplemental engineering review BOM; it is **not an approved purchase BOM**. The original BOM has no manufacturer part numbers for generic passives.

Root-level duplicate Gerbers differ only in creation timestamps after normalization; the old manufacturing ZIP matches the 23 current Manufacturing files byte-for-byte. Use the directory above anyway to avoid mixing exports. Historical verification/manufacturing packages remain intact for traceability.

New checks compare **all 1,732 line-track primitives** on all six copper layers with the Gerber conductor primitives, with zero missing/extra segments. All **338 PTH** and **4 NPTH** holes match at ≤0.0005 mm observed coordinate error, using 0.001 mm per-axis export tolerance. All **202 SMD placements** (151 top/51 bottom) match native reference/value/package/side/rotation/coordinates. This is not a complete polygon/mask CAM-netlist verification; please run that against the supplied native/netlist evidence.

## Required stack and process review

| Parameter | Saved design / review requirement |
|---|---|
| Board size | **140.0000 × 100.0000 mm** outline centerlines, from X50–190/Y50–150; Gerber job's 140.05×100.05 includes outline stroke |
| Finished thickness | 1.6000 mm nominal; fabricator must propose finished tolerance |
| Layers | F.Cu / In1.Cu / In2.Cu / In3.Cu / In4.Cu / B.Cu |
| Copper | Saved nominal 0.0350 mm on each layer; confirm inner base and outer **finished** copper. Power calculations propose ≥0.0300 mm minimum; don't assume nominal is minimum |
| Dielectric gaps | 0.1000 / 0.5350 / 0.1000 / 0.5350 / 0.1000 mm nominal |
| Mask | Saved 0.0100 mm front/back; substrate+copper sum 1.5800 mm, plus two masks =1.6000 mm in CAD |
| Material | Saved generic FR4, Er4.5/tanδ0.02; propose actual laminate/prepreg/core, Tg, dielectric tolerances and frequency data |
| Ground references | In1.Cu and In4.Cu GND zones; preserve plane/return geometry |
| Finish | ENIG; confirm thickness/process and BGA suitability |
| Copper features | Minimum track and electrical clearance 0.1500 mm; do not reduce rules |
| Standard vias | Minimum 0.4000 mm pad /0.2000 mm drill; nominal annulus0.1000 mm; no blind/buried/microvias |
| Via drill counts | 80×0.2000 mm;216×0.3000 mm |
| Other PTH | 12×0.2000 mm thermal holes;2×0.8000;4×0.8900;4×0.9500;12×1.0000;2×1.3000;4×2.0100;2×2.3000 mm |
| NPTH | 4×3.2000 mm mounting holes |
| Plating / aspect | Proposed minimum barrel copper0.0200 mm for calculations. Nominal1.6/0.2=8:1; confirm drill-tool versus finished-hole interpretation and maximum-thickness aspect ratio |

The CAD dielectric numbers describe a target, not a confirmed manufacturer's stack. Do not substitute a catalog 6-layer stack without returning electrical/impedance consequences for approval. Thickness tolerances and drill oversize can alter annular ring and aspect ratio. The .1000 mm nominal via ring must meet the chosen fabricator's **via** requirements; through-hole component annular-ring rules may differ.

JLCPCB's official rigid-board capabilities were consulted as a reference, not a supplier approval: 1 oz multilayer track/space and green-mask processes have nominal capabilities compatible with many saved features; published 2 oz and component-PTH rules differ. This does not qualify the specific stack, .4/.2 via, .2 thermal holes, mask registration, BGA or entire job. The candidate fabricator must accept each explicitly.

## Fine-pitch and assembly questions requiring written answers

1. **U11 BGA:** 256 balls,0.8000 mm pitch,0.3200 mm copper pads. There are no standard-via centers inside its copper pads in the native read-only check. Validate minimum copper/pad-to-track clearance, drill registration, annular ring, escapes, solder-mask relief/web and actual ball/pad compatibility. U11 has an explicit **+0.0750 mm footprint solder-mask override** despite the zero global setting. The saved front mask includes the matching0.4700 mm circular aperture: nominal adjacent BGA mask web is0.3300 mm. This provides actual NSMD relief geometry. Confirm the fabricator's registration and finished-opening tolerance preserve that relief and nearby via tenting; no mask edit is requested.
2. **U8–U10 exposed pads:** the footprint contains **12 plated0.2000 mm holes inside the three thermal-pad areas** (four per regulator). They are component pads, not routing vias. Return a solder-wicking/voiding plan: filled/capped process or a validated tenting/paste-window process. Generic “no via-in-pad” statements do not cover these existing thermal holes. Do not automatically fill/cap all routing vias or change their pads.
3. **Stencil/reflow:** propose thickness and BGA/QFN aperture reductions/windowing, double-sided reflow order, support, MSL bake/dry-pack rules, ENIG-compatible profile, BGA X-ray and QFN void acceptance. Confirm bottom decouplers and top BGA retention/clearance during the second pass.
4. **Mask/legend:** global saved mask expansion and minimum web are zero; U11 overrides expansion to+0.075mm. These are CAD settings, not process tolerances. Confirm achievable mask registration/web at fine-pitch pads and tenting of standard vias. Return any CAM changes before applying them.
5. **USB:** FT232H is a high-speed USB2 interface. The saved project has no established controlled-impedance qualification. Review actual D+/D− geometry, connector/ESD/resistor sections, return paths and stub/via effects against **90 Ω differential** and appropriate tolerance, using the proposed stack and fabrication etch/plating. Return field-solver/impedance/length-skew results. Do not infer USB compliance from native clearance DRC or matching track counts.
6. **Power/thermal:** supply minimum copper/plating tolerances and permitted current/temperature rise for long .15/.20 mm power traces. Engineering must close FPGA pin voltage/PDN and regulator thermal/inrush/fuse coordination before release. Three nominal3A regulators do not qualify a3A-per-rail board.
7. **Mechanics:** verify BNC shell/lead holes, USB-B mounting pins, terminal block, header pin1/rotation and3.2mm mounting-hole/chassis clearance. Existing J3 footprint-filter metadata warning requires mechanical drawing acceptance, not an electrical net change.
8. **Placement/BOM:** CSV uses absolute X and inverted absolute Y in millimetres. Bottom coordinates are not pre-mirrored; assembler must apply its documented transform. Approve all rotations/pin1/polarities against the Fab drawings. R50/R51 are DNP; test points and mounting holes are not purchased parts. Through-hole connectors/crystal are absent from SMD CSV and must be included in manual/TH assembly planning.
9. **CAM acceptance:** compare copper polygons/zones, netlist, mask/paste, outline, drill map and drill registration; report acid traps/slivers/isolated copper, copper-to-edge/hole clearance, rout/panel tabs and tooling. Proposed panels/tooling are review outputs, not authority to change the supplied board.

Provide the accepted stack, capability exceptions, CAM/impedance/assembly review and exact file hashes in the written response. Manufacturer approval is a release gate; this request has only been prepared, not sent.
