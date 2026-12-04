.. _installation-and-setup:

Installation
============

MATAA is a collection of functions for GNU Octave. Installing it means
installing Octave, getting the MATAA files, and telling Octave where to find
them. For measurements, MATAA also needs PlayRec to talk to the sound card.
The installer does all of this; the sections after it describe the same steps
for a manual installation. If you get stuck, open an issue at
https://github.com/mbrennwa/mataa/issues.

.. _installer:

Installer
---------

On Debian, Ubuntu and their derivatives, the installer script ``install.sh``
installs everything. Download it, read it, and run it as your normal user (not
as root)::

   curl -O https://raw.githubusercontent.com/mbrennwa/mataa/main/install.sh
   less install.sh
   bash install.sh

It works through these steps and says what it is doing:

1. Installs the missing system packages with ``apt``: Octave, the Octave
   packages signal and instrument-control, git, and the build dependencies of
   PlayRec. It asks before it uses ``sudo``.
2. Gets MATAA with ``git clone`` (default folder ``~/mataa``), or updates it
   with ``git pull``.
3. Gets PlayRec (default folder ``~/playrec``) and the PortAudio source, and
   compiles PlayRec. The compiler output (with many harmless PortAudio
   warnings) goes to ``playrec.mex.mataa_build.log`` in the PlayRec folder; the
   installer shows it only if the build fails.
4. Adds the MATAA folders and PlayRec to the Octave search path in
   ``~/.octaverc`` (see :ref:`octave-path`). It shows the lines and asks first,
   and keeps a backup copy of the file.
5. Lists the audio devices (the direct ALSA devices first, see
   :ref:`using-playrec`) and asks which input and output device to use.
6. Offers to run the self-test (see :ref:`testing-the-installation`).

If a step fails, the installer says which one, and points to the section below
that describes it. Running the installer again updates the installation: it
updates MATAA and PlayRec, recompiles PlayRec when needed (for example after an
Octave update), and changes only its own lines in ``~/.octaverc``. A PlayRec
that you compiled yourself is kept if it works; if the update brings new
PlayRec changes, the installer asks whether to compile it again, so that it
includes them.

``bash install.sh --help`` lists the options. For example, ``--yes`` runs
without questions and uses the defaults, and ``--input-device`` and
``--output-device`` select the audio devices:

.. code-block:: bash

   bash install.sh --yes --input-device RTX6001 --output-device RTX6001

On systems without ``apt``, install Octave (with its development files), the
Octave packages, git and the ALSA development files yourself; ``install.sh``
then checks for them and continues with the other steps. Steps 3 to 6 are done
in Octave by ``mataa_install``, which can also be run on its own, in the MATAA
folder (``help mataa_install`` shows the options). For example, to select the
audio devices again:

.. code-block:: octave

   mataa_install ('steps', {'devices'})

Compiling PlayRec automatically works on Linux only. On macOS and Windows,
compile PlayRec as described in its repository, then run ``mataa_install``
for the other steps (support for more platforms:
`#101 <https://github.com/mbrennwa/mataa/issues/101>`_).

.. _installing-octave:

Octave
------

MATAA runs under `GNU Octave <https://octave.org>`_. It is developed and
tested on Linux with a current version of Octave (at the time of writing,
Octave 11.3 on Debian). The MATAA tests also pass with Octave 8.4 (Ubuntu
24.04, checked automatically on GitHub) and Octave 9.4 (Debian 13), so the
Octave versions of current Linux distributions work. Older versions may work,
but are not tested. Support for macOS and Windows has been contributed by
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

The installer writes its lines between ``## MATAA installer begin`` and
``## MATAA installer end`` and replaces only this block when it runs again. Put
your own lines outside the block.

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
   found; check step 1. To compile without questions, with the defaults, use
   ``compile_playrec_octave_linux_mataa ('noninteractive')``.

4. Check that it works with ``playrec('about')``, and add the ``playrec``
   folder to ``~/.octaverc``::

     addpath ("/path/to/your/playrec");

