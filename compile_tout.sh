# TLALOC T1 compile par gnat
./make_T1 -a

cd ./bin
# TLALOC T2 compile par T1 (TLALOC(gnat)) assemblages fasmg et TARGET_CODE
./comp_TLALOC T1

# TLALOC T3 compile par T2 (TLALOC(TLALOC)) assemblages fasmg et TARGET_CODE
./comp_TLALOC

# SERIES ACVC
cd ../acvc_campagne

rm ./run/RAPPORT.txt
rm ./run/resultats.tsv
# PREPARATION SERIES
rm ./T1g.exe
cp ../bin/T1.exe ./T1g.exe
python3 campagne_acvc.py prepare --t1 ./T1g.exe

# SERIE A
echo "SERIE A\n"
python3 campagne_acvc.py --serie a lance --jobs 8
python3 campagne_acvc.py --serie a rapport
mv ./run/RAPPORT.txt ./RAPPORT_serie_A.txt
cp ./run/resultats.tsv ./resultats_serie_A.tsv

# SERIE B
echo "SERIE B\n"
python3 campagne_acvc.py --campagne camp_99 prepare --tlaloc T1g.exe
python3 b_campagne.py --campagne camp_99 lance --jobs 8 --refaire
python3 b_campagne.py --campagne camp_99 rapport
mv ./camp_99/RAPPORT_B.txt ./RAPPORT_serie_B.txt
cp ./camp_99/resultats_b.tsv ./resultats_serie_B.tsv

# SERIE C
echo "SERIE C\n"
python3 campagne_acvc.py lance --jobs 8
python3 campagne_acvc.py rapport
mv ./run/RAPPORT.txt ./RAPPORT_serie_C.txt
cp ./run/resultats.tsv ./resultats_serie_C.tsv

# COMPOSANTS BOOCH (bibliotheque des 1 002 sources, 2 177 programmes compares a leurs traces de reference, 23 temoins)
echo "CAMPAGNE BOOCH\n"
cd ../booch_components
python3 campagne_booch.py prepare
python3 campagne_booch.py lance --jobs 8
python3 campagne_booch.py rapport > /dev/null
cp ./run/RAPPORT_BOOCH.txt ./RAPPORT_booch.txt
cp ./run/resultats_booch.tsv ./resultats_booch.tsv
cp ./run/resultats_compil.tsv ./resultats_booch_bibliotheque.tsv

cd ..


