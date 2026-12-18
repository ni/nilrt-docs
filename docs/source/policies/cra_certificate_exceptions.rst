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

**Stop rules.** If a step on this page fails, or the result is not what the page
describes, stop and contact NI Support. Do not set ``[trusted=yes]``, disable signature
or certificate checks, or add ``-f`` to get past an error. The only retries you can do
yourself are the ``opkg configure`` retry in Exception 1 Troubleshooting and the
``opkg update`` after you correct the clock in Exception 2.

Exception 1: Safemode certificates cannot be updated
====================================================

Description
-----------

Safemode is a fixed, minimal image. It ships with the CA certificate bundle that
was current when the safemode image was built. The certificates are stored in the
safemode image on the boot partition, in ``/boot/.safe``. On x64 targets, the image
includes ``ramdisk.xz``. On ARM targets, the image is ``linux_safemode.itb``. At each boot,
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
instead. If runmode is not available, apply the stop rules.

Release feeds from 27Q1 onward carry ``ni-safemode-image``. Use the feed for your
release.

#. Check the installed safemode version:

   .. code:: bash

       /usr/local/natinst/bin/nisafemodeversion

#. Confirm the effective signature settings before you refresh. Signature checking
   must be on, and no feed can be marked ``[trusted=yes]``:

   .. code:: bash

       grep -hE '^[[:space:]]*option[[:space:]]+check_signature' /etc/opkg/*.conf
       grep -hE '^[[:space:]]*src.*trusted=yes' /etc/opkg/*.conf

   The ``-h`` option prints the matching lines without file names. The first command
   must print exactly one line, ``option check_signature 1``. The second command must
   print nothing; that means no feed is trusted. If either command prints an error,
   such as ``No such file or directory``, or either condition is not met, apply the
   stop rules.

#. Refresh the package lists, so that the install uses the current feeds. On a target
   that cannot keep date and time, check the clock first, as described in Exception 2:

   .. code:: bash

       opkg update

   If the command reports ``No public key`` or ``Signature verification failed``,
   apply the stop rules.

#. Check which version the install would write, without installing it:

   .. code:: bash

       opkg install --noaction ni-safemode-image

   The package version maps to the safemode version: the phase letter becomes the
   fourth number (``d`` = 0, ``a`` = 1, ``b`` = 2, ``rc`` = 3, ``f`` = 4, and no
   letter = 4), and a missing patch or build number is 0. For example, package
   ``27.0.0.4.213`` is safemode ``27.0.0f213``, and package ``27.0.0.4.0`` is
   safemode ``27.0.0``. Compare the five numbers in order, from left to right.
   The install replaces the safemode image with this version even if it is older.
   Continue only if it is newer than the version from step 1. If it is the same,
   safemode is already current and you can stop here. If it reports
   ``Couldn't find ni-safemode-image``, or the version is older, apply the stop rules.

#. Install the package. The install writes the safemode image to the boot partition.
   Keep the target powered and the session open until the command finishes. An
   interrupted write can leave safemode unable to boot:

   .. code:: bash

       opkg install ni-safemode-image

   Wait until the command finishes with no error.

#. Check the installed safemode version after the install. ``nisafemodeversion`` reads
   the version from the safemode image on ``/boot``. It must print the version from
   step 4. If it still prints the old version, apply the stop rules.

   .. code:: bash

       /usr/local/natinst/bin/nisafemodeversion

Troubleshooting
---------------

**The** ``opkg install`` **command reports an error for** ``ni-safemode-image``. Do not
reboot. Check the error message:

- The message tells you to run ``opkg configure ni-safemode-image`` to complete the
  copy, to reseal, or to retry. The package is installed, but the image is not fully
  applied. Run ``opkg configure ni-safemode-image`` once in the same session. Do not
  reboot until it finishes with no error, then check the version as in step 6. If it
  fails again, apply the stop rules.
- Any other error. Apply the stop rules.

**The** ``opkg install`` **command reports** ``safemode is already at the packaged version``.
The safemode image is not changed. If the installed version is the one you expect, no
action is needed. Otherwise, apply the stop rules.

**The install is interrupted before it finishes.** This includes power loss, a closed
session, or a killed command. It can happen even when no error appears. The image on
the boot partition can be incomplete, so safemode might not boot. Do not reinstall or
reboot. Apply the stop rules.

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

After a power loss on an affected target, check the clock before any HTTPS feed
operation, even if no certificate error appears. A clock set too far back can make
an expired certificate look valid.

If you see these symptoms, check whether the system clock is correct:

.. code:: bash

    date -u

Compare the output with the current UTC time. If the clock is wrong, set it as
described in Resolution.

Resolution
----------

#. Set the clock from a trusted time source. A time source that an attacker
   controls can defeat the certificate check. To set the time manually, run this
   from a root session (``id -u`` must print ``0``). Enter the current time in UTC:

   .. code:: bash

       date -u -s "YYYY-MM-DD HH:MM:SS"

#. After correctly setting the system clock, run ``opkg update``.

#. If the error persists with the correct time, apply the stop rules. Disabling
   certificate checks to work around a clock error weakens TLS security on the target.

Track which deployed targets cannot maintain accurate system time.

