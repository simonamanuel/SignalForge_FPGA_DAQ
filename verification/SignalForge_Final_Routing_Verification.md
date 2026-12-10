# SignalForge final FTDI_WR_N repair — verification report

**Completed: 0 unconnected items, 0 DRC violations and 0 schematic mismatches.**

The existing saved PCB from the latest SignalForge_Routing_Continuation project was repaired directly. The schematic, design rules, board outline, six-layer stackup and ground-zone definitions are unchanged. No Freerouting, board regeneration, microvias, blind vias, via-in-pad or manufacturing export was used.

## KiCad checks

| Native KiCad 10.0.8 check | Before | Final |
| --- | ---: | ---: |
| Unconnected items | 1 | **0** |
| DRC errors and warnings | 0 | **0** |
| Schematic parity mismatches | 0 | **0** |

The final PCB was saved after zone refill and checked with `--schematic-parity --all-track-errors`. A second native check of that saved file produced the included text report with the same zero counts. The enabled checks, severities and existing ignored-check settings were preserved; no rule was relaxed and no violation was suppressed to obtain these results.

## Repair performed

The G13 escape was blocked by the adjacent FTDI_D4 front-layer breakout, the neighboring FTDI_RXF_N route, inner-layer DEBUG_0 copper and the back-side decoupling pads. Copper and hole geometry were checked across F.Cu, In1.Cu, In2.Cu, In3.Cu, In4.Cu and B.Cu. FTDI_OE_N copper also ruled out one alternative via position.

- **C51:** moved **0.2400 mm left**, from (114.2500, 59.0000) to (114.0100, 59.0000) mm. It remains the same 100 nF +1V1-to-GND decoupling capacitor on the back, with the same orientation and net assignments. Both connections are retained; two short 0.2000 mm wide joining segments were added at its pads. This small shift clears the replacement D4 via without overlapping C49's courtyard. No other footprint was moved, including C60.
- **FTDI_D4:** replaced only its local U11.J12 breakout: eleven track segments and the old via were removed. The replacement uses seven track segments and a 0.4000 / 0.2000 mm through-via at (115.5900, 59.4300). It joins the unchanged In3.Cu routing at (118.7400, 62.5550). The rest of D4 is untouched and remains connected.
- **DEBUG_0:** replaced nine In2.Cu segments between the existing vias at (108.4900, 54.7800) and (121.3900, 64.3800). The replacement stays on In2.Cu and uses the same existing vias. This opens the inner-layer escape corridor for WR_N. The debug pad breakout, vias and routing beyond this local section are unchanged.
- **FTDI_WR_N:** U11.G13 at (115.9900, 59.0300) reaches a standard through-via at (115.5900, 57.9050), the former D4 landing. It then follows In2.Cu to (121.1900, 58.3050), changes to In3.Cu, changes back to In2.Cu at (149.1900, 85.5050), and joins the existing WR_N via at (155.9063, 95.4812). The existing U13.27/R53.2 branch is retained.

All new signal traces are **0.1500 mm** wide; the C51 joining segments are 0.2000 mm. All four new vias, including the replacement D4 via, are conventional tented **0.4000 mm diameter / 0.2000 mm drill** through-vias. Native geometry checks confirm that none overlaps an SMD pad and every new via connects on at least two copper layers. The original 0.1500 mm minimum clearance and all other project constraints remain in force.

The added WR_N track length is **59.5165 mm**, including its G13 escape and join to the existing branch. Two additional layer transitions shortened the first working WR_N path substantially. No new signal tracks were placed on either GND-plane layer.

## Electrical connectivity and preservation

Native KiCad connectivity confirms that each complete schematic endpoint set below is in one connected copper group:

| Net | Schematic endpoints | Result |
| --- | --- | --- |
| FTDI_WR_N | R53.2; U11.G13; U13.27 | Connected |
| FTDI_D4 | U11.J12; U13.17 | Connected |
| FTDI_RXF_N | U11.H14; U13.21 | Connected, existing routing preserved |
| DEBUG_0 | J6.2; U11.B4 | Connected |
| FPGA_CFG2 | R46.1; U11.R10 | Connected, previous repair preserved |
| JTAG_TDI | J4.5; R38.2; U11.R11 | Connected, previous repair preserved |

Of the **2,012** baseline routing objects, **1,991** retain their exact UUID, geometry, width/drill, net and layer. Only the **21** explicitly identified local D4/DEBUG_0 objects were removed: twenty tracks and one via. All removed geometry lies within x=108–122 mm, y=53–65 mm around U11. Thirty-three tracks and four standard vias were added. The added WR_N connection extends to the existing U13 branch without moving or deleting any existing routing there.

All **224** footprints retain their identity, value, side and orientation; C51 is the sole position change. All pad identities, shapes, dimensions and nets are preserved. Every previously connected pad group remains connected. Native pad connectivity groups decrease from 298 to 297, consistent with joining the final separated net. U11.D2 and all earlier completed connections are preserved.

Both GND zones retain their original boundary, net, priority, clearance and settings. After refill, each consists of **one connected filled polygon with zero isolated polygons**. New through-vias produce the normal local antipads. No GND plane was deleted or reassigned, and the existing In1.Cu FPGA_CFG2 repair is untouched.

The project file, root schematic, eight hierarchical child sheets, custom symbol libraries and symbol table are byte-for-byte unchanged. The native schematic parity check reports zero mismatches. Exact old/new routing inventories, pad-group evidence, endpoint coordinates, via layer connections and source-file hashes are included in `verification/Connectivity_and_Preservation.json` and the accompanying snapshots.

## File identity and deliverable

| PCB | SHA-256 |
| --- | --- |
| Latest saved input | `5dde49c18a39109cc2bedecbe0527f100e3032d5bd92294df9396ed21caa66af` |
| Corrected PCB | `aaaff6f5ad0fab895cac1966f575b56509bb3c25b7060f7ad32e103f61232ec9` |

The ZIP contains the corrected existing KiCad PCB, its project, all nine schematic files, custom symbol libraries and symbol table, this report, native DRC JSON/text reports, schematic netlist and preservation/connectivity evidence. The untouched input project is retained locally in `routing_final_2026-12-10/baseline`.

**Unresolved routing or manufacturing-rule blockers: none reported by the enabled KiCad checks.** DRC and connectivity verification establish the requested geometric/electrical connection result; no signal-integrity simulation, timing analysis or fabrication capability certification is claimed.
