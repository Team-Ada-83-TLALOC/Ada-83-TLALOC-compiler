#!/bin/bash
# booch_b04.sh <bin> <bibliotheque Booch> <dir> <sortie.tsv> [<filtre>] : construit et execute chaque programme
# Fnnn de <dir>/liste.tsv, un projet neuf par programme ; la trace complete est gardee dans <dir>/traces_tlaloc/.
# colonnes : programme, composant, verdict, empreinte de la trace, messages du compilateur
B=$1; L=$2; D=$3; S=$4; F=${5:-.}; cd $B; ulimit -s 1048576; P=/tmp/b04_$$; mkdir -p $D/traces_tlaloc
: > $S
grep -P '\tGENERE\t' $D/liste.tsv | grep -P "$F" | while IFS=$'\t' read N X FAM G NP; do
  mkdir -p $P/ADA__LIB
  O=$(printf "PROJECT $P\nPARENT $L\nLOAD $D/$N.ada\nMAKE $N\n" | timeout 240 ./TLALOC.x86exe 2>&1 | grep -a 'introuvable\|EXCEPTION\|error(s)\|TROU\|!!\|DISPONIBLE\|\^\|Segmentation' | head -3 | tr '\n' ' ' | tr '\t' ' ' | cut -c1-220)
  if [ -f $P/ADA__LIB/$N.x86exe ]; then
    chmod +x $P/ADA__LIB/$N.x86exe; timeout 60 $P/ADA__LIB/$N.x86exe > $D/traces_tlaloc/$N.txt 2>&1; V="EXEC_rc=$?"
  else V=CONSTRUCTION_KO; : > $D/traces_tlaloc/$N.txt; fi
  printf "%s\t%s\t%s\t%s\t%s\n" $N $X "$V" "$(md5sum < $D/traces_tlaloc/$N.txt | cut -c1-8)" "$O" >> $S
  rm -r $P/ADA__LIB
done
