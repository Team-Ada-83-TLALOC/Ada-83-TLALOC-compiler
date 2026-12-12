#!/bin/bash
# booch_b05.sh <bin> <bibliotheque Booch> <dir> <sortie.tsv> [<filtre>] : construit chaque programme Mnnn de
# <dir>/liste.tsv, un projet neuf par programme, et garde l'executable dans <dir>/exe/ (mesure : booch_b05_mesure.py).
B=$1; L=$2; D=$3; S=$4; F=${5:-.}; cd $B; ulimit -s 1048576; P=/tmp/b05_$$; mkdir -p $D/exe
: > $S
grep -P '\tGENERE\t' $D/liste.tsv | grep -P "$F" | while IFS=$'\t' read N X FAM G NP; do
  mkdir -p $P/ADA__LIB
  O=$(printf "PROJECT $P\nPARENT $L\nLOAD $D/$N.ada\nMAKE $N\n" | timeout 240 ./TLALOC.x86exe 2>&1 | grep -a 'introuvable\|EXCEPTION\|error(s)\|TROU\|!!\|DISPONIBLE\|\^\|Segmentation' | head -3 | tr '\n' ' ' | tr '\t' ' ')
  if [ -f $P/ADA__LIB/$N.x86exe ]; then cp $P/ADA__LIB/$N.x86exe $D/exe/$N; chmod +x $D/exe/$N; V=CONSTRUIT; else V=CONSTRUCTION_KO; fi
  printf "%s\t%s\t%s\t%s\n" $N $X "$V" "$O" >> $S
  rm -r $P/ADA__LIB
done
