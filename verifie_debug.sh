#!/bin/bash
# Lot 7 : CODE /DEBUG. A lancer apres compile_tout.sh. Verifie, pour chaque cible que l'on sait executer, que
# l'exception non rattrapee de tests_TLALOC/site1.ada est annoncee avec son fichier et sa ligne, et que
# addr2line retrouve une ligne par les sections DWARF.
#	./verifie_debug.sh

[ -n "$BASH_VERSION" ] || exec bash "$0" "$@"
set -eE
trap 'echo ; echo "ECHEC : $BASH_COMMAND"' ERR

cd "$(dirname "$0")/bin"
ulimit -s 1048576
PROJET=$(mktemp -d)
mkdir $PROJET/ADA__LIB
SOURCE=$(cd ../tests_TLALOC ; pwd)/site1.ada
RUNTIME=$(cd ../PROJECTS/runtime ; pwd)
ATTENDU="EXCEPTION NON RATTRAPEE : CONSTRAINT_ERROR (site1.ada:32)"

essai () {											# options, executable, emulateur
  echo "=== MAKE $1"
  ./TLALOC.x86exe > $PROJET/journal << FIN
PROJECT $PROJET
PARENT $RUNTIME
LOAD $SOURCE
MAKE $1 SITE1
FIN
  chmod u+x $PROJET/ADA__LIB/$2
  $3 $PROJET/ADA__LIB/$2 > $PROJET/sortie || true
  tail -1 $PROJET/sortie
  [ "$(tail -1 $PROJET/sortie)" = "$ATTENDU" ]
  if command -v addr2line readelf > /dev/null ; then
    ADR=$(readelf -sW $PROJET/ADA__LIB/$2 | awk '/site1__zero/ { print $2 ; exit }')
    LIEU=$(addr2line -e $PROJET/ADA__LIB/$2 $ADR)
    echo "site1.zero : $LIEU"
    [ "$LIEU" = "$SOURCE:14" ]
  fi
}

essai "/DEBUG" SITE1.x86exe
essai "/DEBUG /OPTIMIZE" SITE1.x86exe
if command -v qemu-aarch64 > /dev/null ; then essai "/DEBUG /TARGET_CPU=ARM64"   SITE1.arm64exe   qemu-aarch64 ; fi
if command -v qemu-riscv64 > /dev/null ; then essai "/DEBUG /TARGET_CPU=RISCV64" SITE1.riscv64exe qemu-riscv64 ; fi
rm -rf $PROJET

echo
echo "DEBUG : TOUT EST COMME ATTENDU"
