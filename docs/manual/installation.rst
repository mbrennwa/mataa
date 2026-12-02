.. _installation-and-setup:

Installation and Setup
======================

.. note::

   This page is being revised (see `issue #28
   <https://github.com/mbrennwa/mataa/issues/28>`_). Parts of it, such as the
   notes on TestTone and the hardware set-up, still reflect an older version
   of MATAA.

MATAA is a collection of functions for GNU Octave. Installing it therefore means installing Octave, getting the MATAA files, and telling Octave where to find them. To use the sound card for measurements you also need PlayRec (or the TestTone programs), see :ref:`software-interfaces`.

Installing MATAA and Octave may be difficult for those who are not experienced computer buffs. If you need help, ask a wizard. If you don't have a wizard at hand, open an issue at https://github.com/mbrennwa/mataa/issues.

.. _installing-matlab-octave:

Octave
------

MATAA runs under `GNU Octave <https://octave.org>`_, which is free software. It is developed and tested on Linux with a current version of Octave (at the time of writing, Octave 11.3 on Debian). MATAA was originally written for both Octave and MATLAB, and much of the code is plain MATLAB-compatible code, but only Octave is tested.

Install Octave as described on the Octave web site or with the package manager of your system. On Debian and Ubuntu::

   sudo apt install octave

I recommend to keep all your Octave code and packages in one directory (which may of course contain several subdirectories). For example, use ``~/Octave/``. This greatly helps Octave to find your files.

.. _octave-packages:

Octave packages
---------------

Most of MATAA works with Octave alone. A few functions need additional Octave packages:

- **signal**: provides ``xcorr``, which is used by ``mataa_measure_multitone`` and when measured signals are aligned with the stimulus. MATAA loads the package itself when it needs it (``pkg load signal``), but the package must be installed.

- **instrument-control**: needed to control a ComXim turntable over its USB serial interface (see :mat:func:`mataa_turntable_open`).

On Debian and Ubuntu, install them with::

   sudo apt install octave-signal octave-instrument-control

On other systems, use Octave's package manager, for example ``pkg install -forge signal``.

.. _installing-mataa:

Getting MATAA
-------------

MATAA is hosted on GitHub: https://github.com/mbrennwa/mataa. There are two ways to get it:

- Use git (recommended, because it makes updating easy)::

     git clone https://github.com/mbrennwa/mataa.git

  To update to the current version later, run ``git pull`` inside the ``mataa`` directory.

- Download a package file from GitHub (use the green *Code* button and choose *Download ZIP*) and expand it. If you later need to update, download the current package file, expand it and replace your previous version with the new one.

You should now have a directory ``mataa`` containing several sub-directories. For the purpose of this documentation, it is assumed that ``mataa`` is installed in ``~/Octave/``. The main parts of ``mataa`` are:

- ``~/Octave/mataa/mataa_tools/``: the MATAA 'tools', i.e. the functions that do the work (see the :doc:`function reference </reference/index>`).

- ``~/Octave/mataa/mataa_scripts/``: scripts for typical measurements and analyses, and the self-test.

- ``~/Octave/mataa/calibration/``: calibration files for sound cards, microphones and other hardware (see :ref:`data-calibration`).

- ``~/Octave/mataa/tests/``: test scripts.

- ``~/Octave/mataa/TestTone/``: the TestTone and TestDevices programs (binaries for several platforms, and the source code if you want to compile for other platforms).

- ``~/Octave/mataa/test_signals/``: a cache for test signals that MATAA generates and re-uses (you can safely delete the files in there).

- ``~/Octave/mataa/documentation/``: further documents (for example the user guide of the ComXim turntable).

- ``~/.mataa_settings.mat``: this file stores the settings ('preferences') of MATAA, for example the audio I/O method and the audio devices. Don't worry if this file is missing: MATAA will create it for you. (On Windows, it is in the first entry of the search path instead of your home directory.)

