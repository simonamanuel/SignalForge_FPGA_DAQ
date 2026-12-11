"""Conditional procurement/rail calculations. No physical performance is implied."""
from pathlib import Path
from itertools import product
import json, math, xml.etree.ElementTree as ET
ROOT=Path(__file__).resolve().parents[2]
def divider(rt,rb,error,leak=100e-9):
    return [.7816*(1+rt*(1-error)/(rb*(1+error)))-leak*rt*(1+error),
            .8224*(1+rt*(1+error)/(rb*(1-error)))+leak*rt*(1+error)]
def main():
    tree=ET.parse(ROOT/'integration/reports/schematic.xml').getroot()
    values={c.get('ref'):c.findtext('value') for c in tree.findall('components/comp')}
    pins={}
    for net in tree.findall('nets/net'):
        for node in net.findall('node'):pins[(node.get('ref'),node.get('pin'))]=net.get('name')
    assert [values[x] for x in ['R1','R2','R3','R17','R18']]==['20k','20k','10k','6k','10k']
    assert pins['R1','1']==pins['R2','2']
    assert pins['R2','1']==pins['R3','1']==pins['U1','3']
    assert pins['R3','2']==pins['U6','1']=='VBIAS'
    rails=[]
    for ref,rt,rb,allowed,negative,positive in [('U8',100000,32000,[3.135,3.465],.040,.030),('U9',255000,120000,[2.375,2.625],.025,.015),('U10',75000,200000,[1.045,1.155],.015,.010)]:
        old=divider(rt,rb,.01);tight=divider(rt,rb,.003)
        # Independent enumeration of tolerance/leakage/FB corners validates interval safety.
        corners=[fb*(1+rt*(1+et)/(rb*(1+eb)))+il*rt*(1+et) for fb,et,eb,il in product([.7816,.8224],[-.003,.003],[-.003,.003],[-1e-7,1e-7])]
        assert tight[0]<=min(corners)+1e-12 and tight[1]>=max(corners)-1e-12
        delivered=[tight[0]-negative,tight[1]+positive]
        assert allowed[0]<delivered[0]<delivered[1]<allowed[1]
        rails.append(dict(regulator=ref,rt_ohm=rt,rb_ohm=rb,allowed_v=allowed,
            corrected_1pct_with_fb_leakage_v=old,qualified_0p3pct_with_fb_leakage_v=tight,
            extra_negative_budget_v=negative,extra_positive_budget_v=positive,
            conditional_load_pin_v=delivered,
            reserve_low_v=delivered[0]-allowed[0],reserve_high_v=allowed[1]-delivered[1],
            status='CONDITIONAL: extra budgets include ALL line/load regulation, additional ripple/transients, copper/bead/return drops and thermal effects; budgets are acceptance requirements, not measured/specified maxima.'))
    # External source/loss contract; resistances are explicit acceptance requirements.
    source=[5.35,5.45];i_total=.6;i_analog=.1
    common_copper=.310;fuse=.050;fet=.050;analog_copper=.180;bead=.040;ground=.020;dynamic=.020
    loss=i_total*(common_copper+fuse+fet)+i_analog*(analog_copper+bead)+ground+dynamic
    avdd=[source[0]-loss,source[1]+dynamic]
    assert avdd[0]>=5 and avdd[1]<=5.5
    ref25=[2.495,2.505];bias=2.5*10000/16000;gain=10000/50000;zero=.8*bias
    code=lambda vin:(gain*vin+zero)/5*4096
    assert math.isclose(code(0),1024) and math.isclose(code(6.25),2048)
    # KCL solution is independent of the simplified affine formula.
    for vin in [-5,0,5]:
        node=(vin/40000+bias/10000)/(1/40000+1/10000)
        assert abs(node-(gain*vin+zero))<1e-12
    out=dict(disposition='CONDITIONAL',
        regulator_model='TI FB initial accuracy 0.7816..0.8224 V plus conservative +/-100nA FB current times Rtop. Initial accuracy excludes line/load. No claim of a complete converter tolerance specification.',
        proposed_feedback_total_error=.003,
        feedback_error_budget=dict(initial=.001,tcr_per_K=.000010,max_delta_K=45,load_life_8000h=.001,solder=.0002,additional_ohm_term=.02,
            worst_total_at_32k=.001+.000010*45+.001+.0002+.02/32000,
            restriction='TNPW 0.1%, <=10ppm/K; film 0..70C; general-operation load and dry controlled environment; 8000h assessed life. These are a qualification allocation, not simultaneous-stress/lifetime certification. Supplier confirmation required.'),
        rails=rails,
        adc_source_contract=dict(at='J3 terminals, including cable/source tolerance, ripple and hot-plug overshoot',voltage_v=source,total_current_max_A=i_total,analog_current_max_A=i_analog,
            resistance_acceptance_ohm=dict(common_copper=common_copper,F1_hot=fuse,Q1_hot_at_actual_VGS=fet,analog_copper=analog_copper,FB1_hot_after_stress=bead),
            ground_return_max_V=ground,additional_analog_dynamic_max_V=dynamic,maximum_drop_for_lower_bound_v=loss,calculated_u7_avdd_v=avdd,
            lower_headroom_over_2ref25_max_v=avdd[0]-2*ref25[1],upper_margin_to_5p5_v=5.5-avdd[1],
            status='NOT a qualified complete-board operating specification: Q1/F1 hot maxima and copper/return/current limits must be substantiated; no ECP5 workload/power or PDN signoff exists. No source selected or ordered.'),
        adc_reference=dict(at_25C_v=ref25,twice_ref_max25_v=2*ref25[1],temperature_drift_ppm_per_C_typ=10,
            note='Typical drift and 8ms typical settling are not guaranteed maxima. 16ms implemented hold retained; full-temperature absolute reference limit/settle requires TI confirmation or characterized acceptance.'),
        analog_transfer=dict(vbias_nominal_v=bias,connected_low_impedance_source_gain=gain,grounded_bnc_adc_v=zero,grounded_bnc_nominal_code=code(0),open_bnc_nominal_code=bias/5*4096,
            input_minus5_plus5_codes=[code(-5),code(5)],default_trigger_code=2048,default_trigger_input_equivalent_v=6.25,
            recommended_nominal_zero_trigger_code=1024,trigger_units='Raw 12-bit ADC codes; user can supply --trigger-level 1024 with existing host.',
            host_dsp_convention='2048 subtraction is binary-midscale digital centering, not calibrated BNC zero. Preserve this tested packet/DSP convention. Exported counts are uncalibrated; two-point per-channel physical calibration is required.',
            model_limits='DC, ideal unity buffers and low-impedance BNC source, no clamps active, nominal reference/dividers. Source impedance, input loading, op-amp offset, reference tolerance and resistor error require calibration.'),
        tests=dict(corner_combinations=16*3,netlist_topology_assertions='PASS',rail_interval_containment='PASS',rail_budget_arithmetic='PASS',affine_transfer_vs_KCL='PASS',adc_contract_arithmetic='PASS'))
    (ROOT/'closure/reports/operating_envelope.json').write_text(json.dumps(out,indent=2)+'\n')
    print('PASS: 48 regulator corners, netlist-linked ADC bias/attenuator, rail budgets and conditional source arithmetic')
    for r in rails:print(r['regulator'],'DC',r['qualified_0p3pct_with_fb_leakage_v'],'load-pin conditional',r['conditional_load_pin_v'])
    print('ADC U7 conditional',avdd,'V; BNC grounded code',code(0),'open code',bias/5*4096)
if __name__=='__main__':main()
