=======================================================
Checking for and Installing Software Updates with opkg
=======================================================

.. contents:: Table of Contents
   :depth: 2
   :local:

Introduction
============

NI Linux Real-Time (NILRT) installs software from package feeds hosted by NI.
NI can publish updated versions of packages to the feeds of an existing
release, for example to fix a critical security vulnerability. Regularly
checking for and installing these updates keeps a system's software current.

This page describes how to use ``opkg`` to check for updated packages and
install them.

.. note::
   Package updates keep the software of the installed NILRT release current.
   Not all fixes are published as package updates. Some security fixes are only
   available in a newer NILRT release. To move a system to a new NILRT release,
   install the new base system image with NI MAX, NI Package Manager, or
   SystemLink. Refer to the
   :doc:`../policies/security_response_policy` for information about NI's
   security response policy.

Requirements
============

- The system has a base system image installed and is booted into run mode.
- The system can access the package feeds over the network. The default
  configuration refers to NI-provided feeds hosted on ``download.ni.com``.
- You are logged in to the system as a user with root permissions (for example,
  over SSH).

Checking for Updates
====================

First, update the list of available packages:

.. code:: bash

   opkg update

``opkg update`` only updates the list of available packages. It does not
install or change any software.

.. note::
   ``opkg`` verifies the signature of each feed before using it. If
   ``opkg update`` reports a signature error, the signing keys on the system
   may be out of date. Refer to :doc:`../opkg-keyrings/opkg-keyrings_index`.

Then list the installed packages that have a newer version available:

.. code:: bash

   opkg list-upgradable

Each line shows the package name, the installed version, and the available
version:

.. code:: text

   openssl - 3.5.9-r0.6 - 3.5.9-r0.13
   busybox-udhcpc - 1.37.0-r0.83 - 1.37.0-r0.89

If the command prints nothing, all installed packages are up to date.

To check a single package:

.. code:: bash

   opkg list-upgradable | grep openssl

.. note::
   ``opkg list-upgradable`` uses the package list downloaded by the last
   ``opkg update`` operation. Run ``opkg update`` first to get up-to-date
   results.

Installing Updates
==================

To preview what an upgrade would do without changing the system, run:

.. code:: bash

   opkg upgrade --noaction

To install all available updates:

.. code:: bash

   opkg upgrade

To install updates only for specific packages:

.. code:: bash

   opkg upgrade openssl openssl-conf

After the upgrade operation finishes, check the output for errors. Updates to
components that were already in use by the running system might not take
effect until after a reboot:

.. code:: bash

   reboot

.. note::
   Upgrading packages can change the behavior of software on the system. Test
   updates on a non-production system before applying them to production
   systems.

Troubleshooting
===============

**opkg update fails to download the package lists:** Verify that the system
has network access to the feeds and can resolve their host names. Some networks
require a proxy. To configure one, create a file such as
``/etc/opkg/proxy.conf`` with the following content, replacing the address and
port with those of your proxy:

.. code:: text

   option http_proxy http://proxy.example.com:8080
   option https_proxy http://proxy.example.com:8080

If the proxy requires authentication, also add the ``proxy_user`` and
``proxy_passwd`` options. To bypass the proxy for some hosts, add the
``no_proxy`` option with a comma-separated list of domains, such as:

.. code:: text

   option proxy_user myuser
   option proxy_passwd mypassword
   option no_proxy example.com,example.org

Then run ``opkg update`` again.

**opkg update reports a signature error:** Update the signing keys as described
in :doc:`../opkg-keyrings/opkg-keyrings_index`, then run ``opkg update`` again.

**An upgrade fails while configuring a package:** Review the error in the
``opkg`` output. After resolving the error, run ``opkg configure`` to finish
configuring any packages that were installed but not configured. Finally, run
``opkg upgrade`` again.

Additional Resources
====================

- :doc:`opkg_intro` - Building and distributing your own packages with
  ``opkg``.
- :doc:`../opkg-keyrings/opkg-keyrings_index` - Upgrading the feed signing
  keys.
- :doc:`../policies/security_response_policy` - How NI handles security
  vulnerabilities in NILRT.