In addition to these files and paths, you might consider to create an additional path to keep your custom MATAA scripts. I highly recommend to keep this path outside the main MATAA path. Otherwise it will be difficult to upgrade to a newer version of MATAA and you increase the risk of accidentally losing your custom files during the upgrade process. For instance, I keep my custom MATAA scripts in ``~/Octave/mataa_user_scripts/``.

.. _octave-path:

Telling Octave where MATAA is
-----------------------------

Octave will not find the MATAA files by itself. To tell Octave where they are, use ``addpath``. To automate this, put the commands into the startup file of Octave, ``~/.octaverc`` (note the dot in the file name). For example, assume you have installed MATAA to ``~/Octave/mataa/``. Add the following lines to the end of this file:

::

   addpath ("~/Octave/mataa/mataa_tools");
   addpath ("~/Octave/mataa/mataa_scripts");
   addpath ("~/Octave/mataa/calibration");

If you created a directory ``~/Octave/mataa_user_scripts/`` to store your custom MATAA stuff, you may add the following line to let Octave know about this:

::

   addpath ("~/Octave/mataa_user_scripts");

Also, it is not recommended to install the MATAA files (or any of your personal Octave files) to the path where the Octave program is installed. Once you update your Octave software to a later version, the previous program files may be deleted, and hence your MATAA (or other personal Octave files) will be deleted, too.

.. _measurement-setup:

The Building Blocks of the Measurement Setup
--------------------------------------------

The basic procedure followed during a MATAA measurement is that MATAA feeds a test signal to the soundcard, which is connected to the DUT. The response of the DUT to this test signal is recorded by the soundcard. The response signal is then loaded back into MATAA for further analysis.

.. figure:: figures/measurement_setup.png

The figure above shows the measurement setup, which consists of several building blocks. Depending on the type of measurement and setup, some (or most) of these building blocks are obsolete. In the figure above, the test signal travels through the following blocks:

- The audio output of the soundcard. The the sound hardware is usually set up via the operating system. The output level of the soundcard should be set as high as possible to maximise the signal/noise ratio (SNR). Apart from thatz, the quality of the test signal will depend on the quality of the soundcard (e.g. the D/A converter). Today, most soundcards support sampling rates of 44.1 kHz and bit depths of 16 bits (CD quality), which is fine for many types of measurements. Many soundcards allow sampling rates of 96 kHz or even 192 kHz and sampling depths of 24 bits, therefore providing more headroom with respect to SNR and the upper frequency limit. In some applications (e.g. for low-frequency analyses utilising long test signals), however, low sampling rates are preferable to minimise memory and computing time. Most soundcards allow sampling frequencies as low as 8 kHz. Another aspect of the souncard output is the output impedance and output power. The output impedance should be much lower than the input impedance of the next stage. While most soundcards can easily drive high-impedance headphones, the output impedance may be too high and the output power too low to directly drive a loudspeaker or other low-impedance DUT.

- A buffer or amplifier (A in the figure above). Depending on the DUT, you will need a buffer or amplifier to match the impedance and power loevel to the DUT.

- The device under test (DUT). In principle, this can be anything accepting an electrical sound at its input. Typical MATAA applications include loudspeakers and speaker crossover filters, as well as active devices such as active filters or amplifiers.

- A sensor (B in the figure above) to convert the output signal of the DUT to an electrical signal. For instance, this sensor may be a microphone or an accelerometer (e.g. for loudspeaker testing). If the output of the DUT is electrical (e.g. in case of a filter circuit or an amplifier), the DUT’s output should be terminated by a resistor, which can be considered to act as a sensor. This resistor should have the same value as the impedance of the device that would otherwise be connected to the output of the DUT. For testing loudspeaker crossover filters, consider connecting the filter output to the speaker driver(s) rather than a resistor, because the behaviour of the filter may depend on the complex impedance of the driver(s). If the signal voltage from the sensor (or the DUT) is higher than the maximum voltage of the next stage, you will need to attenuate the signal, e.g. using a voltage divider. In some cases (e.g. to analyse high-voltage signals in tube amplifiers), I strongly recommend to add further over-voltage protection to avoid destroying anything!

