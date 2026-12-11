from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
OUTPUT = ROOT / "hardware" / "ltspice"

OUTPUT.mkdir(parents=True, exist_ok=True)

circuit = """
* SignalForge Analog Front End
* Revision B - Behavioral amplifier model

VCC v5 0 5
VREF ref25 0 2.5
VIN in 0 DC 0 AC 1

* Precision bias generation

RB1 ref25 bias_raw 6k
RB2 bias_raw 0 10k
CBIAS bias_raw 0 100n

XBIAS bias_raw bias v5 bias OPAMP_MODEL

* Input attenuation and protection

RIN1 in atten_mid 20k
RIN2 atten_mid atten 20k
RBIAS atten bias 10k

DLOW 0 atten DCLAMP
DHIGH atten v5 DCLAMP

.model DCLAMP D(
+ IS=2n
+ N=1.1
+ RS=10
+ CJO=2p
+ BV=70
+ )

* Input buffer

XBUF atten buffered v5 buffered OPAMP_MODEL

* Sallen-Key Butterworth Stage 1

R11 buffered n11 10k
R12 n11 n12 10k

C11A n11 stage1 150p
C11B n11 stage1 22p

C12A n12 0 120p
C12B n12 0 27p

XAMP1 n12 stage1 v5 stage1 OPAMP_MODEL

* Sallen-Key Butterworth Stage 2

R21 stage1 n21 10k
R22 n21 n22 10k

C21A n21 stage2 390p
C21B n21 stage2 27p

C22A n22 0 56p
C22B n22 0 4.7p

XAMP2 n22 stage2 v5 stage2 OPAMP_MODEL

* ADC input interface

RISO stage2 adc_in 33
CFILT adc_in 0 330p

* Preliminary ADC input capacitance

CADC adc_in 0 40p

* Behavioral op-amp approximation
* DC gain: 100 dB
* GBW: 20 MHz
* Slew rate: approximately 10 V/us

.subckt OPAMP_MODEL p m vdd out

RINPUT p m 1T
CINPUT p 0 5p

BGM 0 pole I=limit(0.1*V(p,m),-7.958m,7.958m)

RPOLE pole 0 1Meg
CPOLE pole 0 795.8p

BOUT drive 0 V=limit(V(pole),0.05,V(vdd)-0.05)

ROUT drive out 10

.ends OPAMP_MODEL
"""

simulations = {
    "afe_frequency.cir": """
.ac dec 200 10 10Meg

.meas AC gain_low FIND mag(V(adc_in)) AT=1k
.meas AC gain_100k FIND mag(V(adc_in)) AT=100k
.meas AC gain_500k FIND mag(V(adc_in)) AT=500k

.meas AC cutoff_gain PARAM 20*log10(gain_100k/gain_low)
.meas AC nyquist_gain PARAM 20*log10(gain_500k/gain_low)

.end
""",

    "afe_dc_sweep.cir": """
.dc VIN -5 5 0.05

.meas DC adc_min FIND V(adc_in) AT=-5
.meas DC adc_zero FIND V(adc_in) AT=0
.meas DC adc_max FIND V(adc_in) AT=5

.meas DC actual_gain PARAM (adc_max-adc_min)/10

.end
""",

    "afe_transient.cir": """
.tran 0 500u 100u 20n

.meas TRAN adc_min MIN V(adc_in) FROM=200u TO=500u
.meas TRAN adc_max MAX V(adc_in) FROM=200u TO=500u
.meas TRAN adc_average AVG V(adc_in) FROM=200u TO=500u
.meas TRAN adc_vpp PP V(adc_in) FROM=200u TO=500u

.end
"""
}

for filename, analysis in simulations.items():

    model = circuit

    if filename == "afe_transient.cir":
        model = model.replace(
            "VIN in 0 DC 0 AC 1",
            "VIN in 0 SINE(0 5 10k)"
        )

    path = OUTPUT / filename

    path.write_text(
        model.lstrip() + analysis
    )

    print(f"Created: {path.name}")

print("ALL REVISION B SIMULATION FILES GENERATED")