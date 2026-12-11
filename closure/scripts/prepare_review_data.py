"""Build traceable assembly review and vendor timing handoff from existing evidence."""
from pathlib import Path
import json,csv,hashlib,collections
ROOT=Path(__file__).resolve().parents[2]
inv=json.loads((ROOT/'closure/reports/manufacturing_inventory.json').read_text())
def savecsv(path,rows):
    keys=list(dict.fromkeys(k for row in rows for k in row))
    with path.open('w',newline='') as f:
        w=csv.DictWriter(f,fieldnames=keys);w.writeheader();w.writerows(rows)
critical={'R25':'100K','R27':'32K0','R28':'255K','R29':'120K','R30':'75K0','R31':'200K'}
rescodes={'20k':'20K0','10k':'10K0','33R':'33R0','6k':'6K00','4.7k':'4K70','1k':'1K00','22R':'22R0','12k':'12K0','39k':'39K0','2k':'2K00','27R':'27R0'}
rows=[]
for ref,f in inv['components'].items():
    value=f['value'];mpn='';origin='OPEN';decision='BLOCKED';missing='Exact ordering code, approved mechanical drawing, current authorized-channel quote and lifecycle confirmation required.'
    if ref.startswith(('H','TP')):
        decision='PASS';origin='Not assembled';missing='Mounting hole or bare PCB test pad; no electronic component to procure.'
    elif f['dnp']:
        decision='PASS';origin='DNP';missing='Do not populate; preserve native DNP.'
    elif ref in critical:
        mpn='TNPW0603'+critical[ref]+'BYEA';origin='Proposed same-value selection';decision='CONDITIONAL'
        missing='Vishay TNPW family ordering code: 0.1%, 10ppm/K, 0603. Exact value/suffix quote and total <=0.3% qualification budget required; not an authorized substitute for a different resistance.'
    elif ref.startswith('R') and value in rescodes:
        mpn='TNPW0603'+rescodes[value]+'BEEA';origin='Proposed same-value selection';decision='CONDITIONAL'
        missing='0.1%, 25ppm/K, 0603 family-compatible selection. Confirm exact ordering-code availability, power and assembly land-pattern acceptance. Analog transfer still needs physical calibration.'
    elif ref.startswith('R') and value=='0R':
        mpn='CRCW06030000Z0EA';origin='Proposed same-value selection';decision='CONDITIONAL';missing='Verify current rating and exact ordering code with supplier; never populate R50/R51.'
    elif ref in ['R19','R20']:
        mpn='WSL0805R1500FEA';origin='Proposed same-value selection';decision='CONDITIONAL';missing='Vishay 0.15ohm, 1%, 0805, 0.125W. Confirm impulse/reference charging current and land pattern; reference settling remains typical-only.'
    elif ref.startswith('U') or ref=='Y1':
        mpn=value;origin='Existing native design';decision='CONDITIONAL'
        missing='Preserve specified grade/package; authorized supply, MSL/reflow, lifecycle and device/package drawing acceptance required.'
        if ref=='U13':missing+=' Require silicon Revision C (or explicitly vendor-approved later equivalent); 3.0..3.6V VREGIN, VCCD is INPUT in this mode, VCCIO 2.97..3.63V. EEPROM FIFO/drive/slew/PWRSAV qualification required.'
        if ref=='U11':missing+=' Industrial -7 BG256 grade must match delivered constraints; obtain vendor power/PVT timing analysis.'
    elif ref=='Q1':
        mpn='AO4407A';origin='Existing native design';missing='No guaranteed RDS(on) at actual ~-5V VGS. Obtain hot bound <=50mohm at operating VGS, or approve/review alternative; no substitution made.'
    elif ref in ['L1','L2','L3']:
        mpn='XAL5030-222MEC';origin='Proposed same-value selection';decision='CONDITIONAL';missing='Coilcraft 2.2uH +/-20%, DCR max14.5mohm at25C; Isat9.2A is typical30% drop, not guaranteed. Confirm current/thermal derating and full recommended PCB land pattern.'
    elif ref in ['FB1','FB2']:
        mpn='BLM31PG121SH1L';origin='Proposed same-value selection';decision='CONDITIONAL';missing='Murata 120ohm@100MHz,1206; DCR max20mohm initial/40mohm after specified stress,3.5A at85C/2A at125C. Confirm hot DCR/current curve, bias impedance and supplier status.'
    elif ref.startswith('FB'):
        mpn='MPZ2012S601AT000';origin='Proposed same-value selection';decision='CONDITIONAL';missing='TDK production part,600ohm@100MHz,0805,2A,100mohm max DCR. Confirm temperature/current derating, EMI and FTDI PLL/PHY voltage at load. FB6 is USB VBUS sensing branch, not analog supply.'
    elif ref=='F1':
        mpn='0466003.NRHF';origin='Proposed same-value selection';decision='CONDITIONAL';missing='Littelfuse466 3A1206 single-use fuse,not PTC. Cold20mohm is nominal, not maximum. Require <=50mohm hot acceptance, startup I2t and fault coordination with source/copper.'
    elif ref.startswith('C') and value=='27p':
        mpn='C0603C270J5GACTU';origin='Proposed same-value selection';decision='CONDITIONAL';missing='KEMET/Yageo manufacturer specsheet confirms27pF50V C0G +/-5%,0603. Approve land pattern/packaging and analog or crystal-load tolerance.'
    elif ref.startswith('C') and value=='1u':
        mpn='C1608X7R1C105K080AC';origin='Proposed same-value selection';decision='CONDITIONAL';missing='TDK production part1uF16V X7R +/-10%,0603,0.8mm nominal height. Confirm effective C at use voltage/temp/age and regulator/reference decoupling requirements.'
    elif ref.startswith('C') and value=='100n':
        mpn='C0603C104K5RACTU';origin='Proposed same-value selection';decision='CONDITIONAL';missing='KEMET/Yageo manufacturer specsheet confirms100nF50V X7R +/-10%,0603. Qualify effective capacitance, aging and land pattern; procure exact approved packaging alias.'
    elif ref.startswith('C') and value=='10u':
        mpn='CL31A106KAHNNNE';origin='Proposed same-value selection';decision='CONDITIONAL';missing='Samsung10uF25V X5R +/-10%,1206. Need vendor DC-bias/temperature/aging approval; C28/C29 effective reference capacitance/settle require TI validation.'
    elif ref.startswith('C') and value=='22u':
        mpn='CL32B226KAJNNNE';origin='Proposed same-value selection';decision='CONDITIONAL';missing='Samsung22uF25V X7R +/-10%,1210. Require effective11..26.4uF minimum/maximum acceptance across bias/temp/age for local filter plus evaluate aggregate load capacitance. Distributor backorder seen; alternate needs approval-sheet review.'
    elif ref.startswith('C') and value=='4.7u':
        mpn='C0805C475K4RACTU';origin='Proposed same-value selection';decision='CONDITIONAL';missing='KEMET4.7uF16V X7R +/-10%,0805. Manufacturer specsheet available; qualify effective capacitance at FTDI1.8V and regulator output requirements.'
    elif ref.startswith('C'):
        missing='Select exact manufacturer part at saved value/package: small analog pF and SS3.3nF use C0G; decouplers X7R/X5R. >=16V on +5VA/+5VSYS, no Y5V/Z5U. Effective C, ESR, aging, height and availability must be approved.'
    elif ref in ['D1','D2','D3','D4']:
        mpn='1PS76SB70';origin='Existing native design';decision='CONDITIONAL';missing='Exact Nexperia ordering suffix/lifecycle, SOD323 pin polarity, clamp leakage/capacitance and fault-current qualification required; do not substitute arbitrary Schottky.'
    elif ref in ['D5','D6']:
        origin='Incomplete native ordering code';missing='PGB1010603 is a family designation. Confirm exact suffix,0603 low-capacitance USB ESD device and pulse/clamp performance.'
    elif ref in ['J1','J2']:
        mpn='B6252HB-NPP3G-50';origin='Footprint-defined selection';decision='CONDITIONAL';missing='Amphenol50ohm BNC; verify current mechanical drawing/lead and mounting-hole fit.'
    elif ref=='J5':
        origin='Footprint-defined selection';mpn='2411 02';decision='CONDITIONAL';missing='Lumberg USB-B, confirm exact orderable code, PCB pin/polarity, shell mounting holes and chassis clearance.'
    elif ref=='Y2':
        mpn='ECS-120-18-4X-CKM';origin='Proposed candidate, not qualified';decision='CONDITIONAL';missing='12MHz18pF through-hole HC49/US candidate. Confirm drawing/lead pitch,height, ESR/drive vs FTDI oscillator requirements;27pF pair gives13.5pF+stray load, not guaranteed18pF.'
    rows.append(dict(Reference=ref,NativeValue=value,Footprint=f['footprint'],Side=f['side'],Populate='NO' if origin in ['DNP','Not assembled'] else 'YES',ManufacturerPartNumber=mpn,SelectionOrigin=origin,Disposition=decision,QualificationRemaining=missing))