- A buffer or amplifier (C in the figure above) to match the signal amplitude and impedance level of the DUT response to the input of the soundcard. If the DUT’s respons was recorded with a microphone, this will be a microphone amplifier. In many other cases, this buffer/amplifier can be omitted, provided the output impedance of the previous stage (the sensor) is much lower than the input impedance of the next stage.

-   The anti-aliasing filter (D in the figure above) removes high-frequency components from the DUT’s response signal. If the the DUT response contains signal components with frequencies higher than the Nyquist frequency (half the sampling frequency) of the sound input’s analog-to-digital (A/D) converter, these signal components will be aliased to lower frequencies during A/D conversion. This signal ‘contamination’ can be avoided (or at least constrained) by removing the signal components higher than the Nyquist frequency *before* A/D conversion. Many soundcards have a built-in anti-aliasing filter with a cut-off frequency that is automatically adjusted to the sampling rate. You can check for the presence of an anti-aliasing filter by applying sine signals with frequencies higher than the Nyquist frequency (e.g. using an analog signal generator). Then check the digitized signal for alias signals in the frequency range below the Nyquist frequency. Furhter, if the signal from the DUT is (virtually) free of frequencies higher then the Nyquist frequency, you can omit the anti-aliasing filter. Vice versa, you can omit the anti-aliasing filter, if the soundcard samples the test signal with a sampling rate of at least twice the highest frequency contained in the test signal. For instance, loudspeakers and test microphones rarely extend to frequencies higher than 40 kHz. Thus, if your soundcard allows setting the sampling rate to 80 kHz or higher (e.g. 96 kHz or 192 kHz), you can omit the anti-aliasing filter by using a sampling rate of at least 80 kHz.

- The Soundcard audio input: Here, the same applies as with the audio input, with a few exceptions. Firstly, a high input impedance is preferable so that the previous stage can easily drive the audio input. Secondly, the sensitivity of the analog-to-digital (A/D) converter should be set as high as possible (to maximise SNR), but not too high (to avoid clipping of the signal).

- Signal calibration: MATAA takes into account the sensitivity and gain of the DAC and ADC blocks, as well as the sensitivity and the potentially frequency-dependent transfer function of the signal sensor. See :ref:`Data calibration <data-calibration>`.

.. _software-interfaces:

Software interfaces for sound-card access
-----------------------------------------

The way your sound hardware (soundcard or audio interface) needs to be set up for use with MATAA will depend on the features of the sound card, on your computer platform, and on the type of measurement you want to make. Furthermore, additional devices (e.g. amplifiers, filters, microphones, etc.) may be needed for certain measurements. Hence, the hardware setup will depend on the type of measurement and the specifics of your equipment.

There are two user-selectable methods for MATAA to talk to a sound card. Both rely on `PortAudio <http://www.portaudio.com>`_ to talk to the sound card, and the quality of the measurement data (sample rate, sample depth) is the same:

- **PlayRec** (the default): a Matlab and Octave utility (MEX file) that provides fast exchange of audio data with MATAA. PlayRec support in MATAA has been tested on Linux (ALSA). See :ref:`using-playrec`.

- **TestTone and TestDevices**: stand-alone programs that are part of the MATAA package. They exchange the data with MATAA through ASCII files, which is slow, but works reliably on many different platforms. See :ref:`using-testtone`.

The method is selected with the following settings:

::

   mataa_settings ('audio_IO_method','PlayRec')
   mataa_settings ('audio_IO_method','TestTone')

.. _using-playrec:

Using MATAA with PlayRec
------------------------

