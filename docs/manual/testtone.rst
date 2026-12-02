.. _using-testtone:

TestTone and TestDevices
========================

.. note::

   TestTone and TestDevices are the original audio interface of MATAA. The
   default is now PlayRec (see :ref:`using-playrec`). TestTone is kept for
   systems where PlayRec is not available. Its binaries are in the ``TestTone``
   folder of MATAA. This page comes from the original manual and has not been
   checked recently.

To use TestTone and TestDevices, select them with ``mataa_settings ('audio_IO_method','TestTone')``.

The TestTone and TestDevices programs are part of the MATAA package, see :ref:`Installing MATAA <installing-mataa>`. The TestTone program is used for output and input of audio data via the sound card. The TestDevices program is used to obtain information about the sound card. If your computer has more than one device for sound input or output, MATAA uses the default device set for your computer. The TestTone and TestDevices programs were developed specifically for MATAA. The data exchange between MATAA and TestTone or TestDevices is handled by writing / reading data to / from ASCII files. This form of data exchange is slow, but works very reliably on all kinds of different platforms.

A few notes:

- The TestTone and TestDevices programs will always use the audio devices configured as default devices in the operting system.

- The Windows versions of TestTone and TestDevices only work with ASIO drivers (WMME and DirectSound are not supported). If your soundcard did not come with an ASIO driver, check out ASIO4ALL (http://www.asio4all.com). The Windows binaries were compiled by Shu Sang (sangshu@hotmail.com) – thank you Shu! Please note that Shu used Microsoft Visual Studio to compile TestTone and TestDevices. Therefore, if you experience problems with sound input or output, you may need to install the Microsoft Visual C++ 2005 SP1 Redistributable Package (x86) to make TestTone and TestDevices work properly. You can download the package here: http://www.microsoft.com/downloads/details.aspx?familyid=200B2FD9-AE1A-4A14-984D-389C36F85647&displaylang=en (thanks to Gabe for this hint!).

- The Mac OS X versions of TestTone and TestDevices rely on CoreAudio, Apples application programming interface for sound on Mac OS X. CoreAudio provides automatic sample-rate conversion. It is therefore possible to use sample rates with MATAA that are not directly supported by the hardware.

- The Linux versions of TestTone and TestDevices are available for Linux running on Intel and PowerPC machines. If you need to compile your own binaries using the source code included in the MATAA distribution, see :ref:`Compiling TestTone and TestDevices on Linux <compiling-testtone-and-testdevices-on-linux>`.

Configuration on Mac OS X
-------------------------

.. figure:: figures/mac_os_x_audio_settings.png
   :class: only-light
   :alt: Mac OS X sound settings for output (A, B, C) and input (D, E)

.. only:: html

   .. figure:: figures/mac_os_x_audio_settings_dark.png
      :class: only-dark
      :alt: Mac OS X sound settings for output (A, B, C) and input (D, E)

To set up the audio hardware in Mac OS X, choose ‘System Preferences’ in the Apple menu. Then, click on ‘Sound’, and follow the instructions in the figure below.

Linux
-----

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
-------------------------------------------

Note that the precompiled binaries will run on most computers and Linux distributions. However, if you need to compile TestTone and TestDevices on Linux, please follow the instructions in the README that comes with the source code of TestTone and TestDevices.
