=====================
Desktop Manager Setup
=====================

NI Linux Real-Time uses LXDM, a display manager, to start the XFCE desktop for
the embedded UI. LXDM is included in the NI Linux Real-Time 2027 Q1 Base
System Image (BSI) and later releases.

Enable or Disable the Embedded UI
=================================

The embedded UI must be enabled to use the desktop manager. Connect a display
and input devices to a target that supports the embedded UI, and connect the
target to NI Hardware Manager. Enable Embedded UI as follows:

1. In NI Hardware Manager, select the target and open **Edit System Settings**.
2. Select **Embedded UI** to enable it, or unselect the option to disable it.
3. Save the settings and restart the target when prompted.

Login and Logout
================

By default, the BSI configures LXDM to log in automatically as ``lvuser``, so
the login screen is skipped and the XFCE desktop opens directly. To enable
secure login functionality, comment out the active
``autologin=lvuser`` line in ``/etc/lxdm/lxdm.conf`` and restart the target.

LXDM displays a login screen when authentication is required:

.. image:: media/lxdm-login.png
   :alt: LXDM login screen

Enter the username and password for an account permitted on the target to
start its XFCE desktop session:

.. image:: media/xfce-desktop.png
   :alt: XFCE desktop after login

To log out, give the desktop focus, then press **Alt+F4**. When prompted,
select **Log Out** and confirm.
LXDM then returns to the login screen.