PlayRec has to be compiled for your version of Octave before MATAA can use it. The following is a summary for Linux with ALSA. The complete, current instructions are in the file ``COMPILE_AND_INSTALL_ON_LINUX.txt`` of the PlayRec repository.

1. Get PlayRec from https://github.com/mbrennwa/playrec. Use the PortAudio archive ``pa_stable_v190700_20210406.tgz`` from the repository and extract it to ``playrec/lib/portaudio/`` (the instructions warn that the newer PortAudio sources on GitHub may cause trouble).

2. Install the dependencies. On Debian and Ubuntu::

     sudo apt install octave-dev libasound2-dev

3. Start Octave, go to the ``playrec`` directory and run the compile script. It asks a few questions about the build options (see the instructions for what to answer)::

     >> compile_playrec_octave_linux_mataa

4. Check that PlayRec works::

     >> playrec('about')

5. Make sure that PlayRec is on the search path of Octave, for example by adding the following to your ``~/.octaverc`` file:

   ::

      addpath ("~/Octave/playrec");

You also need to tell MATAA which audio devices should be used for audio output and input. :mat:func:`mataa_audio_playrec_list_devices` lists the devices that are available to PlayRec. Then use (part of) the device name:

::

   mataa_settings('audio_PlayRec_OutputDeviceName','RTX6001')
   mataa_settings('audio_PlayRec_InputDeviceName','RTX6001')

**PulseAudio.** If you are running MATAA on a Linux system that has PulseAudio, PulseAudio may interfere with PlayRec, which needs direct ALSA access to the audio hardware. To prevent this, run Octave using ``pasuspender``. This disables PulseAudio while Octave is running:

::

   pasuspender octave

.. _using-testtone:

Using MATAA with TestTone and TestDevices
-----------------------------------------

The TestTone and TestDevices programs are part of the MATAA package, see :ref:`Installing MATAA <installing-mataa>`. The TestTone program is used for output and input of audio data via the sound card. The TestDevices program is used to obtain information about the sound card. If your computer has more than one device for sound input or output, MATAA uses the default device set for your computer. The TestTone and TestDevices programs were developed specifically for MATAA. The data exchange between MATAA and TestTone or TestDevices is handled by writing / reading data to / from ASCII files. This form of data exchange is slow, but works very reliably on all kinds of different platforms.

A few notes:

- The TestTone and TestDevices programs will always use the audio devices configured as default devices in the operting system.