Then tell MATAA which audio devices to use, either with
``mataa_install ('steps', {'devices'})``, which lists the devices and asks, or
yourself: :mat:func:`mataa_audio_list_devices` lists the available devices;
give (part of) the device name. The part before the colon (``RTX6001`` for
``RTX6001: USB Audio (hw:1,0)``) is a good choice, because the ``hw:`` number
may change when devices are plugged in or out:

.. code-block:: octave

   mataa_settings ('audio_OutputDeviceName', 'RTX6001');
   mataa_settings ('audio_InputDeviceName', 'RTX6001');

:mat:func:`mataa_audio_info` shows the selected devices with their channel
numbers and the sample rates that work. It tests the rates by opening the
devices at each rate; on interfaces that click their relays when the rate
changes, such as the RTX-6001, set
``mataa_settings ('audioinfo_skipcheck', 1)`` to skip this test.

**Direct ALSA devices and sound servers (PipeWire, PulseAudio).** For
measurements, use the direct ALSA devices of the sound card, whose names end
with ``(hw:N,M)``, for example ``RTX6001: USB Audio (hw:1,0)``. They bypass the
sound server, so the signals are not resampled or mixed with other sounds.
The devices ``default``, ``pipewire``, ``sysdefault`` and ``pulse`` go through
the sound server. Playing or recording alone works there, but playing and
recording at the same time, which most measurements do, can hang.

On Linux, the sound server normally uses the sound card, so that PlayRec
cannot open its direct devices (they are busy, or listed without channels):

- PipeWire (the default on current Debian and Ubuntu): MATAA does this for
  you. When it opens a direct device, it asks PipeWire to release the sound
  card (device reservation with ``pw-reserve``, as professional audio programs
  do). The card stays with MATAA until Octave exits; meanwhile, other programs
  cannot play or record sound with it. To give it back earlier, for example to
  listen to music between measurements, use
  ``mataa_audio_reserve ('release')`` (see
  :mat:func:`mataa_audio_reserve`).
- PulseAudio: start Octave with ``pasuspender octave`` to suspend PulseAudio
  while Octave runs.

Direct devices only work at the sample rates that the sound card supports;
many built-in sound cards support 48000 Hz only.
:mat:func:`mataa_audio_info` shows the rates that work.

PlayRec is the default. The older TestTone programs are still available for
systems without PlayRec; select them with
``mataa_settings ('audio_IO_method', 'TestTone')`` (see :doc:`testtone`).

.. _testing-the-installation:

Testing the installation
------------------------

Connect the sound card output directly to its input with a cable (on a stereo
device: both channels, output 1 to input 1 and output 2 to input 2), start
Octave, and run::

   mataa_selftest

It shows the Octave version, the platform and the MATAA paths, and plays and
records a short sine signal (at 50% of full scale) on channels 1 and 2 (only
channel 1 on a mono device). A failed test does not necessarily mean that you
cannot use MATAA.

- "PlayRec is not available": PlayRec is not installed or not on the search
  path.
- "no sample rate works with both the audio input device ... and the output
  device ...": the device settings do not match a device, or a device is in use
  (see the direct ALSA devices and sound servers above).
- The self-test hangs at "Starting sound I/O...": the devices go through the
  sound server (``default``, ``pipewire``); select direct ``hw:`` devices.
- The test runs, but the input amplitude is close to 0%: check the loopback
  cable, the selected devices and the levels. "no signal in channel 2 (but in
  another channel)": only one channel has a loopback cable.
- "the input signal in channel ... is clipped": the audio input and output
  work, but the output level is too high for the input range. Reduce the
  output level or increase the input range (e.g. the input range switch of an
  audio analyser).
- Octave cannot find ``mataa_selftest``: the MATAA folders are not on the
  search path. Check ``~/.octaverc``; ``path`` shows the current search path.

Next: :ref:`measurement-setup` and :ref:`working-with-mataa`.