savecsv(ROOT/'closure/procurement/ASSEMBLY_QUALIFICATION.csv',rows)
summary=dict(rows=len(rows),populated=sum(r['Populate']=='YES' for r in rows),dispositions=dict(collections.Counter(r['Disposition'] for r in rows)),
            note='Review BOM, not order authorization. Conditional/candidate ordering codes must be confirmed. Native hardware values remain authoritative; no Q1 substitute adopted.',open_references=[r['Reference'] for r in rows if r['Disposition']=='BLOCKED'])
(ROOT/'closure/reports/procurement_status.json').write_text(json.dumps(summary,indent=2)+'\n')
analysis=json.loads((ROOT/'signoff/reports/static_path_analysis.json').read_text())
savecsv(ROOT/'closure/reports/external_endpoint_handoff.csv',analysis['external_paths'])
cdc=[]
for group in analysis['cdc_groups']:
    for bit in group['bits']:cdc.append(dict(**bit,bus_skew_bound_ns=group['bus_skew_bound_ns'],source_period_ns=group['source_period_ns'],destination_period_ns=group['destination_period_ns']))
savecsv(ROOT/'closure/reports/cdc_physical_handoff.csv',cdc)
savecsv(ROOT/'closure/reports/external_delay_handoff.csv',json.loads((ROOT/'signoff/reports/external_delay_requirements.json').read_text())['requirements'])
print('PASS: assembly inventory',summary['rows'],'native refs;',len(analysis['external_paths']),'external endpoints;',len(cdc),'Gray crossings exported without changing constraints')
print('Procurement',summary)
