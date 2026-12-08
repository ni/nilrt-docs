==================================================
File Integrity Monitoring with AIDE
==================================================

.. contents:: Table of Contents
   :depth: 2
   :local:

Introduction
============

AIDE (Advanced Intrusion Detection Environment) is a host-based file integrity
monitoring tool. It takes a snapshot of the monitored filesystem state
(the *baseline*) and reports any additions, removals, or modifications to
monitored files each time a check is run.

On NI Linux Real-Time (NILRT), AIDE monitors the security-sensitive parts of the
filesystem (``/bin``, ``/sbin``, ``/lib``, ``/usr``, ``/boot``, ``/etc``, and
kernel modules) and logs a summary to the system log after each daily check.
No daemon runs between checks, so AIDE has no steady-state CPU or memory impact.
Checks run as an ordinary process at normal priority, below the priority of
real-time threads on the system.

You might want to use AIDE if you need to:

- Detect unexpected changes to system binaries, libraries, or configuration
  files on an embedded Linux controller.
- Demonstrate filesystem integrity monitoring for security audits or compliance
  evidence.
- Receive an alert when a file is added, removed, or modified outside of an
  intentional change.

.. note::
   This guide covers NILRT-specific installation and use. For full documentation
   on AIDE configuration syntax and all command-line options, refer to the
   official `AIDE manual <https://aide.github.io/doc/>`_.

Availability
============

AIDE is included in NILRT base system images. On older images it can be
installed from the NILRT package feed with ``opkg``:

.. code:: bash

   opkg update
   opkg install aide

This installs the ``aide`` binary, the NI baseline monitoring policy
(``/etc/aide.conf``), and the following scripts:

- ``/etc/init.d/aide-init`` — builds the baseline on first boot and rebuilds it
  on request.
- ``/usr/sbin/aide-check`` — runs an integrity check. A ``crond`` job runs this
  script daily.
- ``/etc/opkg/post_invoke.d/10-aide-reinit`` — rebuilds the baseline after each
  package installation, upgrade, or removal operation via ``opkg``.

Initial Baseline and Updating the Baseline
==========================================

The baseline is built automatically on first boot by the ``aide-init`` init
script. You do not need to run it manually on a freshly imaged system.

The baseline is also rebuilt automatically after every ``opkg`` command that
successfully installs, upgrades, or removes packages, so package changes are not
reported as differences by later checks. The rebuild runs in the background, so
``opkg`` does not wait for it. Integrity checks are skipped until it finishes.

You need to rebuild the baseline yourself after other intentional changes, such
as:

- deploying a LabVIEW Real-Time application.
- changing system configuration (for example, hostname or network settings).

To rebuild the baseline, run:

.. code:: bash

   /etc/init.d/aide-init reinit

.. note::
   Before rebuilding the baseline, consider running a manual check first
   (refer to `Checking Status`_) and reviewing any unexpected differences.
   Rebuilding the baseline accepts the current filesystem state as trusted.

This rebuilds the baseline in the background from the current filesystem state
and replaces the existing database and checksum. On x64 systems this takes
approximately 1–2 minutes; on ARM32 systems this takes about 2–3 minutes.

If you do not rebuild the baseline after making changes, AIDE will continue to
report the differences on every subsequent daily check until the baseline is
updated.

.. note::
   The ``reinit`` operation requires root permissions.

Changes Reported When the Baseline Is Rebuilt
---------------------------------------------

When the baseline is rebuilt after an ``opkg`` command, AIDE compares the
filesystem with the previous baseline and logs the differences to
``/var/log/messages``. If every change comes from the packages that were
installed, upgraded, or removed, a ``daemon.info`` line similar to the following
is logged::

   aide-init: rebaseline: changes since the previous baseline are from opkg packages: Added entries: 2 Removed entries: 0 Changed entries: 0 [report: /var/log/aide/aide-update.20261029-121527.log]

If some changes do not come from those packages, a ``daemon.warning`` line lists
them::

   aide-init: rebaseline: 2 change(s) since the previous baseline not accounted for by opkg packages, e.g. added /usr/bin/file-not-from-package;changed /etc/hosts; [report: /var/log/aide/aide-update.20261029-122910.log]

