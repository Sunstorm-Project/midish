#!/bin/bash
PKG_CODE="SSTmdish"
VERSION="1.4.1"
URL="https://www.midish.org/midish-1.4.1.tar.gz"
SHA256="7f96a9059497ccbd7b53df27b8a4989601b5e5e64863e5905571ac896d951aa7"

build_midish() {
    banner "Building: midish ${VERSION}"
    local dest="${STAGING}/midish"
    rm -rf "$dest" "${WORK}/midish-${VERSION}"

    download "${URL}" "${SOURCES}/midish-${VERSION}.tar.gz"
    verify_sha256 "${SOURCES}/midish-${VERSION}.tar.gz" "${SHA256}"
    cd "$WORK" && tar xf "${SOURCES}/midish-${VERSION}.tar.gz"
    cd "${WORK}/midish-${VERSION}"

    #
    # midish has a hand-written configure script (not autoconf).
    # On non-Linux/non-OpenBSD, it defaults to the raw MIDI backend
    # (mdep_raw.c) which uses plain open/read/write/poll on a device
    # node — exactly what we need for bppmidi's /dev/bppmidi0.
    #
    # The configure script supports CC=, CFLAGS=, LDFLAGS= as env vars.
    #
    # Solaris 7 notes:
    #   - CLOCK_MONOTONIC provided by libsolcompat (maps to gethrtime)
    #   - Needs -lsocket -lnsl for networking
    #

    log "  Configuring midish..."
    # NOTE: -D__EXTENSIONS__ is already in COMMON_CFLAGS — no need to
    # repeat it here.  Setting it twice is a workaround that masks the
    # fact that COMMON_CFLAGS is the source of truth for compiler flags.
    # midish has a custom (non-autotools) configure that only understands
    # CC, CFLAGS, LDFLAGS — not CPPFLAGS or LIBS.  Pack everything into
    # the variables it knows about.
    ./configure \
        --prefix="${PREFIX}" \
        --disable-alsa \
        --disable-sndio \
        CC="${CC}" \
        CFLAGS="${COMMON_CFLAGS} ${COMMON_CPPFLAGS}" \
        LDFLAGS="${COMMON_LDFLAGS} ${COMMON_LIBS}" \
        2>&1 | tee "${LOGS}/midish-configure.log"

    log "  Building midish..."
    logged_make "${LOGS}/midish-make.log" -j"${NPROC}"

    log "  Installing midish..."
    logged_make "${LOGS}/midish-install.log" install DESTDIR="${dest}"

    pkg_staging "${PKG_CODE}" "${VERSION}" "${dest}" "${PACKAGES_DIR}/midish"
}
