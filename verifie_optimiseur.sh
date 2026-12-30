#!/bin/bash
# Lot 2 : CODE /OPTIMIZE verifie de bout en bout. A lancer apres compile_tout.sh, dont les resultats servent de
# reference. Le compilateur employe est lui-meme optimise, et tout ce qu'il produit l'est aussi.
#	./verifie_optimiseur.sh [nombre de taches paralleles, 8 par defaut]

[ -n "$BASH_VERSION" ] || exec bash "$0" "$@"

JOBS=${1:-8}
ETAPE=""
set -eE
trap 'echo ; echo "ARRET A L ETAPE : $ETAPE" ; echo "  $BASH_COMMAND"' ERR

etape () {
  ETAPE="$1"
  echo
  echo "=== $ETAPE"
}

cd "$(dirname "$0")/bin"
ulimit -s 1048576
LIB=../PROJECTS/tlaloc/ADA__LIB/TLALOC.x86exe

etape "TLALOC optimise, par TLALOC puis par lui-meme"
rm -f $LIB TLALOC_opt.x86exe
./TLALOC.x86exe <<< "CODE /PROJECT=../PROJECTS/tlaloc /OPTIMIZE TLALOC"
mv $LIB TLALOC_opt.x86exe
chmod u+x TLALOC_opt.x86exe
./TLALOC_opt.x86exe <<< "CODE /PROJECT=../PROJECTS/tlaloc /OPTIMIZE TLALOC"
cmp $LIB TLALOC_opt.x86exe
echo "POINT FIXE OPTIMISE : $(stat -c %s TLALOC.x86exe) octets -> $(stat -c %s TLALOC_opt.x86exe) octets"

etape "TLALOC optimise, sans l'option : le code ordinaire"
rm -f $LIB
./TLALOC_opt.x86exe <<< "CODE /PROJECT=../PROJECTS/tlaloc TLALOC"
cmp $LIB TLALOC.x86exe
rm -f $LIB
echo "IDENTIQUE A TLALOC.x86exe"

cd ../acvc_campagne
rm -rf camp_opt
etape "ACVC, preparation"
T1=""
if [ -f ../bin/T1.exe ] ; then T1="--t1 ../bin/T1.exe" ; fi
python3 campagne_acvc.py --campagne camp_opt prepare --tlaloc ../bin/TLALOC_opt.x86exe $T1

etape "ACVC, SERIES A ET C"
python3 campagne_acvc.py --serie a --campagne camp_opt lance --optimise --jobs $JOBS
python3 campagne_acvc.py --campagne camp_opt lance --optimise --jobs $JOBS
python3 compare_verdicts.py resultats_serie_C.tsv camp_opt/resultats.tsv

etape "ACVC, SERIE B"
python3 b_campagne.py --campagne camp_opt lance --jobs $JOBS
python3 compare_verdicts.py resultats_serie_B.tsv camp_opt/resultats_b.tsv

cd ../booch_components
rm -rf run_opt
etape "CAMPAGNE BOOCH"
python3 campagne_booch.py --campagne run_opt prepare --tlaloc ../bin/TLALOC_opt.x86exe
python3 campagne_booch.py --campagne run_opt lance --optimise --jobs $JOBS
python3 ../acvc_campagne/compare_verdicts.py resultats_booch.tsv run_opt/resultats_booch.tsv

echo
echo "OPTIMISEUR : TOUTES LES ETAPES ONT ABOUTI"
