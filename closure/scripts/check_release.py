"""Validate matching historical evidence and new report scope, without rerunning tests."""
from pathlib import Path
import json,hashlib
ROOT=Path(__file__).resolve().parents[2]
sha=lambda p:hashlib.sha256(p.read_bytes()).hexdigest()
def verify(base,files):
    for name,digest in files.items():
        assert (base/name).is_file(),name
        assert sha(base/name)==digest,('Hash mismatch',name)
def check():
    original_manifest=ROOT/'release_manifest.json'
    assert sha(original_manifest)=='1ae58bb24cd3f02fc596e2e8963bb1d9cac3bf8320933a74c8715fc5a039c793'
    original=json.loads(original_manifest.read_text());verify(ROOT,original['files'])
    assert len(original['files'])==361
    source=json.loads((ROOT/'integration/reports/source_manifest.json').read_text())
    assert hashlib.sha256(json.dumps(source['files'],sort_keys=True).encode()).hexdigest()==source['sha256']
    verify(ROOT,source['files'])
    implementation=json.loads((ROOT/'integration/reports/implementation_manifest.json').read_text())
    assert implementation['source_sha256']==source['sha256']
    assert implementation['files']==source['files']
    verify(ROOT/'integration/reports',implementation['outputs'])
    analysis=json.loads((ROOT/'signoff/reports/analysis_manifest.json').read_text())
    assert analysis['implementation_source_sha256']==source['sha256'];verify(ROOT,analysis['inputs'])
    targets=json.loads((ROOT/'signoff/reports/targeted_results.json').read_text())
    assert len(targets)==15 and all(r['passed'] and r['source_sha256']==source['sha256'] for r in targets.values())
    inherited=json.loads((ROOT/'signoff/reports/inherited_evidence.json').read_text())
    # The preserved full-release map binds the inherited evidence and its dependencies too.
    formal=json.loads((ROOT/'signoff/reports/formal/result.json').read_text())
    assert formal['returncode']==0 and formal['coverage_returncode']==0
    assert sha(ROOT/'integration/rtl/async_fifo.v')==formal['input_rtl_sha256']
    inventory=json.loads((ROOT/'closure/reports/manufacturing_inventory.json').read_text())
    assert inventory['pcb_sha256']==sha(ROOT/'hardware/SignalForge/SignalForge.kicad_pcb')
    assert inventory['footprints']==224 and inventory['routing_objects']==2028
    assert all(not p['mismatches'] for p in inventory['placement'])
    export=json.loads((ROOT/'closure/reports/export_consistency.json').read_text())
    assert all(t['missing_segments']==t['extra_segments']==0 for t in export['track_comparison'])
    assert sum(t['native_segments'] for t in export['track_comparison'])==1732
    assert all(d['missing_holes']==d['extra_holes']==0 for d in export['drill_comparison'])
    assert export['bga_mask']['checked_flashes']==256
    electrical=json.loads((ROOT/'closure/reports/operating_envelope.json').read_text())
    assert electrical['tests']['corner_combinations']==48
    assert electrical['analog_transfer']['grounded_bnc_nominal_code']==1024
    assert electrical['adc_source_contract']['calculated_u7_avdd_v']==[5.042,5.47]
    assert all('resistance_ohm' in p for p in json.loads((ROOT/'closure/reports/power_copper_paths.json').read_text())['paths'])
    bom=json.loads((ROOT/'closure/reports/procurement_status.json').read_text());assert bom['rows']==224
    assert bom['dispositions']=={'BLOCKED':31,'CONDITIONAL':178,'PASS':15}
    drc=json.loads((ROOT/'hardware/SignalForge/verification/SignalForge_Final_DRC.json').read_text())
    # Native KiCad JSON may wrap result lists; identify and assert the actual lists.
    def lists(value):
        if isinstance(value,dict):
            for k,v in value.items():
                if k in ['violations','unconnected_items','schematic_parity']:
                    assert v==[],(k,v)
                yield from lists(v)
        elif isinstance(value,list):
            for v in value:yield from lists(v)
    list(lists(drc))
    out=dict(status='PASS',manufacturing_release='BLOCKED',original_release_files_verified=361,original_manifest_itself_verified=True,total_original_files_preserved=362,
        implementation_input_files_verified=len(source['files']),implementation_source_sha256=source['sha256'],implementation_outputs_verified=len(implementation['outputs']),analysis_dependencies_verified=len(analysis['inputs']),
        hardware_files_unchanged=len(inherited['unchanged_hardware']),targeted_historical_stages_retained=15,
        test_policy='No historical simulation, host suite, synthesis/PnR, formal or native DRC rerun; exact dependency evidence reused.',
        new_checks='Native read-only inventory/copper estimate; saved track/drill/placement/BGA mask comparison; 48 calculation corners plus source/KCL checks; BOM/timing/CDC handoff and hash/package validation.',
        pcb_sha256=inventory['pcb_sha256'])
    return out
if __name__=='__main__':
    result=check()
    (ROOT/'closure/reports/release_integrity.json').write_text(json.dumps(result,indent=2)+'\n')
    print(json.dumps(result,indent=2))
