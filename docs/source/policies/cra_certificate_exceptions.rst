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

.. note::
    Items marked *In progress* are not confirmed yet. They are listed in
    `Pending and In Progress`_ and `Not Yet Known`_, and each one will be
    updated on this page when it is confirmed.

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
root file system is held in RAM, so a package installed in safemode, such as a
newer ``ca-certificates``, is lost at the next reboot. Its certificates change
only when the safemode image is replaced.

What You Need to Do
-------------------

Upgrade safemode periodically by installing the ``ni-safemode-image`` package.
The package carries a complete safemode image and applies it to the boot
partition. The upgrade interval is *In progress*.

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

If the upgrade is interrupted, for example by a power loss:

- **In runmode:** run ``opkg configure ni-safemode-image``.
- **In safemode, after a reboot:** the package and its ``opkg`` state are lost
  with the RAM-backed file system, so ``opkg configure`` cannot complete it.
  Install the same ``ni-safemode-image`` package again. A different version
  is refused until the interrupted one completes, and the error message names
  the safemode version to install. For example, safemode ``27.0.0d162`` is
  package version ``27.0.0.0.162``. Because the feed might now offer a newer
  version, install the exact ``.ipk`` file by its URL or local path:

  .. code:: bash

      opkg install https://<feed server>/<path>/ni-safemode-image_27.0.0.0.162-r0.0_x64.ipk

Exception 2: Targets Without a Battery-Backed Clock
===================================================

Some NI targets cannot keep date and time. Without a correct clock, these
targets cannot reliably check whether a certificate is valid. After a power
loss, the clock can be wrong until it is set again. Until the clock is set,
certificate checks can fail, and ``opkg update`` can fail with a certificate
error.

Setting the clock only makes the validity check reliable. It does not revoke a
compromised certificate. Compromised certificates are replaced or removed by a
separate update, such as a newer ``ca-certificates`` package.

What You Need to Do
-------------------

#. After a power loss, check the time on the target:

   .. code:: bash

       date

#. If the time is wrong, synchronize the clock over the network before you run
   ``opkg update``. The command and service for this step are *In progress*.

#. Run ``opkg update`` after the clock is correct. If the clock is earlier than
   the start of the feed certificate's validity, ``opkg update`` fails with an
   error such as:

   .. code:: text

       SSL certificate OpenSSL verify result: certificate is not yet valid (9)

#. Do not disable certificate checks to get past a clock error.

Check the Feed Configuration
============================

Package feed URIs are listed in the files under ``/etc/opkg/``. A feed that
starts with ``https://`` is protected by the certificate checks described on
this page. A feed that starts with ``http://`` is not.

Pending and In Progress
=======================

Items marked *In progress* are not confirmed yet. Each one will be updated on
this page when it is confirmed.

.. list-table::
   :header-rows: 1
   :widths: 30 20 50

   * - Item
     - Status
     - What it means for you
   * - Safemode upgrade interval
     - In progress
     - The interval for periodic safemode upgrades is being decided. It depends
       on the certificate lifetime.
   * - Certificate lifetime
     - In progress
     - The lifetime of the new certificates is being confirmed. The safemode
       upgrade interval depends on it.
   * - HTTPS feed URI on all NI images
     - In progress
     - The default NI feed URI uses HTTPS. Confirmation for all NI images is in
       progress. Check the feed URIs on your target as described above.
   * - Safemode upgrade testing
     - In progress
     - The upgrade steps above are being tested on x64 and ARM targets.
   * - Time service at boot
     - In progress
     - Confirmation that a network time service starts at boot on each image is
       in progress. Check the time after each boot until then.
   * - Clock synchronization command and service
     - In progress
     - The command and service used to synchronize the clock before
       ``opkg update`` are being confirmed for each image.
   * - Clock behavior on TSN targets
     - In progress
     - The clock behavior on TSN targets, such as cRIO-904x and cRIO-905x, is
       being confirmed.
   * - Affected targets list
     - In progress
     - The list of targets without a battery-backed clock is being prepared.
       Check your target's user manual until the list is published.
   * - Clock error message in ``opkg update``
     - In progress
     - The error for a clock set before the certificate's validity is shown
       above. The error for a clock set after the certificate expires is *In
       progress*.
   * - Certificate rejection on NI targets
     - In progress
     - Rejection of a certificate that is not yet valid is confirmed with
       ``opkg update`` on an x64 NI target in safemode. Confirmation in runmode
       and on ARM targets is in progress.
   * - Feeds added by customers
     - In progress
     - Whether feeds added outside the NI feeds must use HTTPS is being decided.

Not Yet Known
=============

The following are not known yet. Each one is *In progress* and will be added to
this page when it is confirmed.

- Which NI targets cannot keep date and time. *In progress.* Check your
  target's user manual until the list is published.
- The required interval for safemode upgrades. *In progress.*
- The exact error text shown when the clock is later than the certificate's
  expiry. *In progress.*
- The command and service that synchronize the clock on each image. *In
  progress.*
- Whether feeds added by customers, outside the NI feeds, must use HTTPS.
  *In progress.*
