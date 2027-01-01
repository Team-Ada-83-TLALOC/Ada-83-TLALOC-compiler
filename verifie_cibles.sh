#!/bin/bash
# Lot 5 : le code produit pour ARM64 et RISCV64, verifie sous qemu. A lancer apres compile_tout.sh, dont les resultats
# (x86-64) servent de reference : un meme programme doit avoir le meme verdict sur les trois cibles.
#	./verifie_cibles.sh [nombre de taches paralleles, 8 par defaut] [cibles, "ARM64 RISCV64" par defaut]
# Il faut qemu-aarch64 et qemu-riscv64 (Debian, Ubuntu : paquet qemu-user). La serie B ne depend pas de la cible.

[ -n "$BASH_VERSION" ] || exec bash "$0" "$@"

JOBS=${1:-8}
CIBLES=${2:-"ARM64 RISCV64"}
ETAPE=""
set -eE
trap 'echo ; echo "ARRET A L ETAPE : $ETAPE" ; echo "  $BASH_COMMAND"' ERR

etape () {
  ETAPE="$1"
  echo
  echo "=== $ETAPE"
}

cd "$(dirname "$0")/acvc_campagne"
ulimit -s 1048576

for CIBLE in $CIBLES ; do
  CAMP=camp_$CIBLE
  rm -rf $CAMP
  etape "ACVC, $CIBLE, preparation"
  python3 campagne_acvc.py --campagne $CAMP prepare

  etape "ACVC, $CIBLE, SERIES A ET C"
  python3 campagne_acvc.py --serie a --campagne $CAMP lance --cible $CIBLE --jobs $JOBS --delai-exec 60
  python3 campagne_acvc.py --campagne $CAMP lance --cible $CIBLE --jobs $JOBS --delai-exec 60
  python3 compare_verdicts.py resultats_serie_C.tsv $CAMP/resultats.tsv

  cd ../booch_components
  rm -rf run_$CIBLE
  etape "CAMPAGNE BOOCH, $CIBLE"
  python3 campagne_booch.py --campagne run_$CIBLE prepare
  python3 campagne_booch.py --campagne run_$CIBLE lance --cible $CIBLE --jobs $JOBS --delai-exec 300 --delai-exec-memoire 1500 --delai-exec-taches 600 --delai-blocage 30
  python3 ../acvc_campagne/compare_verdicts.py resultats_booch.tsv run_$CIBLE/resultats_booch.tsv
  cd ../acvc_campagne
done

echo
echo "CIBLES $CIBLES : TOUTES LES ETAPES ONT ABOUTI"
