#!/usr/bin/env bash
# Compila mis programas desde GitHub y los deja en el perfil. Ejecutar antes de mkarchiso.
set -euo pipefail
(( EUID != 0 )) || { echo "Ejecutalo con tu usuario, sin sudo." >&2; exit 1; }

RAIZ=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
SKEL=$RAIZ/perfil/airootfs/usr/share/coronarch/skel
BIN=$SKEL/.local/bin
CACHE=${XDG_CACHE_HOME:-$HOME/.cache}/coronarch/cargo      # acelera las siguientes compilaciones
GITHUB=https://github.com/nightwolf2908

for c in git go cargo gcc; do
    command -v "$c" >/dev/null || { echo "Falta $c" >&2; exit 1; }
done
pkg-config --exists alsa || { echo "Falta alsa-lib (lo necesita ms)" >&2; exit 1; }

tmp=$(mktemp -d /var/tmp/coronarch.XXXXXX)      # en disco: /tmp esta en la RAM
trap 'rm -rf "$tmp"' EXIT
mkdir -p "$tmp/listos"

clonar() { echo "==> $1"; git clone -q --depth 1 "$GITHUB/$1.git" "$tmp/$1"; cd "$tmp/$1"; }

# -trimpath y --remap-path-prefix evitan que el binario guarde rutas de tu PC
compilar_go() {      # repo, nombre del binario, ldflags
    clonar "$1"
    go build -buildvcs=false -trimpath -ldflags "-s -w ${3:-}" -o "$tmp/listos/$2" .
}

compilar_rust() {    # repo, nombre del binario
    clonar "$1"
    RUSTFLAGS="--remap-path-prefix=$HOME=/build" \
        cargo build --release --locked --target-dir "$CACHE"
    install -m755 "$CACHE/release/$2" "$tmp/listos/$2"
}

compilar_go cotorra cotorra "-X main.VERSION=git"
compilar_go deepseek-cli deepseek
compilar_go password-manager pass

compilar_rust yt2mp3-cli yt2mp3
compilar_rust music-ms-binary ms
compilar_rust fe-binary fe

# Solo se copian si todos compilaron bien
install -d "$BIN"
install -m755 "$tmp"/listos/* "$BIN/"
# Funcion de fish: al salir de fe con q, la terminal se queda en la ultima carpeta
install -Dm644 "$tmp/fe-binary/fe.fish" "$SKEL/.config/fish/functions/fe.fish"
echo "==> Listos en $BIN"
ls -lh "$BIN"
