Data for docs/figures/make_landing_figure.m (the figure on the landing page).

All files are measurements of the CAFMEH loudspeaker project
(https://github.com/mbrennwa/cafmeh), made with MATAA:

impulse_response.tmd   DSP/stage1_results/HF_AVG_FARFIELD.tmd
                       (tweeter, averaged far-field impulse response; average of five outdoor
                       far-field measurements (PROTOTYPE-3/measurements/outdoors_farfield, HF_horizontal and
                       HF_vertical), each made with a 1 V rms test signal, see their header lines).
                       The data are in Pa for 1 V rms, i.e. in Pa/V.
polars.mat             PROTOTYPE-5/polars/data/CAFMEH_P5_20261214T123625_HOR.mat
                       (tweeter SCAN6640 with long throat, LF ports closed; polar measurement at
                       0.5 m, horizontal angle -90 ... +90 degrees in 2 degree steps, 1 V rms test
                       signal, so the data are in Pa/V). Reduced to the samples from 0 to 10 ms
                       (the gate used for the figure ends about 4.5 ms after t = 0): t (s, column),
                       h (Pa/V, one column per angle), angles (deg), setup (the scalar and text
                       fields of the original setup, without test signal and calibration).
                       Processed as in PROTOTYPE-5/polars/plot_polars.m.
impedance.frd          PROTOTYPE-1/measurements/CAFMEH_IMPEDANCE_20250915T180314.frd
                       (reduced to 500 log-spaced points)
