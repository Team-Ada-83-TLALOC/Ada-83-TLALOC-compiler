#!/bin/bash
# booch_b03.sh <bin> <bibliotheque Booch> <dir> [<filtre>] : construit et execute chaque programme de <dir>/liste.tsv,
# un projet neuf par programme (catalogue de taille constante) ; resultats dans <dir>/resultats.tsv
# colonnes : programme, composant, nb iterateurs, verdict, derniere ligne ecrite, messages du compilateur
B=$1; L=$2; D=$3; F=${4:-.}; cd $B; ulimit -s 1048576; P=/tmp/b03_$$
: > $D/resultats.tsv
grep -P '\tGENERE\t' $D/liste.tsv | grep -P "$F" | while IFS=$'\t' read N F X G NI IG; do
  rm -rf $P; mkdir -p $P/ADA__LIB
  O=$(printf "PROJECT $P\nPARENT $L\nLOAD $D/$N.ada\nMAKE $N\n" | timeout 180 ./TLALOC.x86exe 2>&1 | grep -a 'introuvable\|EXCEPTION\|error(s)\|TROU\|!!\|DISPONIBLE\|\^\|Segmentation' | head -3 | tr '\n' ' ' | tr '\t' ' ' | cut -c1-220)
  if [ -f $P/ADA__LIB/$N.x86exe ]; then
    chmod +x $P/ADA__LIB/$N.x86exe; timeout 30 $P/ADA__LIB/$N.x86exe > $P/sortie 2>&1; V="EXEC_rc=$?"; S=$(tail -1 $P/sortie | tr '\t' ' ' | cut -c1-100)
  else V=CONSTRUCTION_KO; S=""; fi
  printf "%s\t%s\t%s\t%s\t%s\t%s\n" $N $X $NI "$V" "$S" "$O" >> $D/resultats.tsv
done
rm -rf $P
