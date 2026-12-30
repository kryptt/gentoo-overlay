# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit desktop optfeature shell-completion systemd xdg

DESCRIPTION="Calendar application for the Dux desktop"
HOMEPAGE="https://github.com/duxlabs-dev/dux-calendar"
SRC_URI="https://github.com/duxlabs-dev/${PN}/releases/download/v${PV}/dankcalendar-${PV}.tar.gz"
S="${WORKDIR}/dankcalendar-${PV}"

LICENSE="MIT"
SLOT="0"
KEYWORDS="~amd64"

RDEPEND="
	app-crypt/libsecret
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

	core/bin/dcal completion bash > dcal.bash || die
	core/bin/dcal completion zsh > _dcal || die
	core/bin/dcal completion fish > dcal.fish || die
}

src_install() {
	dobin core/bin/dcal

	newbashcomp dcal.bash dcal
	newzshcomp _dcal _dcal
	newfishcomp dcal.fish dcal.fish

	systemd_douserunit assets/systemd/dcal.service

	domenu assets/dev.duxlabs.calendar.desktop
	doicon -s scalable assets/dev.duxlabs.calendar.svg

	insinto /usr/share/metainfo
	doins assets/dev.duxlabs.calendar.metainfo.xml

	dodoc README.md
}

pkg_postinst() {
	xdg_pkg_postinst
	optfeature_header "Optional programs for extra features:"
	optfeature "System keyring for OAuth tokens" gnome-base/gnome-keyring
}
