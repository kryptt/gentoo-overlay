# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit desktop optfeature shell-completion systemd xdg

DESCRIPTION="Desktop shell for Wayland compositors built with Qt Quick and Go"
HOMEPAGE="https://github.com/duxlabs-dev/dux-shell"

SRC_URI="
	https://github.com/duxlabs-dev/${PN}/releases/download/v${PV}/dms-source.tar.gz -> dms-source-${PV}.tar.gz
	https://github.com/duxlabs-dev/${PN}/releases/download/v${PV}/dms-cli-${PV}.tar.gz
"
S="${WORKDIR}/DankMaterialShell-${PV}"

LICENSE="MIT"
SLOT="0"
KEYWORDS="~amd64"
IUSE="cups"

RDEPEND="
	dev-qt/qtbase:6[dbus,opengl,vulkan,wayland,widgets]
	dev-qt/qtdeclarative:6[opengl,vulkan]
	dev-qt/qtmultimedia:6[dbus,opengl,vulkan,wayland]
	dev-qt/qtshadertools:6
	dev-qt/qtwayland:6
	gui-libs/dux-qt-runtime
	kde-frameworks/kimageformats
	sys-apps/accountsservice
	sys-apps/xdg-desktop-portal-gtk[wayland]
	sys-auth/polkit
	sys-power/upower
	cups? ( net-print/cups-pk-helper )
"
BDEPEND=">=dev-lang/go-1.27.3"

PATCHES=("${FILESDIR}/${PN}-2.0.0-no-strip.patch")

src_unpack() {
	unpack dms-source-${PV}.tar.gz
	unpack dms-cli-${PV}.tar.gz
	mv "${WORKDIR}/dms-cli-${PV}/vendor" "${S}/core" || die
}

src_compile() {
	# core/Makefile defines GOFLAGS itself; an exported GOFLAGS breaks go.
	export GOCACHE="${T}/go-cache"
	export GOTOOLCHAIN=local

	emake -C core VERSION="${PV}" QTRUNTIME=0 dist DIST_OSES=linux

	local bin="core/bin/dms-linux-${ARCH}"
	"${bin}" completion bash > dms-bashcomp || die
	"${bin}" completion zsh > dms-zshcomp || die
	"${bin}" completion fish > dms-fishcomp || die
}

src_install() {
	newbin "core/bin/dms-linux-${ARCH}" dms

	newbashcomp dms-bashcomp dms
	newzshcomp dms-zshcomp _dms
	newfishcomp dms-fishcomp dms.fish

	systemd_douserunit assets/systemd/dms.service

	domenu \
		assets/dms-open.desktop \
		assets/dev.duxlabs.shell.desktop \
		assets/dev.duxlabs.shell.notepad.desktop
	doicon -s scalable assets/dev.duxlabs.shell.svg

	insinto /usr/share/polkit-1/rules.d
	doins assets/polkit/dev.duxlabs.shell.rules

	dodoc README.md
}

pkg_postinst() {
	xdg_pkg_postinst
	optfeature_header "Optional programs for extra features:"
	optfeature "Plugin dependency helper" app-misc/jq
	optfeature "Audio visualizer" media-sound/cava
	optfeature "I2C monitor brightness control" app-misc/ddcutil
	optfeature "Power profile options" sys-power/power-profiles-daemon
	optfeature "Volume & Speaker control" media-video/wireplumber
	optfeature "Bluetooth & file transfer" net-wireless/bluez
	optfeature "Calendar integration" app-misc/khal
	optfeature "Fingerprint unlock notifier" sys-auth/fprintd
	optfeature "Wallpaper based colorscheme" x11-misc/matugen
	optfeature "Wifi & Ethernet connection" net-misc/networkmanager
	optfeature "Greeter configuration" gui-apps/dms-greeter
	optfeature "Launcher file search" dux-desktop/dux-search
	optfeature "File manager and portal file chooser" dux-desktop/dux-files
	optfeature "Global shortcuts dialog on niri" sys-apps/xdg-desktop-portal-gnome
	optfeature "Qt application theming" gui-apps/qt6ct
}