- The Windows versions of TestTone and TestDevices only work with ASIO drivers (WMME and DirectSound are not supported). If your soundcard did not come with an ASIO driver, check out ASIO4ALL (http://www.asio4all.com). The Windows binaries were compiled by Shu Sang (sangshu@hotmail.com) – thank you Shu! Please note that Shu used Microsoft Visual Studio to compile TestTone and TestDevices. Therefore, if you experience problems with sound input or output, you may need to install the Microsoft Visual C++ 2005 SP1 Redistributable Package (x86) to make TestTone and TestDevices work properly. You can download the package here: http://www.microsoft.com/downloads/details.aspx?familyid=200B2FD9-AE1A-4A14-984D-389C36F85647&displaylang=en (thanks to Gabe for this hint!).

- The Mac OS X versions of TestTone and TestDevices rely on CoreAudio, Apples application programming interface for sound on Mac OS X. CoreAudio provides automatic sample-rate conversion. It is therefore possible to use sample rates with MATAA that are not directly supported by the hardware.

- The Linux versions of TestTone and TestDevices are available for Linux running on Intel and PowerPC machines. If you need to compile your own binaries using the source code included in the MATAA distribution, see :ref:`Compiling TestTone and TestDevices on Linux <compiling-testtone-and-testdevices-on-linux>`.

Configuration on Mac OS X
~~~~~~~~~~~~~~~~~~~~~~~~~

.. figure:: figures/mac_os_x_audio_settings.png

To set up the audio hardware in Mac OS X, choose ‘System Preferences’ in the Apple menu. Then, click on ‘Sound’, and follow the instructions in the figure below.

Linux
~~~~~

On Linux, I strongly recommend using ALSA (the Advanced Linux Sound Architecture). Choosing the right sound architecure and sound devices as the default devices (i.e. the devices that will be used by MATAA) depends on the Linux distribution used. Read the documentation for your system. Apart from that, the following terminal commands may be useful to find the relevant information on the sound devices available on your system:

- To display a list of the ALSA sound cards for sound output, including the current default device that will be used by MATAA: ``aplay -L``

- To display a list of the ALSA sound cards for sound input, including the current default device that will be used by MATAA: ``arecord -L``

- To display a list of the ALSA sound output devices: ``aplay -l``

- To display a list of the ALSA sound input devices: ``arecord -l``

- As an alternative, the following command displays information on the available ALSA devices: ``cat /proc/asound/devices``

Also, reading the ALSA instructions on http://www.alsa-project.org or http://seehuhn.de/pages/alsa will be helpful. From reading these documents, I found that all I needed to do on my system was to create a file ``~/.asoundrc``, which specifices the default. As an illustration, this is how the file looks on one of my systems:

::

   pcm.!default {
       type hw
       card 0
   }
   ctl.!default {
       type hw
       card 0
   }

Without this file, the default device on this system is set to something that thinks that there are 128 sound channels, both for input and output. MATAA therefore produces data for all 128 channels, both for input and output. Because my hardware only has two channels, the remaining 126 channels are somehow merged into two real channels, which takes a lot of CPU power. Sound input and output is therefore very time consuming, and I believe merging 128 data channels into the two sound channels of the hardware is not good for the data integrity. I therefore always double check if MATAA uses the right sound device using the ``mataa_audio_info`` command. On most systems, the number of sound channels should be 2, and probably not 128.

.. _compiling-testtone-and-testdevices-on-linux:

Compiling TestTone and TestDevices on Linux
^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^

Note that the precompiled binaries will run on most computers and Linux distributions. However, if you need to compile TestTone and TestDevices on Linux, please follow the instructions in the README that comes with the source code of TestTone and TestDevices.

Specific sound cards
--------------------

This section is a collection of notes on using specific sound cards with MATAA.

RTX6001 Audio Analyser
~~~~~~~~~~~~~~~~~~~~~~

The RTX6001 is a high-performance audio analyser that works using a standard USB Audio interface, with accurate and switchable input and output levels. MATAA has an integrated tool for read-out of the RTX6001 level settings, which allows automatic calibration of the signal voltages applied at the RTX6001 outputs and inputs via the :mat:func:`mataa_cal_autoscale` function. To make the autoscaling work:

1. Linux only: allow non-root access to the RTX6001 via USB by making a udev rule. Create the file ``/etc/udev/rules.d/90-RTX6001-hidraw-permissions.rules`` with the following content::

     ATTRS{idVendor}=="0d9a" , ATTRS{idProduct}=="00df" , MODE="0666"

   Then reload the udev rules with ``udevadm control --reload-rules && udevadm trigger`` (or reboot the computer).

2. Make sure you have Python 3 available on your computer, and that the Python hidapi package is installed. On Debian, Ubuntu and similar Linux distributions: ``sudo apt install python3-hid``. On other systems, ``pip install hidapi`` should work.

3. Make sure the ``RTX6001_USB_STATUS`` file in the ``mataa/calibration`` folder is marked as executable.

4. Switch on the RTX6001 and connect it to the computer. Run the ``RTX6001_USB_STATUS`` program to see if it works.

5. Make sure the ``mataa/calibration`` folder is in your Octave search path.

6. Configure your calibration file to suit your setup. You may use the ``MB_RTX_AUTOSCALING_LEFT.txt`` calibration file as a template.

7. Use the :mat:func:`mataa_cal_autoscale` function with your calibration file (or just use the ``MB_RTX_AUTOSCALING_LEFT.txt`` file to test things).

Sound channel allocation
------------------------

Most soundcards have at least two sound channels for stereo sound. While many measurements can be made using only one channel, there are a few cases where the second channel is needed to record a reference signal (e.g. impedance measurements, see :mat:func:`mataa_measure_impedance`). In most other cases, using the second channel to record a calibration signal will allow you to correct for artifacts that may be introduced by the test equipment, which will improve the precision and the quality of the measurement.

While the figure above shows the path of the test signal to and from the DUT, it does not show the path reference signal. The reference-signal path will depend strongly on the type of measurement and the test equipment used. The figure below is an attempt to illustrate some typical examples.

.. figure:: figures/ref_signal_paths.png

By default, MATAA uses the left channel to record the test signal from the DUT, and the right channel to record the reference signal. If your soundcard uses 3.5 mm jacks, the DUT channel (left) should be on the tip of the 3.5 mm jack. The reference channel (right) should be on the ring in the middle of the jack. The ground (common to both channels) is on the contact closest to the body of the jack (see the figure below). If the left and right channels are revesed on the connectors of your soundcard, you can adjust the channel allocation using the ``mataa_settings`` command.

.. figure:: figures/Jack.png

Interchannel delay
------------------

With some (lesser) soundcards, the data recorded in one channel may be offset in time with respect to the other up to to several tens of microseconds. This effect is called “interchannel delay”. Interchannel delay can result in wrong results from impedance measurements using the sine-sweep method as described in “MATAA: A Free Computer-Based Audio Analysis System” (article in audioXpress (7), 2007).

Therefore, interchannel delay must be removed from the measured data before calculating impedance function from the data. The ``mataa_measure_impedance`` command, which automates impedance measurement using the mentioned sine-sweep method, takes care of interchannel delay by shifting the measured data in time. The information on the amount of interchannel delay is taken from the MATAA settings file (the ``interchannel_delay`` field specifies the interchannel delay in seconds). By default, the interchannel delay is set to zero. You can adjust this value using the ``mataa_settings`` command (see :mat:func:`mataa_settings`). For instance, with a soundcard exhibiting an interchannel delay of 17 microseconds, the interchannel delay parameter would be set by:

::

   mataa_settings('interchannel_delay',17E-6);

To test if your soundcard exhibits interchannel delay, it is best to measure the impedance of a resistor with a purely ohmic impedance (i.e. with constant resistance for all frequencies) using the method described in “MATAA: A Free Computer-Based Audio Analysis System” (article in audioXpress (7), 2007). If this measurement gives a flat impedance reading, your soundcard is not affected by interchannel delay (or the interchannel delay is already adjusted properly in the MATAA settings). Otherwise, you need to adjust the interchannel delay setting until you get a flat impedance reading.

.. _testing-the-installation:

Testing the Installation
------------------------

To test your software installation, first start Octave and make sure the MATAA folders are on the search path (see :ref:`octave-path`). Then type ``mataa_selftest`` at the Octave command prompt to run a MATAA self-test. ``mataa_selftest`` is a MATAA script in ``mataa/mataa_scripts/``. It shows the Octave version, the computer platform and the MATAA paths, lists the available tools, and then tests the audio hardware: it reports the audio devices and sample rates and plays and records a short sine wave. Some tests may fail, but that does not necessarily mean that you cannot use MATAA.

For the audio test, connect the sound-card input(s) directly to the output(s), as described in :ref:`measurement-setup`.

If you see the message "PlayRec is not available", PlayRec is not installed or not on the search path of Octave (see :ref:`using-playrec`). If Octave cannot find the ``mataa_selftest`` script, the script file is not on the search path of Octave. Double-check the path settings outlined in :ref:`octave-path`. You can also type ``path`` at the Octave prompt to display the current search path.
