# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit go-module

DESCRIPTION="Icon theme generator that follows Material colors"
HOMEPAGE="https://github.com/duxlabs-dev/dux-icons"
SRC_URI="https://github.com/duxlabs-dev/${PN}/archive/refs/tags/v${PV}.tar.gz -> ${P}.tar.gz"
S="${WORKDIR}/${PN}-${PV}"

LICENSE="MIT Apache-2.0"
SLOT="0"
KEYWORDS="~amd64"

RDEPEND="x11-themes/hicolor-icon-theme"
BDEPEND=">=dev-lang/go-1.23"

src_install() {
	dobin bin/dux-icons
	dodoc LICENSE NOTICE README.md
}
