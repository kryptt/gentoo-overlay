# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit desktop optfeature shell-completion systemd xdg

DESCRIPTION="File manager for the Dux desktop"
HOMEPAGE="https://github.com/duxlabs-dev/dux-files"
SRC_URI="https://github.com/duxlabs-dev/${PN}/releases/download/v${PV}/dfiles-${PV}.tar.gz"
S="${WORKDIR}/dfiles-${PV}"

LICENSE="MIT"
SLOT="0"
KEYWORDS="~amd64"

RDEPEND="
	dev-qt/qtdeclarative:6
	gui-libs/dux-qt-runtime
"
BDEPEND=">=dev-lang/go-1.27.3"

src_prepare() {
	default
	# Portage strips binaries; keep debug info until then.
	sed -i 's/-s -w //g' core/Makefile || die
}

src_compile() {
	export GOCACHE="${T}/go-cache"
	export GOTOOLCHAIN=local

	emake -C core VERSION="${PV}" QTRUNTIME=0 build

	core/bin/dfiles completion bash > dfiles.bash || die
	core/bin/dfiles completion zsh > _dfiles || die
	core/bin/dfiles completion fish > dfiles.fish || die
}

src_install() {
	dobin core/bin/dfiles

	newbashcomp dfiles.bash dfiles
	newzshcomp _dfiles _dfiles
	newfishcomp dfiles.fish dfiles.fish

	systemd_douserunit assets/systemd/dfiles.service

	domenu assets/dev.duxlabs.files.desktop
	doicon -s scalable assets/dev.duxlabs.files.svg

	insinto /usr/share/metainfo
	doins assets/dev.duxlabs.files.metainfo.xml

	insinto /usr/share/polkit-1/actions
	doins assets/dev.duxlabs.files.policy

	insinto /usr/share/dbus-1/services
	doins \
		assets/dbus/dev.duxlabs.files.FileManager1.service \
		assets/dbus/org.freedesktop.impl.portal.desktop.dfiles.service

	insinto /usr/share/xdg-desktop-portal/portals
	doins assets/portal/dfiles.portal

	dodoc README.md
}

pkg_postinst() {
	xdg_pkg_postinst
	optfeature_header "Optional programs for extra features:"
	optfeature "Thumbnailer sandbox" sys-apps/bubblewrap
	optfeature "Video thumbnails" media-video/ffmpegthumbnailer
	optfeature "PDF thumbnails" app-text/poppler
	optfeature "Network shares and removable drives" gnome-base/gvfs
	optfeature "Devices sidebar" sys-fs/udisks
	optfeature "Root file operations" sys-auth/polkit
	optfeature "File chooser portal" sys-apps/xdg-desktop-portal
}
