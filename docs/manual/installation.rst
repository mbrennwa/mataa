.. _installation-and-setup:

Installation
============

MATAA is a collection of functions for GNU Octave. Installing it means
installing Octave, getting the MATAA files, and telling Octave where to find
them. For measurements, MATAA also needs PlayRec to talk to the sound card.
If you get stuck, open an issue at https://github.com/mbrennwa/mataa/issues.

.. _installing-octave:

Octave
------

MATAA runs under `GNU Octave <https://octave.org>`_. It is developed and
tested on Linux with a current version of Octave (at the time of writing,
Octave 11.3 on Debian). Support for macOS and Windows has been contributed by
other users and is less well tested. MATAA is developed with Octave; MATLAB
is not supported.

Install Octave with the package manager of your system or as described on the
Octave web site. On Debian and Ubuntu::

   sudo apt install octave

.. _octave-packages:

Octave packages
---------------

Most of MATAA works with Octave alone. Some functions need additional
packages:

- **signal**: used by :mat:func:`mataa_measure_multitone` and when measured
  signals are aligned with the stimulus. MATAA loads it when needed, but it
  must be installed.
- **instrument-control**: needed to control a programmable turntable over a
  serial (USB) interface (see :mat:func:`mataa_turntable_open`).

On Debian and Ubuntu::

   sudo apt install octave-signal octave-instrument-control

Elsewhere, use Octave's package manager, for example
``pkg install -forge signal``.

.. _installing-mataa:

Getting MATAA
-------------

Get MATAA from https://github.com/mbrennwa/mataa, preferably with
`git <https://git-scm.com>`_, which makes updating easy. Install git first if
your system does not have it (on Debian and Ubuntu: ``sudo apt install git``;
for other systems see https://git-scm.com/downloads). Then, in the folder
where you want to keep MATAA::

   git clone https://github.com/mbrennwa/mataa.git

Update later with ``git pull`` in the ``mataa`` folder. Alternatively, download
a ZIP file from GitHub (green *Code* button, *Download ZIP*) and expand it.

This creates the folder ``mataa``, written as ``/path/to/your/mataa`` below.
Its main folders are:

- ``mataa_tools/``: the MATAA functions (see the
  :doc:`function reference </reference/index>`).
- ``mataa_scripts/``: scripts for typical measurements, and the self-test.
- ``calibration/``: calibration files for sound cards, microphones and other
  hardware (see :ref:`data-calibration`).
- ``tests/``: test scripts.
- ``TestTone/``: the older TestTone and TestDevices programs (see
  :doc:`testtone`).

MATAA stores its settings in ``~/.mataa_settings.mat`` (on Windows, in the
first folder of the search path) and creates the file when it is missing.

Keep your own scripts in a separate folder outside ``mataa``, so that updating
MATAA does not touch them.

.. _octave-path:

Telling Octave where MATAA is
-----------------------------

Add the MATAA folders to the Octave search path in the Octave startup file
``~/.octaverc``::

   addpath ("/path/to/your/mataa/mataa_tools");
   addpath ("/path/to/your/mataa/mataa_scripts");
   addpath ("/path/to/your/mataa/calibration");
   addpath ("/path/to/your/scripts");   % your own scripts, if any

.. _software-interfaces:
.. _using-playrec:

Sound card access: PlayRec
--------------------------

MATAA talks to the sound card with `PlayRec <https://github.com/mbrennwa/playrec>`_,
an Octave extension based on `PortAudio <https://portaudio.com>`_. PlayRec has
to be compiled for your version of Octave. In short, for Linux with ALSA (the
complete instructions are in ``COMPILE_AND_INSTALL_ON_LINUX.txt`` in the
PlayRec repository):

1. Get PlayRec from https://github.com/mbrennwa/playrec. The PortAudio source
   code is not included in the PlayRec repository; download
   ``pa_stable_v190700_20210406.tgz`` from
   https://files.portaudio.com/archives/ (newer PortAudio versions may cause
   trouble) and extract it to ``playrec/lib/``, which creates
   ``playrec/lib/portaudio/``::

     cd /path/to/playrec
     wget https://files.portaudio.com/archives/pa_stable_v190700_20210406.tgz
     tar -xzf pa_stable_v190700_20210406.tgz -C lib

2. Install the build dependencies. On Debian and Ubuntu::

     sudo apt install octave-dev libasound2-dev

3. Start Octave in the ``playrec`` folder and run the compile script, which
   asks about the build options (the defaults are fine)::

     compile_playrec_octave_linux_mataa

   The suggested PortAudio installation directory should be
   ``.../playrec/lib/portaudio/``. If it is empty (``[]``), PortAudio was not
   found; check step 1.

4. Check that it works with ``playrec('about')``, and add the ``playrec``
   folder to ``~/.octaverc``::

     addpath ("/path/to/your/playrec");

Then tell MATAA which audio devices to use.
:mat:func:`mataa_audio_playrec_list_devices` lists the available devices; give
(part of) the device name:

.. code-block:: octave

   mataa_settings ('audio_PlayRec_OutputDeviceName', 'RTX6001');
   mataa_settings ('audio_PlayRec_InputDeviceName', 'RTX6001');

:mat:func:`mataa_audio_info` shows the selected devices with their channel
numbers and the sample rates that work. It tests the rates by opening the
devices at each rate; on interfaces that click their relays when the rate
changes, such as the RTX-6001, set
``mataa_settings ('audioinfo_skipcheck', 1)`` to skip this test.

**PulseAudio.** On Linux systems with PulseAudio, PulseAudio may block the
direct ALSA access that PlayRec needs. Start Octave with ``pasuspender octave``
to suspend PulseAudio while Octave runs.

PlayRec is the default. The older TestTone programs are still available for
systems without PlayRec; select them with
``mataa_settings ('audio_IO_method', 'TestTone')`` (see :doc:`testtone`).

.. _testing-the-installation:

Testing the installation
------------------------

Connect the sound card output directly to its input with a cable, start
Octave, and run::

   mataa_selftest

It shows the Octave version, the platform and the MATAA paths, lists the
available tools, and plays and records a short sine signal. A failed test
does not necessarily mean that you cannot use MATAA.

- "PlayRec is not available": PlayRec is not installed or not on the search
  path.
- Octave cannot find ``mataa_selftest``: the MATAA folders are not on the
  search path. Check ``~/.octaverc``; ``path`` shows the current search path.

Next: :ref:`measurement-setup` and :ref:`working-with-mataa`.
