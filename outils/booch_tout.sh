#!/bin/bash
# booch_tout.sh <camp nouveau> <camp reference> <flot A|B> : (deux flots a lancer en parallele) rejoue B03, B04, B05, B05p, B06, B06p avec le compilateur de
# <camp nouveau> et compare a ce qu'avait donne <camp reference> (resultats B03, traces B04 a B06). Ecrit <camp>/tout_<flot>.log.
E=$1; R=$2; O=/home/claude/outils; B=$E/tlaloc_bin; L=$E/booch; X=$3; J=$E/tout_$X.log; : > $J
if [ $X = A ]; then B03=b03a; FB='^B[012]'; B04='b04 b04b b04u b04g b06p'; B05=b05p; else B03=b03b; FB='^B[345]'; B04=b06; B05=b05; fi
for d in $B03; do mkdir -p $E/$d; cp $R/$d/*.ada $R/$d/liste.tsv $E/$d/; bash $O/booch_b03.sh $B $L $E/$d "$FB"; done
for d in $B03; do echo "B03 $d : $(cut -f4 $E/$d/resultats.tsv | sort | uniq -c | tr '\n' ' ') ; lignes differentes de la reference : $(diff <(cut -f1-5 $R/$d/resultats.tsv) <(cut -f1-5 $E/$d/resultats.tsv) | grep -c '^[<>]')" >> $J; done
for d in $B04; do
  mkdir -p $E/$d; cp $R/$d/*.ada $R/$d/liste.tsv $E/$d/
  bash $O/booch_b04.sh $B $L $E/$d $E/${d}_t.tsv > /dev/null 2>&1
  echo "$d : $(cut -f3 $E/${d}_t.tsv | sort | uniq -c | tr '\n' ' ') ; traces : $(ls $E/$d/traces_tlaloc | wc -l), differentes de la reference : $(diff -rq $R/$d/traces_tlaloc $E/$d/traces_tlaloc | wc -l)" >> $J
done
for d in $B05; do
  mkdir -p $E/$d; cp $R/$d/*.ada $R/$d/liste.tsv $E/$d/
  bash $O/booch_b05.sh $B $L $E/$d $E/${d}_construction.tsv > /dev/null 2>&1
  python3 $O/booch_b05_mesure.py $E/$d/liste.tsv $E/$d/exe '{n}' $E/${d}_mesure.tsv $E/$d/traces 1000 10000 > /dev/null 2>&1
  echo "$d : $(cut -f3 $E/${d}_construction.tsv | sort | uniq -c | tr '\n' ' ') ; traces : $(ls $E/$d/traces | wc -l), differentes de la reference : $(diff -rq $R/$d/traces $E/$d/traces | wc -l)" >> $J
done
echo FINI >> $J
