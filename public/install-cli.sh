#!/bin/sh
# Install the mdex CLI from https://github.com/leandrocp/mdex_cli
#
#   curl -fsSL https://mdelixir.dev/install-cli.sh | sh
#
# Environment variables:
#   MDEX_VERSION      Release to install, such as "0.1.0" (default: latest)
#   MDEX_INSTALL_DIR  Where to put the binary (default: $HOME/.local/bin)

set -eu

REPO="https://github.com/leandrocp/mdex_cli"
INSTALL_DIR="${MDEX_INSTALL_DIR:-$HOME/.local/bin}"

say() { printf 'mdex: %s\n' "$*"; }
fail() {
	printf 'mdex: error: %s\n' "$*" >&2
	exit 1
}

case "$(uname -s)" in
	Darwin) os=darwin ;;
	Linux) os=linux ;;
	*) fail "unsupported OS $(uname -s); download a binary from $REPO/releases" ;;
esac

case "$(uname -m)" in
	x86_64 | amd64) arch=x86_64 ;;
	arm64 | aarch64) arch=aarch64 ;;
	*) fail "unsupported CPU $(uname -m); download a binary from $REPO/releases" ;;
esac

# An x86_64 shell under Rosetta 2 reports x86_64 on Apple silicon; use the native build.
if [ "$os" = darwin ] && [ "$arch" = x86_64 ] && [ "$(sysctl -n hw.optional.arm64 2>/dev/null)" = 1 ]; then
	arch=aarch64
fi

asset="mdex-$arch-$os.tar.gz"
if [ -n "${MDEX_VERSION:-}" ]; then
	base="$REPO/releases/download/v${MDEX_VERSION#v}"
else
	base="$REPO/releases/latest/download"
fi

if command -v curl >/dev/null 2>&1; then
	download() { curl -fsSL --proto '=https' --tlsv1.2 -o "$2" "$1"; }
elif command -v wget >/dev/null 2>&1; then
	download() { wget -q -O "$2" "$1"; }
else
	fail "curl or wget is required"
fi

if command -v sha256sum >/dev/null 2>&1; then
	sha256() { sha256sum "$1" | cut -d ' ' -f 1; }
elif command -v shasum >/dev/null 2>&1; then
	sha256() { shasum -a 256 "$1" | cut -d ' ' -f 1; }
else
	fail "sha256sum or shasum is required to verify the download"
fi

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT INT TERM

say "downloading $base/$asset"
download "$base/$asset" "$tmp/$asset" || fail "could not download $base/$asset"
download "$base/mdex-$arch-$os.sha256" "$tmp/$asset.sha256" || fail "could not download the checksum for $asset"

expected="$(cut -d ' ' -f 1 <"$tmp/$asset.sha256")"
actual="$(sha256 "$tmp/$asset")"
if [ -z "$expected" ] || [ "$expected" != "$actual" ]; then
	fail "checksum mismatch for $asset (expected $expected, got $actual)"
fi

tar -xzf "$tmp/$asset" -C "$tmp" mdex || fail "could not extract $asset"

mkdir -p "$INSTALL_DIR" || fail "could not create $INSTALL_DIR; set MDEX_INSTALL_DIR to a writable directory"
# Install through a temporary name so a running mdex is replaced atomically.
if ! { cp "$tmp/mdex" "$INSTALL_DIR/.mdex.tmp" && chmod 755 "$INSTALL_DIR/.mdex.tmp" && mv -f "$INSTALL_DIR/.mdex.tmp" "$INSTALL_DIR/mdex"; }; then
	fail "could not write to $INSTALL_DIR; set MDEX_INSTALL_DIR to a writable directory"
fi

say "installed $("$INSTALL_DIR/mdex" --version) to $INSTALL_DIR/mdex"

case ":$PATH:" in
	*":$INSTALL_DIR:"*) ;;
	*) say "add $INSTALL_DIR to your PATH, for example: export PATH=\"$INSTALL_DIR:\$PATH\"" ;;
esac
