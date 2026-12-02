Data for docs/figures/make_landing_figure.m (the figure on the landing page).

All files are measurements of the CAFMEH loudspeaker project
(https://github.com/mbrennwa/cafmeh), made with MATAA:

impulse_response.tmd   DSP/stage1_results/HF_AVG_FARFIELD.tmd
                       (tweeter, averaged far-field impulse response)
spl_<angle>deg.tmd     PROTOTYPE-2/measurements/polars/horizontal_DFM2535_ports_and_midwoofers/CAFMEH_SPL_*.tmd
                       (impulse responses in Pa at 100 cm, horizontal angle 10 ... 90 degrees,
                       0.1414 V rms test signal; the angle is in the second header line).
                       The 0 degree response is mataa_tools/demo_data/CAFMEH_SPL_0deg_100cm.tmd,
                       loaded with mataa_IR_demo ('CAFMEH').
impedance.frd          PROTOTYPE-1/measurements/CAFMEH_IMPEDANCE_20250915T180314.frd
                       (reduced to 500 log-spaced points)
