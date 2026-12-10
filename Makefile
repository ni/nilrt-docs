
.DEFAULT_GOAL := all

# DIRECTORIES
srcdir = docs/source


# BINARIES
export MAKE ?= make
export PYTHON ?= python3
export SPHINXBUILD = $(PYTHON) -m sphinx
export TAR ?= tar

export SPHINXOPTS ?= --fail-on-warning --keep-going


# ==============================================================================
# REAL TARGETS
# ==============================================================================

opkg_intro_dist = $(srcdir)/opkg/source_files/opkg-intro.tar.gz
$(opkg_intro_dist) : $(shell find $(srcdir)/opkg/source_files/opkg-intro/ -type f)
	$(TAR) -czf $@ -C $(@D) opkg-intro/


dkms_opkg_dist = $(srcdir)/opkg/source_files/dkms-opkg.tar.gz
$(dkms_opkg_dist) : $(shell find $(srcdir)/opkg/source_files/dkms-opkg/ -type f)
	$(TAR) -czf $@ -C $(@D) dkms-opkg/


# Git does not track empty directories, so create the template's empty
# build/ and src/ directories before packing it.
define pack_vscode_template
	mkdir -p $(@D)/$(@F:.tar.gz=)/build $(@D)/$(@F:.tar.gz=)/src
	$(TAR) -czf $@ -C $(@D) $(@F:.tar.gz=)/
endef

x64_template_dist = $(srcdir)/cross_compile/source_files/NI_Linux_RT_x64_Template.tar.gz
$(x64_template_dist) : $(shell find $(srcdir)/cross_compile/source_files/NI_Linux_RT_x64_Template/ -type f)
	$(pack_vscode_template)


armv7_template_dist = $(srcdir)/cross_compile/source_files/NI_Linux_RT_ARMv7_Template.tar.gz
$(armv7_template_dist) : $(shell find $(srcdir)/cross_compile/source_files/NI_Linux_RT_ARMv7_Template/ -type f)
	$(pack_vscode_template)


OBJ = \
	$(opkg_intro_dist) \
	$(dkms_opkg_dist) \
	$(x64_template_dist) \
	$(armv7_template_dist)


# ==============================================================================
# PHONY TARGETS
# ==============================================================================

all : $(OBJ)
	$(MAKE) -C docs html
.PHONY : all


clean :
	rm -rf $(OBJ)
	$(MAKE) -C docs clean
.PHONY : clean


linkcheck : all
	$(MAKE) -C docs linkcheck
.PHONY : linkcheck


lint : linkcheck
.PHONY : lint
