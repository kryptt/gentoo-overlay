# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit desktop optfeature shell-completion xdg

DESCRIPTION="Text and document editor for the Dux desktop"
HOMEPAGE="https://github.com/duxlabs-dev/dux-edit"
SRC_URI="https://github.com/duxlabs-dev/${PN}/releases/download/v${PV}/dedit-${PV}.tar.gz"
S="${WORKDIR}/dedit-${PV}"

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

	core/bin/dedit completion bash > dedit.bash || die
	core/bin/dedit completion zsh > _dedit || die
	core/bin/dedit completion fish > dedit.fish || die
}

src_install() {
	dobin core/bin/dedit

	newbashcomp dedit.bash dedit
	newzshcomp _dedit _dedit
	newfishcomp dedit.fish dedit.fish

	domenu assets/dev.duxlabs.edit.desktop
	doicon -s scalable assets/dev.duxlabs.edit.svg

	insinto /usr/share/metainfo
	doins assets/dev.duxlabs.edit.metainfo.xml

	insinto /usr/share/polkit-1/actions
	doins assets/dev.duxlabs.edit.policy

	dodoc README.md
}

pkg_postinst() {
	xdg_pkg_postinst
	optfeature_header "Optional programs for extra features:"
	optfeature "Spell checking" app-text/hunspell
	optfeature "Root file operations" sys-auth/polkit
}