The full list is at the end of the named report. Review these changes: they were
made outside of ``opkg`` operations and are included in the new baseline, so
later checks no longer report them. Changes to ``/etc/firewalld/zones/`` are
expected when an installed or removed package opens or closes firewall ports.

.. note::
   The baseline is not rebuilt after an ``opkg`` command that fails, even if
   some packages were installed. Since the baseline is not rebuilt in this
   situation, the next ``aide-check`` will report the file changes associated
   with the packages that did install. After resolving the ``opkg`` command
   failure, run ``/etc/init.d/aide-init reinit`` or an ``opkg`` command that
   successfully installs, upgrades, or removes a package.

Scheduled Checks
================

AIDE runs automatically at 00:00 UTC (midnight UTC) each day via ``crond``. On
x64 systems this takes approximately 1 minute; on ARM32 systems this takes about
2–3 minutes.

You can inspect or modify the schedule by editing ``/etc/cron.d/aide-check``.
Refer to the cronie documentation for details.

Checking Status
===============

View recent AIDE activity in the system log:

.. code:: bash

   grep aide /var/log/messages

A clean check produces a ``daemon.info`` line in the system log similar to::

   aide-check: integrity check OK: no differences

A check that detected differences produces a ``daemon.warning`` line in the
system log::

   aide-check: integrity check FOUND DIFFERENCES (rc=5): Added entries: 1 Removed entries: 0 Changed entries: 1 [report: /var/log/aide/aide-check.20261029-122750.5k3pMG.log]

To trigger a manual check immediately (outside the daily schedule):

.. code:: bash

   /usr/sbin/aide-check

In addition to the summaries in the system log, each AIDE check also generates
a detailed report in ``/var/log/aide``. The 30 most recent check reports
(``aide-check.*.log``) and baseline rebuild reports (``aide-update.*.log``) are
kept. Older reports are removed automatically.

View the detailed report for the most recent check:

.. code:: bash

   ls -lt /var/log/aide/

The newest report is listed first. Open it with ``cat`` or a pager.

Understanding the Report
========================

The per-run report lists every file that differs from the baseline. Each entry
shows what changed. Common attributes include:

.. list-table::
   :header-rows: 1
   :widths: 20 80

   * - Attribute
     - Meaning
   * - ``Size``
     - File size changed
   * - ``SHA256``
     - File content changed (SHA256 hash differs)
   * - ``MTime``
     - Last-modified timestamp changed
   * - ``Inode``
     - Inode number changed (for example, file was replaced)
   * - ``Uid`` / ``Gid``
     - Owner or group changed
   * - ``Perm``
     - File permissions changed

Files listed under **Added** are present on disk but were not in the baseline.
Files listed under **Removed** were in the baseline but are no longer on disk.
Files listed under **Changed** were in the baseline and are still present but
one or more attributes differ.

Troubleshooting
===============

**AIDE reports unexpected differences:**

Review the detailed report to determine whether the changes are intentional.
If they are, rebuild the baseline to record the new system state:

.. code:: bash

   /etc/init.d/aide-init reinit

**The daily check is skipped:**

Check the system log for more information. ``baseline rebuild pending; skipping
integrity check`` means the check was skipped because a baseline rebuild was in
progress. The next daily check is likely to run normally. ``BASELINE DATABASE
CHECKSUM MISMATCH`` or ``baseline checksum missing`` means the baseline cannot
be verified. This may indicate tampering or filesystem corruption. Investigate,
then rebuild the baseline:

.. code:: bash

   /etc/init.d/aide-init reinit

**The baseline is not rebuilt:**

Ensure you are running as root. The rebuild runs in the background. Check the
system log for errors. Also check any reports mentioned in the system log
(``aide-update.*.log`` or ``aide-init.log``):

.. code:: bash

   grep aide-init /var/log/messages
   ls -lt /var/log/aide/

**AIDE takes a long time on ARM32:**

This is normal. ARM32 systems require 2–3 minutes to hash approximately 11,000
files.

Additional Resources
====================

- `AIDE Documentation <https://aide.github.io/doc/>`_ - Official AIDE manual.
- `AIDE GitHub <https://github.com/aide/aide>`_ - Source code and release notes.
- `CIS Benchmarks <https://www.cisecurity.org/cis-benchmarks/>`_ - CIS filesystem
  integrity control references (1.3.x series).
