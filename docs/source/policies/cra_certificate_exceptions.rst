==================================================
CRA Certificate Exceptions for HTTPS Package Feeds
==================================================

.. contents:: Table of Contents
   :depth: 2
   :local:

Introduction
============

The default NI Linux Real-Time package feed URI on ``download.ni.com`` uses
HTTPS. A target that uses HTTPS checks the server's TLS certificate against its
system clock. Two cases need extra steps to keep package feeds working and
certificates current. This page describes both cases and what you need to do.

How the Clock Affects Certificate Checks
========================================

A target rejects a certificate that is expired or not yet valid. The check uses
the target's system clock, so a wrong clock has two effects:

- A valid certificate can be rejected. ``opkg`` cannot reach the feed, even
  though the feed and the network are fine.
- A certificate that should be rejected can be accepted for longer.

Do not turn off certificate checks to work around a clock problem. That weakens
TLS security on the target. Set the clock instead, as described below.

Exception 1: Safemode Certificates
==================================

Safemode cannot keep certificate updates. Safemode includes ``opkg``, but its
root file system is held in RAM, so a package installed in safemode is lost at
the next reboot. A safemode upgrade installs the certificates bundled in that
safemode image, which are current as of the image build. There is no separate
certificate update option yet.

Known Issues
------------

- Safemode certificates cannot be updated in place. They change only when the
  safemode image is replaced.
- A package installed in safemode is lost at the next reboot, so it cannot
  update the certificates.
- The feeds configured in safemode list only the ``ni-safemode-image`` version
  that is already installed. An upgrade from safemode needs an extra feed.

How to Resolve
--------------

Upgrade safemode periodically by installing the ``ni-safemode-image`` package.
The package carries a complete safemode image and applies it to the boot
partition.

Run the upgrade from runmode:

#. Check that the system clock is correct. ``opkg`` checks the feed's TLS
   certificate against the system clock.

   .. code:: bash

       date

#. Check the installed safemode version.

   .. code:: bash

       /usr/local/natinst/bin/nisafemodeversion

#. Update the package lists and check the available version.

   .. code:: bash

       opkg update
       opkg info ni-safemode-image

#. Install the package. If it is already installed, use
   ``opkg upgrade ni-safemode-image`` instead.

   .. code:: bash

       opkg install ni-safemode-image

#. Check that the safemode version changed. The new safemode is used the next
   time the target boots into safemode.

   .. code:: bash

       /usr/local/natinst/bin/nisafemodeversion

The same commands work in safemode. The feeds configured in safemode are the
feeds of the release the safemode came from, and contain only the
``ni-safemode-image`` version that is already installed. Before you run
``opkg update``, add the feed you want to upgrade from in a file under
``/etc/opkg/`` whose name ends in ``.conf``. ``opkg`` ignores files with other
names. For example:

.. code:: bash

    echo "src/gz safemode-upgrade https://<feed server>/<path>" > /etc/opkg/safemode-upgrade.conf

The file is lost at the next reboot.

How to Recover
--------------

The upgrade commands above need a target that boots into the mode where you
run them. Installing the package copies the new safemode image over the current
one on the boot partition. The copy can be interrupted in two ways:

- **The installer reports an error.** The package configuration fails, and the
  error message tells you to run ``opkg configure ni-safemode-image`` to finish
  the copy (see below).
- **Power is lost during the copy.** The image on the boot partition can be
  incomplete, so safemode might not boot.

Choose the recovery step by where the upgrade started:

- **The installer reported an error, in the same session:** run
  ``opkg configure ni-safemode-image`` in that session. The package is still
  installed there.
- **Power was lost, and the upgrade was started in runmode:** after the target
  boots into runmode, run ``opkg configure ni-safemode-image``. The package is in
  the runmode package database, so this completes the copy.
- **Power was lost, and the upgrade was started in safemode:** the package and
  its ``opkg`` state are lost at reboot, so ``opkg configure`` cannot complete
  it. Install the exact interrupted package again. Use safemode if it boots, or
  runmode if it does not. A different version is refused until the interrupted
  one completes, and the error message names the safemode version to install.
  For example, safemode ``27.0.0d162`` is package version ``27.0.0.0.162``.
  The feed might now offer a newer version, so install the exact ``.ipk`` file
  by its URL or local path:

  .. code:: bash

      opkg install --force-reinstall <URL or path to the ni-safemode-image package for version 27.0.0.0.162>

This page does not describe recovery for a target that boots into neither mode.

This page does not describe recovery for a target that boots into neither mode.

Exception 2: Targets Without a Battery-Backed Clock
===================================================

Some NI targets cannot keep date and time. Without a correct clock, these
targets cannot reliably check whether a certificate is valid. After a power
loss, the clock can be wrong until it is set again. Until the clock is set,
certificate checks can fail, and ``opkg update`` can fail with a certificate
error.

Setting the clock only makes the validity check reliable. It does not revoke or
replace a compromised certificate. For safemode, the certificates are updated
by a safemode upgrade (Exception 1).

Known Issues
------------

- After a power loss, the clock can be wrong. ``opkg`` checks the feed's TLS
  certificate against the system clock, so ``opkg update`` can fail even
  though the feed and the network are fine.
- If the clock is earlier than the start of the feed certificate's validity,
  ``opkg update`` fails with:

  .. code:: text

      SSL certificate OpenSSL verify result: certificate is not yet valid (9)

- If the clock is later than the end of the certificate's validity,
  ``opkg update`` fails with ``certificate has expired (10)``.

How to Resolve
--------------

#. Check the time on the target:

   .. code:: bash

       date

#. If the time is wrong, set the system clock to the correct date and time
   before you run ``opkg update``.

#. Run ``opkg update`` after the clock is correct.

#. Do not disable certificate checks to get past a clock error.

How to Recover
--------------

If ``opkg update`` still fails after the clock is set, check the clock again
and run ``opkg update`` again. Do not turn off certificate checks.

Check the Feed Configuration
============================

Package feed URIs are listed in the files under ``/etc/opkg/``. A feed that
starts with ``https://`` is protected by the certificate checks described on
this page. A feed that starts with ``http://`` is not.
