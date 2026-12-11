# SignalForge enclosure - Revision B (board STEP fitted)

**Status: CAD MECHANICAL CONCEPT. Not approved for machining, printing or assembly release.**

This revision is based on the KiCad STEP assembly uploaded on December 11, 2026. It does not alter the PCB, electronics, or the engineering-project ZIP. All dimensions are millimetres.

## 3D enclosure previews

![Rev B SignalForge enclosure — closed model](../images/SignalForge_Enclosure_RevB_Closed.jpg)

![Rev B SignalForge enclosure — removable lid separated from base](../images/SignalForge_Enclosure_RevB_Exploded.jpg)

*Actual Revision B case meshes; mechanical concept only, with PCB and electronic components omitted from these renders.*

## What changed from Rev A

- Integrated **all 205 STEP solids** into an enclosure assembly, including the real PCB, two real BNC bodies and available other components.
- Aligned the PCB to the existing **140 x 100 mm** board and **124 x 84 mm** mounting grid, without further manual dimension checks.
- Reflected the original base/lid across the enclosure Y-midplane to align STEP coordinates with real component positions while **leaving the actual PCB STEP unchanged**.
- Re-cut front BNC access holes at the actual connector axes: **Y=44.0 mm and 81.0 mm; Z=20.695 mm**. Rev A provisionally used Z=23.000 mm.
- Retained provisional **22 mm** access diameters; external BNC cable/plug mating and strain relief remain unverified. The frontmost modelled BNC face lies **8.52 mm behind the external face** of the front wall.
- Kept the USB J5 rear cutout **provisional (19 x 16 mm)**. The **Lumberg 2411 02 USB-B 3D solid is missing** from the uploaded STEP; its KiCad footprint fabrication outline is available and shown as a thin outline, **not a solid or fit-proven port**.
- Verified available STEP solids against the enclosure shell. See `SignalForge_RevB_Fitcheck.json` for the precise clash findings and clearances.

## Useful files

- `SignalForge_Enclosure_RevB_AutoCAD_Mac_Compact.dxf`: **recommended on Mac**; compact shaded mesh preview of the actual Rev B base and lid, with a J5 footprint outline. For the full fitted-component visualization, see the separately preserved enclosure archive.
- The larger full-component AutoCAD DXF is retained in the separate Rev B archive; it is **not** tracked in this GitHub repository.
- `SignalForge_Enclosure_RevB_Dimensioned_2D.dxf`: editable top/front/rear drawings, port locations and notes.
- The complete assembled-PCB STEP and the 37 MB fitted solid assembly are retained in the separate enclosure archive, not this repository.
- Separate `..._Base.step`, `..._Lid.step`, and `.stl` bodies: manufacturing-intent geometry only after fit checks/fastener review.
- `SignalForge_Enclosure_RevB_Engineering_Review.pdf`: two-page technical illustration and current mechanical release gates.
- `SignalForge_RevB_Fitcheck.json`: exact geometry and interference assessment.
- The original exported PCB assembly STEP is retained in the separate enclosure archive.

## Remaining fit gates (do not skip for actual fabrication)

1. Supply the missing `Connector_USB.3dshapes/USB_B_Lumberg_2411_02_Horizontal.step` model from the KiCad 3D library and re-export assembly, or validate J5 directly from the Lumberg manufacturer dimension drawing. Confirm rear aperture and USB mating-shell reach.
2. Confirm actual BNC mating plug envelope, bayonet rotation space and reach into the **8.52 mm** recessed connectors. Increase opening or redesign front panel if necessary.
3. Select a strain-relief/cable gland for J3's 5 V feed (J3 is an internal terminal, not an external power jack).
4. Validate lid/PCB screws, inserts, assembly access, material shrink/clearances and thermal/EMI requirements.
5. Verify interference against every missing 3D component model before final signoff. Zero clashes for the **available** STEP solids is not total assembly certification.

### AutoCAD for Mac

Open `SignalForge_Enclosure_RevB_AutoCAD_Mac_Compact.dxf`. Set `VSCURRENT` to `Shaded` and isometric view. To see inside the enclosure, hide `CASE_LID` through the layer palette or `-LAYER` > `OFF` > `CASE_LID`. Save as `.dwg` using Save As. `3DFACE` geometry is intentionally a visualization, not editable solid CAD. Native STEP files preserve analytic solids for mechanical modification in a STEP-capable app.
