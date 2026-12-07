#!/usr/bin/env python3
# compare_b.py REFERENCE.tsv NOUVEAU.tsv : compare deux campagnes B (resultats_b.tsv de b_campagne.py)
# Critere d'acceptation d'un lot (campagne B sur T1) :
#   - aucun test ne quitte B_PASSED / B_PASSED_PLUS ;
#   - le nombre de B_REFUS_OK (programme legal refuse... ou test B accepte sans erreur) n'augmente pas ;
#   - le nombre de plantages (COMPIL_PLANTE) et de depassements de delai (COMPIL_DELAI) n'augmente pas.
# Code de sortie 0 si le critere est tenu, 1 sinon.
import sys, collections

REUSSI = { 'B_PASSED', 'B_PASSED_PLUS' }
PLANTE = { 'COMPIL_PLANTE', 'COMPIL_DELAI' }

def lire( chemin ):
    res = {}
    with open( chemin, encoding = 'latin-1' ) as f:
        entete = f.readline().rstrip( '\n' ).split( '\t' )
        iv = entete.index( 'verdict' )
        for ligne in f:
            c = ligne.rstrip( '\n' ).split( '\t' )
            if len( c ) > iv:
                res[ c[ 0 ] ] = c[ iv ]
    return res

def main():
    if len( sys.argv ) != 3:
        print( __doc__ or 'usage : compare_b.py REFERENCE.tsv NOUVEAU.tsv' ); return 2
    ref, nouv = lire( sys.argv[ 1 ] ), lire( sys.argv[ 2 ] )
    cr, cn = collections.Counter( ref.values() ), collections.Counter( nouv.values() )
    print( '%-18s %8s %8s %8s' % ( 'verdict', 'ref', 'nouveau', 'ecart' ) )
    for v in sorted( set( cr ) | set( cn ) ):
        print( '%-18s %8d %8d %+8d' % ( v, cr[ v ], cn[ v ], cn[ v ] - cr[ v ] ) )

    perdus   = sorted( t for t in ref if ref[ t ] in REUSSI and nouv.get( t ) not in REUSSI )
    gagnes   = sorted( t for t in nouv if nouv[ t ] in REUSSI and ref.get( t ) not in REUSSI )
    absents  = sorted( t for t in ref if t not in nouv )
    nv_plant = sorted( t for t in nouv if nouv[ t ] in PLANTE and ref.get( t ) not in PLANTE )
    nv_refus = sorted( t for t in nouv if nouv[ t ] == 'B_REFUS_OK' and ref.get( t ) != 'B_REFUS_OK' )
    transit  = collections.Counter( ( ref[ t ], nouv[ t ] ) for t in ref if t in nouv and ref[ t ] != nouv[ t ] )

    print( '\ntransitions :' )
    for ( a, b ), n in sorted( transit.items(), key = lambda x: -x[ 1 ] ):
        print( '  %-16s -> %-16s %5d' % ( a, b, n ) )
    print( '\ngagnes (%d) : %s' % ( len( gagnes ), ' '.join( gagnes ) ) )
    if absents:  print( 'absents du nouveau (%d) : %s' % ( len( absents ), ' '.join( absents ) ) )

    ok = True
    if perdus:
        ok = False; print( 'PERDUS (%d) : %s' % ( len( perdus ), ' '.join( '%s(%s)' % ( t, nouv.get( t ) ) for t in perdus ) ) )
    if cn[ 'B_REFUS_OK' ] > cr[ 'B_REFUS_OK' ]:
        ok = False; print( 'B_REFUS_OK EN HAUSSE : %s' % ' '.join( nv_refus ) )
    if sum( cn[ v ] for v in PLANTE ) > sum( cr[ v ] for v in PLANTE ):
        ok = False
    if nv_plant:
        print( 'NOUVEAUX PLANTAGES / DELAIS (%d) : %s' % ( len( nv_plant ), ' '.join( '%s(%s)' % ( t, nouv[ t ] ) for t in nv_plant ) ) )
    print( '\nCRITERE B : %s' % ( 'TENU' if ok else 'NON TENU' ) )
    return 0 if ok else 1

if __name__ == '__main__':
    sys.exit( main() )
