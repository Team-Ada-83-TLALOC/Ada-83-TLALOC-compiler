./make_T1 -a
cd ./bin
./comp_TLALOC T1
./comp_TLALOC
cd ../acvc_campagne
rm ./run/RAPPORT.txt
rm ./run/resultats.tsv
rm ./T1g.exe
cp ../bin/T1.exe ./T1g.exe
python3 campagne_acvc.py prepare --t1 ./T1g.exe
python3 campagne_acvc.py lance --jobs 8
python3 campagne_acvc.py rapport
