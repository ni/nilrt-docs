===============
Session Locking
===============

This procedure checks that an authenticated XFCE session on an NI Linux
Real-Time target can be locked with ``Ctrl+Alt+Delete``, and that it can be
unlocked only with the correct password of the signed-in account.

.. note::

   Session locking applies to an XFCE session started through the LXDM login
   screen. Complete the LXDM setup procedure first (the LXDM setup page in
   ni/nilrt-docs PR #116). If the target autologs in as ``lvuser``, the
   session lock test is not valid until autologin is disabled.

Prerequisites
=============

* Use a recoverable test target with a display and keyboard connected.
* The target must run a release that includes the XFCE session lock
  integration (``xfce4-screensaver``, the ``xfce4-screensaver`` PAM
  configuration, and the ``xfce-nilrt-settings`` lock shortcut).
* Install the approved image and software set for that release. Do not mix
  package feeds or software versions from different releases.
* Have a local account with a known non-empty password that is permitted by
  the target's PAM policy. Do not record credentials.
* Keep an independent console or management path available in case the
  desktop becomes unusable.

Identify the Target and Installed Software
==========================================

Run these commands from a root shell on the target:

.. code-block:: sh

   date -Is
   hostname
   cat /etc/os-release | grep -E '^(PRETTY_NAME|VERSION)='
   for package in xfce4-screensaver xfce4-session xfce-nilrt-settings libpam-runtime pam-plugin-unix; do
       opkg status "$package"
   done

Confirm that each package shows ``Status: install ok installed`` and that the
versions match the target's approved release.

Verify the Lock Configuration
=============================

Check the lock settings:

.. code-block:: sh

   grep -A1 -E 'name="(enabled|idle-activation|sleep-activation)"' \
       /home/lvuser/.config/xfce4/xfconf/xfce-perchannel-xml/xfce4-screensaver.xml

Replace ``lvuser`` with the account that signs in to XFCE if it differs.

Expected values:

* ``lock`` ``enabled`` is ``true``.
* ``lock`` ``sleep-activation`` is ``false``.
* ``saver`` ``idle-activation`` ``enabled`` is ``false``. The session does not
  lock on its own after an idle timeout.

Check the ``Ctrl+Alt+Delete`` shortcut:

.. code-block:: sh

   grep -F '&lt;Control&gt;&lt;Alt&gt;Delete' \
       /home/lvuser/.config/xfce4/xfconf/xfce-perchannel-xml/xfce4-keyboard-shortcuts.xml

The value should run ``xflock4``, guarded by a check for the ``NP`` (no
password) account status.

Check the PAM configuration for the screensaver:

.. code-block:: sh

   cat /etc/pam.d/xfce4-screensaver

Expected output:

.. code-block:: text

   auth requisite pam_unix.so
   auth include common-auth
   account include common-account

``pam_unix.so`` is set without ``nullok``, so blank passwords are not accepted
at the lock screen.

Test Session Lock
=================

1. Sign in through LXDM with a permitted account and its correct password.
2. Wait for XFCE to finish loading.
3. Press ``Ctrl+Alt+Delete``.

Expected: the screen locks and the lock screen appears. The XFCE session keeps
running behind the lock screen. Do not log out or reboot.

Verify from a second console, or from a root shell over an independent path:

.. code-block:: sh

   ps -ef | grep -E '[x]fce4-screensaver|[x]flock4|[x]fce4-session'

Expected: ``xfce4-screensaver`` is running and the ``xfce4-session`` process
for the signed-in user is still present.

Test Unlock with the Correct Password
=====================================

1. With the session locked, type the correct password of the signed-in
   account and press ``Enter``.

Expected: the lock screen closes and the XFCE desktop returns with the same
session state (open windows and terminals are still present).

Confirm the signed-in user:

.. code-block:: sh

   whoami

Run ``whoami`` in an XFCE terminal after unlocking. The output should be the
signed-in account.

Test Unlock Failure with a Wrong Password
=========================================

1. Lock the session with ``Ctrl+Alt+Delete``.
2. Type an incorrect password and press ``Enter``.

Expected: the unlock is rejected and the lock screen stays in place. The
desktop does not appear.

3. Repeat with the correct password.

Expected: the session unlocks.

Test Empty Password Has No Effect
=================================

This test checks that a blank password cannot unlock a locked session, and
that ``Ctrl+Alt+Delete`` does not lock a passwordless account.

1. Lock the session with ``Ctrl+Alt+Delete``.
2. Press ``Enter`` without typing a password.

Expected: the unlock is rejected and the lock screen stays in place.

3. Unlock with the correct password to continue the test.

Only run the empty-password case on a recoverable target, and only with a
separate test account. Do not change the password of a production account to
blank for this test.

Expected for an account with no password: ``Ctrl+Alt+Delete`` does not start
``xflock4``, because the shortcut checks for the ``NP`` status first. The
session is not locked.

Check the account status without changing it:

.. code-block:: sh

   /usr/bin/passwd.shadow -S <account>

``NP`` in the second field means the account has no password. Any other
status (such as ``P``) means a password is set.

Troubleshooting
===============

.. list-table::
   :header-rows: 1

   * - Symptom
     - Action
   * - ``Ctrl+Alt+Delete`` does nothing
     - Check that the shortcut exists in ``xfce4-keyboard-shortcuts.xml`` and
       that the account has a password (``passwd.shadow -S``). An account with
       no password is intentionally not locked.
   * - Lock screen appears but no password is accepted
     - Confirm that the account is permitted by PAM and that its password is
       the one you expect. Check ``/var/log/auth.log`` or the syslog output
       for ``pam_unix`` messages.
   * - Session locks by itself after inactivity
     - Confirm that ``idle-activation`` is ``false`` in
       ``xfce4-screensaver.xml``.
   * - Lock screen missing on a reboot
     - Confirm that the XFCE session was started through LXDM and not by
       autologin.

Security Notes
==============

* Do not add ``nullok`` to the screensaver PAM configuration, and do not set
  blank passwords on accounts used for normal operation.
* Do not weaken PAM as a testing shortcut. Use an approved test account.
* Session locking protects only the XFCE desktop. It does not protect the LXDM
  login screen or a console session.
* Keep the firewall enabled during setup, following the target's approved
  policy.
