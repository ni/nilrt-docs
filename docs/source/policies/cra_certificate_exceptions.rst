==================================================
CRA Certificate Exceptions for HTTPS Package Feeds
==================================================

.. contents:: Table of Contents
   :depth: 2
   :local:

Introduction
============

This page describes known exceptions to the HTTPS and TLS certificate handling on
NI Linux Real-Time (NI LinuxRT) targets. These exceptions are relevant to the EU
Cyber Resilience Act (CRA), which expects products to remain securely updatable and
to handle security-relevant credentials, such as certificates, throughout the
product lifecycle (`Commission summary of Regulation (EU) 2024/2847
<https://digital-strategy.ec.europa.eu/en/policies/cra-summary>`_).

The exceptions described here are limitations of the platform. They are documented
so that you can understand the associated risks, apply the recommended steps, and
plan maintenance accordingly.

NI LinuxRT uses certificates to authenticate HTTPS connections. Examples include
package feed access, system management services, and any client or service that
validates a server certificate against the system trust store (CA certificates).
Certificate validation depends on two things:

- **The trust store:** the trusted root and intermediate CA certificates
  installed on the target. When a CA is rotated or compromised, the trust store
  must be updated.
- **The system clock:** every certificate has a validity window, from
  ``notBefore`` to ``notAfter``. A connection is accepted only if the current
  date and time fall inside the window of every certificate in the chain.

Exception 1: Safemode certificates cannot be updated
====================================================

Description
-----------

Safemode is a fixed, minimal image. It ships with the CA certificate bundle that
was current when the safemode image was built. The certificates are stored in the
safemode ramdisk on the boot partition (``/boot/.safe/ramdisk.xz``). At each boot,
safemode unpacks that ramdisk into a RAM-based root file system. A package
installed, or a certificate file edited, while the target runs in safemode changes
only that RAM copy, so the change is lost at the next reboot. Safemode has no
supported way to change the certificates of its running root file system. The only
persistent update is to rewrite the safemode image on the boot partition, which the
``ni-safemode-image`` package does, as described in Resolution.

Updating feeds or runmode packages does not replace the safemode image on the boot
partition. A newer safemode image, and its certificates, arrive through the
``ni-safemode-image`` package. That package is published on release-specific feeds.
The generic NI feed might not list it, so you must find the feed for the release
that contains the version you want.

Resolution
----------

Upgrade safemode periodically by installing the ``ni-safemode-image`` package.
The package carries a complete safemode image and writes it to the boot partition.
Run these steps from a root session in runmode or safemode. Verify that the session
is root by running ``id -u``, which must print ``0``. If safemode cannot reach the
feed over HTTPS because its CA bundle is outdated, run the steps from runmode
instead. If runmode is not available, contact NI Support. Do not disable TLS
verification.

Release feeds from 27Q1 onward carry ``ni-safemode-image``. Use the feed for your
release.

**Stop rules.** If a step reports a feed signature error, an installer error, or an
interrupted install, stop and contact NI Support. Do not set ``[trusted=yes]`` or
disable signature checks to get past an error. Troubleshooting describes each case.

#. Check the installed safemode version:

   .. code:: bash

       /usr/local/natinst/bin/nisafemodeversion

#. Refresh the package lists, so that the install uses the current feeds:

   .. code:: bash

       opkg update

   If the command reports ``No public key`` or ``Signature verification failed``,
   apply the stop rules.

#. Install the package. The command installs the newest version in the package lists
   that step 2 refreshed. If the package is already installed, the same command
   upgrades it in place:

   .. code:: bash

       opkg install ni-safemode-image

   Wait until the command finishes with no error. If it reports
   ``Couldn't find ni-safemode-image``, apply the stop rules.

#. Check the installed safemode version after the install. ``nisafemodeversion`` reads
   the version from the safemode image on ``/boot``. The package version maps to the
   safemode version: the phase letter becomes the fourth number (``d`` = 0, ``a`` = 1,
   ``b`` = 2, ``rc`` = 3, ``f`` = 4, and no letter = 4). For example, if you installed
   package ``27.0.0.4.213``, ``nisafemodeversion`` should print ``27.0.0f213``. If it
   still prints the old version, contact NI Support.

   .. code:: bash

       /usr/local/natinst/bin/nisafemodeversion

Troubleshooting
---------------

**The** ``opkg install`` **command reports an error for** ``ni-safemode-image``. Do not
reboot. Check the error message:

- The message tells you to run ``opkg configure ni-safemode-image`` to complete the
  copy, to reseal, or to retry. The package is installed, but the image is not fully
  applied. Run ``opkg configure ni-safemode-image`` once in the same session. Do not
  reboot until it finishes with no error. If it fails again, apply the stop rules.
- Any other error. Contact NI Support.

**The** ``opkg install`` **command refuses an older version**, with a message such as
``use -f to downgrade`` or ``already present``. If the installed version is the one you
expect, no action is needed. Otherwise, do not add ``-f``, and contact NI Support.

**The install is interrupted before it finishes.** This includes power loss, a closed
session, or a killed command. It can happen even when no error appears. The image on
the boot partition can be incomplete, so safemode might not boot. Do not reinstall.
Reboot only if the target cannot boot into either safemode or runmode, then contact NI
Support.

Exception 2: Targets that cannot keep date/time
===============================================

Description
-----------

Some NI hardware targets cannot maintain accurate date and time across a power loss.
After a power loss, the system clock might report incorrect date and time until it is
set again.

Why this matters for certificates
---------------------------------

Certificate validation depends on the system clock. An incorrect clock can cause
several problems:

- If the clock is incorrectly earlier than ``notBefore``, a valid certificate is
  rejected as not yet valid.
- If the clock is incorrectly later than ``notAfter``, a valid certificate is rejected
  as expired.
- If the clock is incorrectly earlier than a compromised certificate's ``notAfter``,
  the target can incorrectly accept that certificate because the certificate still
  looks valid. A device whose clock is set far in the past can keep trusting a
  certificate that should be considered expired or superseded.

Setting the clock correctly makes the validity check reliable again. It does not remove
a compromised certificate from the trust store. These targets cannot rely on expiry
dates to retire a compromised certificate, because a wrong clock can make an expired
certificate look valid.

Symptoms
--------

- In safemode, ``opkg update`` fails with ``certificate is not yet valid (9)`` or
  ``certificate has expired (10)``.
- In runmode, the incorrect clock can result in a generic message, such as
  ``SSL peer certificate or SSH remote key was not OK``.

Diagnosis
---------

If you see these symptoms, check whether the system clock is correct:

.. code:: bash

    date -u

Compare the output with the current UTC time. If the clock is wrong, set it as
described in Resolution.

Resolution
----------

#. Set the clock from a trusted time source. A time source that an attacker
   controls can defeat the certificate check. To set the time manually:

   .. code:: bash

       date -u -s "YYYY-MM-DD HH:MM:SS"

#. After correctly setting the system clock, run ``opkg update``.

#. If the error persists with the correct time, contact NI Support. Do not disable
   certificate checks to work around a clock error. That weakens TLS security on the
   target.

Track which deployed targets cannot maintain accurate system time.

