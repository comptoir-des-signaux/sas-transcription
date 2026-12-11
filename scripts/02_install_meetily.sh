#!/usr/bin/env bash
# sas-transcription - Task 3 : installe le paquet Meetily CUDA (.deb durable).
set -euo pipefail
DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$DIR/lib/common.sh"

# Par defaut on cherche le paquet dans artefacts/ (non versionne). Surcharger via SAS_DEB.
# Ce depot ne redistribue pas le binaire : voir la section "Obtenir le .deb" du TUTORIEL.
DEB="${SAS_DEB:-$DIR/../artefacts/meetily_0.4.0_amd64_CUDA.deb}"
[ -f "$DEB" ] || die "Paquet .deb introuvable : $DEB
  -> place le .deb dans artefacts/ ou passe SAS_DEB=<chemin>.
  -> pour l'obtenir : compile Meetily depuis les sources (voir TUTORIEL, section 'Obtenir le .deb')."

# Conflit connu (Ubuntu 26.04) : le .deb embarque /usr/bin/ffmpeg, deja fourni par le paquet
# ffmpeg du systeme ; dpkg refuse alors l'installation. On reconstruit le .deb sans son ffmpeg
# (Meetily utilise celui du systeme), plutot que d'ecraser le fichier d'un autre paquet.
if dpkg-query -W -f='${Status}' ffmpeg 2>/dev/null | grep -q 'install ok installed' \
   && dpkg-deb -c "$DEB" | grep -E ' (\./)?usr/bin/ffmpeg$' >/dev/null; then
  REPACK="${DEB%.deb}_sans-ffmpeg.deb"
  if [ ! -s "$REPACK" ]; then
    log "ffmpeg du systeme present : reconstruction du paquet sans son ffmpeg -> $REPACK"
    TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT
    dpkg-deb -R "$DEB" "$TMP/pkg"
    rm "$TMP/pkg/usr/bin/ffmpeg"
    sed -i '\#usr/bin/ffmpeg$#d' "$TMP/pkg/DEBIAN/md5sums"
    sed -i 's/^Version: .*/&+sasffmpeg1/; s/^Depends: .*/&, ffmpeg/' "$TMP/pkg/DEBIAN/control"
    dpkg-deb --root-owner-group -Zzstd -b "$TMP/pkg" "$REPACK" >/dev/null
  fi
  DEB="$REPACK"
fi

log "Installation du paquet meetily depuis $DEB"
sudo apt-get install -y "$DEB" \
  || die "apt a refuse le paquet : lis le message ci-dessus (conflit de fichier, dependance)."

command -v meetily >/dev/null || die "/usr/bin/meetily absent apres installation."
log "meetily installe : $(command -v meetily)"
