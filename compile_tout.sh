#!/bin/bash
# La chaine complete : T1 (gnat), T2 (par T1), TLALOC (par T2), series ACVC A, B, C, campagne Booch.
# Lot 1 (bilan) : la premiere etape en echec arrete tout, avec son nom et un code de retour non nul. Un test ACVC ou
# un programme Booch qui echoue n'arrete rien : c'est un resultat, il va dans les rapports.

[ -n "$BASH_VERSION" ] || exec bash "$0" "$@"							# lance par sh : le script demande bash

ETAPE=""
set -eE
trap 'echo ; echo "ARRET A L ETAPE : $ETAPE" ; echo "  $BASH_COMMAND"' ERR

etape () {
  ETAPE="$1"
  echo
  echo "=== $ETAPE"
}

cd "$(dirname "$0")"

etape "T1, TLALOC compile par gnat"
./make_T1 -a

cd ./bin
etape "T2, TLALOC compile par T1"
./comp_TLALOC T1

etape "TLALOC.x86exe, TLALOC compile par T2, et point fixe"
./comp_TLALOC

# SERIES ACVC
cd ../acvc_campagne

etape "ACVC, preparation"
rm -f ./run/RAPPORT.txt ./run/resultats.tsv
cp -f ../bin/T1.exe ./T1g.exe
python3 campagne_acvc.py prepare --t1 ./T1g.exe

etape "ACVC, SERIE A"
python3 campagne_acvc.py --serie a lance --jobs 8
python3 campagne_acvc.py --serie a rapport
mv ./run/RAPPORT.txt ./RAPPORT_serie_A.txt
cp ./run/resultats.tsv ./resultats_serie_A.tsv

etape "ACVC, SERIE B"
python3 campagne_acvc.py --campagne camp_99 prepare --t1 ./T1g.exe
python3 b_campagne.py --campagne camp_99 lance --jobs 8 --refaire
python3 b_campagne.py --campagne camp_99 rapport
mv ./camp_99/RAPPORT_B.txt ./RAPPORT_serie_B.txt
cp ./camp_99/resultats_b.tsv ./resultats_serie_B.tsv

etape "ACVC, SERIE C"
python3 campagne_acvc.py lance --jobs 8
python3 campagne_acvc.py rapport
mv ./run/RAPPORT.txt ./RAPPORT_serie_C.txt
cp ./run/resultats.tsv ./resultats_serie_C.tsv

# COMPOSANTS BOOCH (bibliotheque des 1 002 sources, 2 177 programmes compares a leurs traces de reference, 23 temoins)
cd ../booch_components
etape "CAMPAGNE BOOCH"
python3 campagne_booch.py prepare
python3 campagne_booch.py lance --jobs 8
python3 campagne_booch.py rapport > /dev/null
cp ./run/RAPPORT_BOOCH.txt ./RAPPORT_booch.txt
cp ./run/resultats_booch.tsv ./resultats_booch.tsv
cp ./run/resultats_compil.tsv ./resultats_booch_bibliotheque.tsv

echo
echo "CHAINE COMPLETE : TOUTES LES ETAPES ONT ABOUTI"
