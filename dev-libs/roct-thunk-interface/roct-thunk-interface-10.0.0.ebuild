# Copyright 1999-2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

# ROCm 7.14 is built by TheRock; components are no longer tagged "rocm-${PV}".
ROCM_TAG="therock-10.0"

ROCM_SKIP_GLOBALS=1
inherit cmake flag-o-matic linux-info rocm

if [[ ${PV} == *9999 ]] ; then
	EGIT_SUBMODULES=()
	EGIT_REPO_URI="https://github.com/ROCm/rocm-systems.git"
	inherit git-r3
	S="${WORKDIR}/${P}/projects/rocr-runtime/libhsakmt"
else
	SRC_URI="https://github.com/ROCm/rocm-systems/releases/download/${ROCM_TAG}/rocr-runtime.tar.gz -> ${P}.tar.gz"
	S="${WORKDIR}/rocr-runtime/libhsakmt"
	KEYWORDS="~amd64"
fi

DESCRIPTION="Radeon Open Compute Thunk Interface"
HOMEPAGE="https://github.com/ROCm/rocm-systems/tree/develop/projects/rocr-runtime/libhsakmt"
CONFIG_CHECK="~HSA_AMD ~HMM_MIRROR ~ZONE_DEVICE ~DRM_AMDGPU ~DRM_AMDGPU_USERPTR"
LICENSE="MIT"
SLOT="0/$(ver_cut 1-2)"

RDEPEND="
	sys-process/numactl
	x11-libs/libdrm[video_cards_amdgpu]
"
DEPEND="${RDEPEND}
	test? (
		sys-devel/llvm-roc
		dev-cpp/gtest
	)"

IUSE="test"
RESTRICT="!test? ( test )"

CMAKE_BUILD_TYPE=Release

PATCHES=(
	"${FILESDIR}/${PN}-7.14.0-functions.patch"
	"${FILESDIR}/${PN}-7.14.0-extsem-visibility.patch"
	"${FILESDIR}/${PN}-10.0.0-gfx1010-cwsr.patch"
	"${FILESDIR}/kfdtest-6.1.0-skipIPCtest.patch"
	"${FILESDIR}/kfdtest-6.2.4-fix-llvm-header.patch"
)

test_wrapper() {
	local S="$1"
	shift 1
	local CMAKE_USE_DIR="${S}"
	local BUILD_DIR="${S}_build"
	cd "${S}" || die
	"$@"
}

src_prepare() {
	sed -e "s/get_version ( \"1.0.0\" )/get_version ( \"${PV}\" )/" -i CMakeLists.txt || die

	# https://github.com/ROCm/ROCR-Runtime/issues/263
	sed -e "s/\${HSAKMT_TARGET} STATIC/\${HSAKMT_TARGET}/" -i CMakeLists.txt || die

	cmake_src_prepare
}

src_configure() {
	# QA warnings
	append-cxxflags -Wno-unused-value

	local mycmakeargs=(
		-DCMAKE_INSTALL_PREFIX="${EPREFIX}/usr"
		-DBUILD_SHARED_LIBS=ON
		-DCMAKE_DISABLE_FIND_PACKAGE_NUMA=ON # skip warning - will use find_library anyways
	)
	cmake_src_configure

	if use test; then
		# ODR violations (bug #956958)
		filter-lto

		# kfdtest assembles shaders with LLVM MC; use the same fork the
		# rest of the ROCm stack is built against.
		mycmakeargs+=( -DCMAKE_PREFIX_PATH="${EPREFIX}/usr/lib/llvm/roc" )
		export PATH="${EPREFIX}/usr/lib/llvm/roc/bin:${PATH}"
		export LIBHSAKMT_PATH="${BUILD_DIR}"
		test_wrapper "${S}/tests/kfdtest" cmake_src_configure
	fi
}

src_compile() {
	cmake_src_compile
	if use test; then
		LIBRARY_PATH="${BUILD_DIR}" test_wrapper "${S}/tests/kfdtest" cmake_src_compile
	fi
}

src_install() {
	cmake_src_install
	# therock-10.0's rocr-runtime amd_core_dump.cpp includes
	# hsakmt/linux/kfd_ioctl.h, but the CMake install excludes linux/.
	insinto /usr/include/hsakmt/linux
	doins include/hsakmt/linux/*.h
}

src_test() {
	check_amdgpu
	cd "${S}/tests/kfdtest_build/" || die
	# Bug: https://github.com/ROCm/rocm-systems/issues/3635
	local skipped_tests=(
		KFDMemoryTest.LargestSysBufferTest   # OOMs with gfx1151
		KFDMemoryTest.LargestVramBufferTest  # OOMs with gfx1151
		KFDMemoryTest.BigSysBufferStressTest # OOMs with gfx1151
		KFDQMTest.mGPUShareBO                # wants at least two GPUs?
		KFDPCSamplingTest.*                  # gfx1151: no pc sampling?
		KFDQMTest.QueueLatency               # gfx1151: fails (issues with iGPU clock?)
	)
	local IFS=:
	./run_kfdtest.sh -e "${skipped_tests[*]}" || die
}
