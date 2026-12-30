# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit cmake toolchain-funcs

DESCRIPTION="Quickshell QML runtime as a shared library for Dux apps"
HOMEPAGE="https://github.com/duxlabs-dev/dux-qt-runtime"
SRC_URI="https://github.com/duxlabs-dev/${PN}/archive/refs/tags/v${PV}.tar.gz -> ${P}.tar.gz"
S="${WORKDIR}/${PN}-${PV}"

LICENSE="LGPL-3"
SLOT="0"
KEYWORDS="~amd64"

IUSE="
	jemalloc +sockets
	+wayland +layer-shell +session-lock +toplevel-management
	+hyprland +screencopy +render-control
	+X +i3
	+tray +pipewire +mpris +pam +policykit +greetd +upower +notifications
	+bluetooth +networkmanager +crash-handler
"
REQUIRED_USE="
	layer-shell? ( wayland )
	session-lock? ( wayland )
	toplevel-management? ( wayland )
	hyprland? ( wayland )
	screencopy? ( wayland )
	render-control? ( wayland )
	i3? ( X )
"

RDEPEND="
	dev-qt/qtbase:6=[dbus,opengl,vulkan,widgets]
	dev-qt/qtdeclarative:6=[opengl,vulkan]
	dev-qt/qtsvg:6=
	x11-libs/libdrm
	x11-libs/libxkbcommon
	jemalloc? ( dev-libs/jemalloc )
	wayland? (
		dev-libs/wayland
		dev-qt/qtbase:6=[wayland]
		dev-qt/qtwayland:6=
	)
	screencopy? ( media-libs/mesa )
	render-control? ( media-libs/mesa )
	X? ( x11-libs/libxcb )
	pipewire? ( media-video/pipewire:= )
	pam? ( sys-libs/pam )
	policykit? (
		dev-libs/glib
		sys-auth/polkit
	)
	bluetooth? ( net-wireless/bluez )
	networkmanager? ( net-misc/networkmanager )
"
DEPEND="${RDEPEND}"
BDEPEND="
	dev-cpp/cli11
	dev-qt/qtshadertools:6
	dev-util/spirv-tools
	virtual/pkgconfig
	screencopy? ( dev-util/vulkan-headers )
	render-control? ( dev-util/vulkan-headers )
	wayland? (
		>=dev-libs/wayland-protocols-1.41
		dev-util/wayland-scanner
	)
	crash-handler? ( dev-cpp/cpptrace[unwind] )
"

PATCHES=("${FILESDIR}/${P}-strict-aliasing.patch")
DOCS=( README.md UPSTREAM.md changelog/ )

src_configure() {
	if tc-ld-is-mold; then
		ewarn "Using mold as a linker for dux-qt-runtime may cause runtime issues"
		tc-ld-force-bfd
	fi

	local mycmakeargs=(
		-DCMAKE_INSTALL_LIBDIR="$(get_libdir)"
		-DDISTRIBUTOR="Gentoo"
		-DGIT_REVISION="v${PV}"
		-DCRASH_HANDLER=$(usex crash-handler)
		-DUSE_JEMALLOC=$(usex jemalloc)
		-DSOCKETS=$(usex sockets)
		-DWAYLAND=$(usex wayland)
		-DWAYLAND_WLR_LAYERSHELL=$(usex layer-shell)
		-DWAYLAND_SESSION_LOCK=$(usex session-lock)
		-DWAYLAND_TOPLEVEL_MANAGEMENT=$(usex toplevel-management)
		-DWAYLAND_RENDER_CONTROL=$(usex render-control)
		-DHYPRLAND=$(usex hyprland)
		-DHYPRLAND_IPC=$(usex hyprland)
		-DHYPRLAND_GLOBAL_SHORTCUTS=$(usex hyprland)
		-DHYPRLAND_FOCUS_GRAB=$(usex hyprland)
		-DHYPRLAND_SURFACE_EXTENSIONS=$(usex hyprland)
		-DSCREENCOPY=$(usex screencopy)
		-DSCREENCOPY_ICC=$(usex screencopy)
		-DSCREENCOPY_WLR=$(usex screencopy)
		-DSCREENCOPY_HYPRLAND_TOPLEVEL=$(usex screencopy)
		-DX11=$(usex X)
		-DI3=$(usex i3)
		-DI3_IPC=$(usex i3)
		-DSERVICE_STATUS_NOTIFIER=$(usex tray)
		-DSERVICE_PIPEWIRE=$(usex pipewire)
		-DSERVICE_MPRIS=$(usex mpris)
		-DSERVICE_PAM=$(usex pam)
		-DSERVICE_POLKIT=$(usex policykit)
		-DSERVICE_GREETD=$(usex greetd)
		-DSERVICE_UPOWER=$(usex upower)
		-DSERVICE_NOTIFICATIONS=$(usex notifications)
		-DBLUETOOTH=$(usex bluetooth)
		-DNETWORK=$(usex networkmanager)
	)
	cmake_src_configure
}
