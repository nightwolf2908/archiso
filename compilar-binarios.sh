#!/usr/bin/env bash
# Compila mis programas desde GitHub y los deja en el perfil. Ejecutar antes de mkarchiso.
set -euo pipefail
(( EUID != 0 )) || { echo "Ejecutalo con tu usuario, sin sudo." >&2; exit 1; }

RAIZ=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
BIN=$RAIZ/perfil/airootfs/usr/share/coronarch/skel/.local/bin
GITHUB=https://github.com/nightwolf2908

for c in git go cargo gcc; do
    command -v "$c" >/dev/null || { echo "Falta $c" >&2; exit 1; }
done

tmp=$(mktemp -d /var/tmp/coronarch.XXXXXX)      # en disco: /tmp esta en la RAM
trap 'rm -rf "$tmp"' EXIT
mkdir -p "$tmp/listos"

clonar() { echo "==> $1"; git clone -q --depth 1 "$GITHUB/$1.git" "$tmp/$1"; cd "$tmp/$1"; }

# -trimpath y --remap-path-prefix evitan que el binario guarde rutas de tu PC
compilar_go() {      # repo, nombre del binario, ldflags
    clonar "$1"
    go build -buildvcs=false -trimpath -ldflags "-s -w ${3:-}" -o "$tmp/listos/$2" .
}

compilar_go cotorra cotorra "-X main.VERSION=git"
compilar_go deepseek-cli deepseek
compilar_go password-manager pass

clonar yt2mp3-cli
RUSTFLAGS="--remap-path-prefix=$HOME=/build --remap-path-prefix=$tmp=/build" \
    cargo build --release --locked --target-dir "$tmp/target"
install -m755 "$tmp/target/release/yt2mp3" "$tmp/listos/yt2mp3"

# Solo se copian si los cuatro compilaron bien
install -d "$BIN"
install -m755 "$tmp"/listos/* "$BIN/"
echo "==> Listos en $BIN"
ls -lh "$BIN"
