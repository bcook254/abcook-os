#!/usr/bin/bash

set -oeux pipefail

dnf5 -y copr enable sharpenedblade/t2linux

KERNEL_PKGS=(kernel kernel-{core,modules,modules-core,modules-extra,tools-libs,tools})

for pkg in "${KERNEL_PKGS[@]}"; do
    rpm --erase $pkg --nodeps
done

# some files in here are not owned by any of the kernel-* pacakges
rm -rf /usr/lib/modules

# create shims to bypass kernel install triggering dracut/rpm-ostree
# seems to be minimal impact, but allows progress on build
cd /usr/lib/kernel/install.d \
&& mv 05-rpmostree.install 05-rpmostree.install.bak \
&& mv 50-dracut.install 50-dracut.install.bak \
&& printf '%s\n' '#!/bin/sh' 'exit 0' > 05-rpmostree.install \
&& printf '%s\n' '#!/bin/sh' 'exit 0' > 50-dracut.install \
&& chmod +x 05-rpmostree.install 50-dracut.install

dnf5 install -y \
    --repo=copr:copr.fedorainfracloud.org:sharpenedblade:t2linux \
    "${KERNEL_PKGS[@]}"

# restore kernel install
mv -f 05-rpmostree.install.bak 05-rpmostree.install \
&& mv -f 50-dracut.install.bak 50-dracut.install
cd -

dnf5 versionlock add kernel kernel-core kernel-modules kernel-modules-core kernel-modules-extra

dnf5 install -y \
    t2linux-config \
    t2linux-scripts \
    t2fanrd
