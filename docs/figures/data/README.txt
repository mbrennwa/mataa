Data for docs/figures/make_landing_figure.m (the figure on the landing page).

All files are measurements of the CAFMEH loudspeaker project
(https://github.com/mbrennwa/cafmeh), made with MATAA:

impulse_response.tmd   DSP/stage1_results/HF_AVG_FARFIELD.tmd
                       (tweeter, averaged far-field impulse response; average of five outdoor
                       far-field measurements (PROTOTYPE-3/measurements/outdoors_farfield, HF_horizontal and
                       HF_vertical), each made with a 1 V rms test signal, see their header lines).
                       The data are in Pa for 1 V rms, i.e. in Pa/V.
spl_<angle>deg.tmd     PROTOTYPE-2/measurements/polars/horizontal_DFM2535_ports_and_midwoofers/CAFMEH_SPL_*.tmd
                       (impulse responses in Pa at 100 cm, horizontal angle 0 ... 90 degrees,
                       0.1414 V rms test signal; the angle is in the second header line).
                       spl_0deg.tmd is a copy of mataa_tools/demo_data/CAFMEH_SPL_0deg_100cm.tmd
                       (mataa_IR_demo ('CAFMEH'), which divides the data by the drive level).
impedance.frd          PROTOTYPE-1/measurements/CAFMEH_IMPEDANCE_20250915T180314.frd
                       (reduced to 500 log-spaced points)
