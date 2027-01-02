#!/usr/bin/env python3
# -----------------------------------------------------------------------------------------------------------------------
# SPDX-License-Identifier: GPL-3.0-or-later
#
# campagne_booch.py -- campagne de non-regression sur les composants de G. Booch (1987, Ada 83) pour TLALOC.
#
#   prepare	construit le repertoire de campagne : copie PRIVEE du compilateur (le depot n'est pas touche), son
#		runtime, la bibliotheque Booch (1 002 sources, un processus par source), et deplie l'archive des
#		programmes d'essai et de leurs traces de reference.
#   lance	construit et execute chaque programme (un projet neuf par programme, de parente la bibliotheque
#		Booch), compare sa trace a la trace de reference de TLALOC ; un verdict par programme dans
#		resultats_booch.tsv. La serie 'temoins' rejoue les temoins REPORT des lots A2 a A22.
#   rapport	agrege resultats_booch.tsv par serie, liste tout ce qui n'est pas IDENTIQUE
#
# Principe (booch_components/doc/passation_tests_booch.md) : les programmes n'ont pas de resultat attendu ecrit, ils
# ecrivent une trace. L'oracle d'origine est GNAT 14.2 (-gnat83 -gnato -gnatE) ; les traces de TLALOC, identiques a
# celles de GNAT aux cas connus pres, sont gardees dans l'archive de reference. Ce harnais ne demande PAS GNAT : il
# compare a la reference gardee, et dit en plus (colonne oracle) ou en est la trace par rapport a celle de GNAT.
# -----------------------------------------------------------------------------------------------------------------------

import argparse, collections, concurrent.futures, csv, hashlib, os, re, shutil, subprocess, sys, time, zipfile

ICI	= os.path.dirname( os.path.abspath( __file__ ) )
DEPOT	= os.path.dirname( ICI )
RUNTIME	= os.path.join( DEPOT, "src", "runtime" )

PREDEFS	= [ "_standrd.ads", "system.ads", "machine_code.ads", "calendar.ads", "io_exceptions.ads", "appels_systeme.ads", "text_io.ads",
	    "direct_io.ads", "sequential_io.ads", "unchecked_conversion.ads", "unchecked_deallocation.ads", "tasking.ads",
	    "_standrd.adb", "calendar.adb", "text_io.adb", "appels_systeme.adb", "direct_io.adb", "sequential_io.adb",
	    "tasking.adb" ]							# le meme ordre que bin/comp_PREDEFS

# Les series. genre : 'derniere' (B03 : code de sortie et derniere ligne ecrite), 'trace' (trace entiere),
# 'memoire' (deux executions, cycles.txt court puis long : deux traces, et la classe de la memoire residente),
# 'taches' (plusieurs charges, charge.txt ; seules les lignes du bilan sont comparees).
SERIES	= collections.OrderedDict( [
	( "b03",  ( "derniere", "elaboration, iterateurs sur structures vides" ) ),
	( "b04",  ( "trace",    "familles Stack, Queue, Deque, Ring, Bag, Set, Map" ) ),
	( "b04b", ( "trace",    "String, List, Tree, tris, recherches" ) ),
	( "b04u", ( "trace",    "utilitaires" ) ),
	( "b04g", ( "trace",    "outils de graphes, composants a taches" ) ),
	( "b05",  ( "memoire",  "memoire, familles" ) ),
	( "b05p", ( "memoire",  "memoire : List, Tree, Graph ; epuisement du tas" ) ),
	( "b06",  ( "trace",    "exceptions et etat apres echec, familles" ) ),
	( "b06p", ( "trace",    "exceptions : List, Tree, Graph" ) ),
	( "b07",  ( "taches",   "taches : primitives" ) ),
	( "b07f", ( "taches",   "taches : formes Guarded, Concurrent, Multiple" ) ),
	( "temoins", ( "report", "temoins des lots A2 a A22 (paquetage REPORT de l'ACVC)" ) ) ] )
SUPPORT		= os.path.join( DEPOT, "acvc83_11", "support" )			# report.ads, report.adb : pour les temoins
CYCLES		= ( ( "court", 1000 ), ( "long", 10000 ) )			# B05 : contenu de cycles.txt
REPETITIONS	= 2								# B07 : executions par charge
BLOCAGES	= ( "interblocage", "copie_croisee" )				# B07 : genres ou le blocage est voulu (delai court)

RE_OK		= re.compile( r'\.\.\.\.\. Ok +\d+ msec' )
RE_MESSAGE	= re.compile( r'introuvable|EXCEPTION|error\(s\)|TROU|!!|DISPONIBLE|\^|NOT MADE|OBSOLETE|Segmentation' )

ORDRE	= [ 'IDENTIQUE', 'PASSED', 'FAILED', 'ECART', 'MEMOIRE', 'VARIABLE', 'CONSTRUCTION_KO', 'PLANTE', 'DELAI', 'SANS_REFERENCE', 'HARNAIS' ]


# ----------------------------------------------------------------------------------------------------------- outils

def pile_max():
	try:
		import resource
		dur = resource.getrlimit( resource.RLIMIT_STACK )[ 1 ]
		veut = 1 << 30
		if dur != resource.RLIM_INFINITY:  veut = min( veut, dur )
		resource.setrlimit( resource.RLIMIT_STACK, ( veut, dur ) )
	except Exception:
		pass

def tlaloc( c, ordres, delai ):
	"""Une session du pilote : les ordres sur l'entree standard, depuis le repertoire du binaire."""
	exe_dir = os.path.join( c, "tlaloc_bin" )
	exe = open( os.path.join( exe_dir, "EXE" ) ).read().strip()
	try:
		p = subprocess.run( [ os.path.join( exe_dir, exe ) ], input = "\n".join( ordres ) + "\n", cwd = exe_dir,
				    capture_output = True, text = True, errors = 'replace', timeout = delai, preexec_fn = pile_max )
		return p.returncode, p.stdout + p.stderr
	except subprocess.TimeoutExpired as e:
		s = e.stdout or ''
		return None, s.decode( errors = 'replace' ) if isinstance( s, bytes ) else s

def empreinte( fichier ):
	h = hashlib.sha256()
	with open( fichier, 'rb' ) as f:
		for bloc in iter( lambda: f.read( 1 << 20 ), b'' ):  h.update( bloc )
	return h.hexdigest()

def lit( fichier ):
	try:
		with open( fichier, 'rb' ) as f:  return f.read()
	except OSError:
		return None

def lit_tsv( fichier ):
	if not os.path.exists( fichier ):  return []
	with open( fichier, errors = 'replace' ) as f:
		return [ l.rstrip( '\n' ).split( '\t' ) for l in f if l.strip() ]


# ---------------------------------------------------------------------------------------------------------- prepare

def cmd_prepare( a ):
	c = os.path.abspath( a.campagne )
	exe_src = os.path.abspath( a.tlaloc )
	booch = os.path.abspath( a.booch )
	for p in [ exe_src, a.reference, booch, os.path.join( DEPOT, "bin", "diana.tbl" ), os.path.join( DEPOT, "bin", "parse.bin" ) ] \
		 + [ os.path.join( RUNTIME, f ) for f in PREDEFS ]:
		if not os.path.exists( p ):  sys.exit( "INTROUVABLE, rien n'est prepare : " + p )

	# Ne jamais reutiliser les produits d'un passage anterieur (passation, paragraphe 9) : tout est refait.
	for d in ( "tlaloc_bin", "rt", "booch", "reference", "travail", "traces", "journaux" ):
		shutil.rmtree( os.path.join( c, d ), ignore_errors = True )
	for f in ( "resultats_booch.tsv", "resultats_compil.tsv", "RAPPORT_BOOCH.txt", "lanceur" ):
		if os.path.exists( os.path.join( c, f ) ):  os.remove( os.path.join( c, f ) )
	exe_dir = os.path.join( c, "tlaloc_bin" )
	os.makedirs( exe_dir )
	for f in ( "diana.tbl", "parse.bin" ):  shutil.copy( os.path.join( DEPOT, "bin", f ), exe_dir )
	shutil.copy( exe_src, exe_dir )
	os.chmod( os.path.join( exe_dir, os.path.basename( exe_src ) ), 0o755 )
	with open( os.path.join( exe_dir, "EXE" ), "w" ) as h:  h.write( os.path.basename( exe_src ) + "\n" )
	with open( os.path.join( c, "EMPREINTE_EXE" ), "w" ) as h:  h.write( empreinte( exe_src ) + "  " + exe_src + "\n" )

	# L'archive des programmes et des traces de reference.
	with zipfile.ZipFile( a.reference ) as z:  z.extractall( os.path.join( c, "reference" ) )
	ref = reference( c )
	print( "reference : %s" % ref )

	# Le petit lanceur qui releve la memoire residente (B05). Sans compilateur C, la memoire n'est pas classee.
	src = os.path.join( DEPOT, "outils", "lanceur.c" )
	if not os.path.exists( src ):  src = os.path.join( ref, "outils", "lanceur.c" )
	r = subprocess.run( [ "cc", "-O1", "-o", os.path.join( c, "lanceur" ), src ], capture_output = True, text = True ) \
	    if shutil.which( "cc" ) else None
	if r is None or r.returncode != 0:
		print( "ATTENTION : lanceur.c non compile (cc absent ?) ; B05 comparera les traces, pas la classe de memoire" )

	# Le runtime, compile par l'executable de la campagne, dans une bibliotheque a part.
	t0 = time.time()
	rt = os.path.join( c, "rt" )
	os.makedirs( os.path.join( rt, "ADA__LIB" ) )
	rc, out = tlaloc( c, [ "PROJECT " + rt ] + [ "COMPILE " + os.path.join( RUNTIME, f ) for f in PREDEFS ], 600 )
	if rc != 0 or len( RE_OK.findall( out ) ) != len( PREDEFS ):
		print( out )
		sys.exit( "RUNTIME : %d unites compilees sur %d, campagne non preparee" % ( len( RE_OK.findall( out ) ), len( PREDEFS ) ) )
	print( "runtime : %d sources, %.0f s" % ( len( PREDEFS ), time.time() - t0 ) )

	# La bibliotheque Booch : de parente le runtime ; un COMPILE par source, UN PROCESSUS PAR SOURCE (meme methode que
	# la campagne d'origine, et independante de la longueur d'une session), dans l'ordre sorti par MAKE /LIST.
	t0 = time.time()
	bib = os.path.join( c, "booch" )
	os.makedirs( os.path.join( bib, "ADA__LIB" ) )
	os.makedirs( os.path.join( c, "journaux", "bibliotheque" ) )
	rc, out = tlaloc( c, [ "PROJECT " + bib, "PARENT " + rt ], 60 )
	ordre = [ os.path.basename( l[ 0 ].split()[ 0 ] ) for l in lit_tsv( os.path.join( ref, "bibliotheque", "make_list.log" ) )
		  if l[ 0 ].startswith( "src/" ) ]
	absents = [ s for s in ordre if not os.path.exists( os.path.join( booch, s ) ) ]
	if not ordre or absents:
		sys.exit( "SOURCES BOOCH : %d dans make_list.log, %d introuvables dans %s" % ( len( ordre ), len( absents ), booch ) )
	n = collections.Counter()
	with open( os.path.join( c, "resultats_compil.tsv" ), "w" ) as h:
		h.write( "source\tgenre\tverdict\tms\tdetail\n" )
		for k, s in enumerate( ordre ):
			t = time.time()
			rc, out = tlaloc( c, [ "PROJECT " + bib, "COMPILE " + os.path.join( booch, s ) ], 180 )
			with open( os.path.join( c, "journaux", "bibliotheque", s + ".log" ), "w" ) as j:  j.write( out + "\nrc=%s\n" % rc )
			if rc is None:			v = 'DELAI'
			elif rc not in ( 0, 2 ):	v = 'PLANTE'			# 2 : ordre refuse, des erreurs dans le source
			elif RE_OK.search( out ):	v = 'OK'
			else:				v = 'ERREUR'
			n[ v ] += 1
			d = '' if v == 'OK' else ' | '.join( [ l for l in out.splitlines() if l.strip() ][ -3: ] )[ :400 ].replace( '\t', ' ' )
			h.write( "%s\t%s\t%s\t%d\t%s\n" % ( s, 'spec' if s.endswith( '.1.ada' ) else 'corps', v, ( time.time() - t ) * 1000, d ) )
			h.flush()
			if ( k + 1 ) % 100 == 0:  print( "  bibliotheque %d/%d" % ( k + 1, len( ordre ) ), flush = True )
	print( "bibliotheque Booch : %s sur %d sources, %.0f s" % ( ", ".join( "%d %s" % ( n[ v ], v ) for v in sorted( n ) ),
									len( ordre ), time.time() - t0 ) )
	if n[ 'OK' ] != len( ordre ):
		print( "ATTENTION : bibliotheque incomplete, voir resultats_compil.tsv ; les programmes qui en dependent seront CONSTRUCTION_KO" )

def reference( c ):
	"""Le repertoire qui contient b03 ... b07f : la racine de l'archive depliee (tests_booch/)."""
	r = os.path.join( c, "reference" )
	if os.path.isdir( os.path.join( r, "b03" ) ):  return r
	for d in sorted( os.listdir( r ) ) if os.path.isdir( r ) else []:
		if os.path.isdir( os.path.join( r, d, "b03" ) ):  return os.path.join( r, d )
	sys.exit( "REFERENCE ABSENTE de %s : lancer d'abord prepare" % c )

def verifie_base( c, a ):
	"""Runtime et bibliotheque doivent avoir ete compiles par l'executable de la campagne (voir campagne_acvc.py)."""
	exe_dir = os.path.join( c, "tlaloc_bin" )
	f = os.path.join( c, "EMPREINTE_EXE" )
	if not os.path.exists( f ) or not os.path.exists( os.path.join( exe_dir, "EXE" ) ):
		sys.exit( "CAMPAGNE NON PREPAREE : " + c )
	exe = os.path.join( exe_dir, open( os.path.join( exe_dir, "EXE" ) ).read().strip() )
	if empreinte( exe ) != open( f ).read().split()[ 0 ] and not a.base_perimee_ok:
		sys.exit( "BASE PERIMEE : l'executable de %s n'est plus celui qui a compile la bibliotheque ; refaire prepare" % exe_dir )
	if not os.path.exists( os.path.join( c, "booch", "ADA__LIB", "ADA__LIB.CAT" ) ):
		sys.exit( "BIBLIOTHEQUE BOOCH ABSENTE : refaire prepare" )


# ------------------------------------------------------------------------------------------------------- inventaire

def inventaire( ref, series, filtre ):
	"""Les programmes : serie, nom, composant, famille, source. Le filtre est une expression reguliere sur la
	ligne de liste.tsv (comme le [filtre] des scripts d'origine) : '^F0[0-4]', 'Stack_', '\\tmap\\t'."""
	res = []
	for s in series:
		if SERIES[ s ][ 0 ] == 'report':					# temoins.tsv : nom, unite principale, sources dans l'ordre
			d = os.path.join( ref, s )
			for l in lit_tsv( os.path.join( d, "temoins.tsv" ) ):
				if len( l ) < 3 or ( filtre and not re.search( filtre, '\t'.join( l ) ) ):  continue
				res.append( { 'serie': s, 'nom': l[ 1 ], 'composant': l[ 0 ], 'famille': '-', 'parente': "rt",
					      'sources': [ os.path.join( SUPPORT, "report.ads" ), os.path.join( SUPPORT, "report.adb" ) ]
							 + [ os.path.join( d, f ) for f in l[ 2 ].split() ] } )
			continue
		d = os.path.join( ref, s, "programmes" )
		for l in lit_tsv( os.path.join( d, "liste.tsv" ) ):
			if len( l ) < 4 or l[ 3 ] != 'GENERE':  continue
			if filtre and not re.search( filtre, '\t'.join( l ) ):  continue
			comp, fam = ( l[ 2 ], '-' ) if s == 'b03' else ( l[ 1 ], l[ 2 ] )
			res.append( { 'serie': s, 'nom': l[ 0 ], 'composant': comp, 'famille': fam, 'parente': "booch",
				      'sources': [ os.path.join( d, l[ 0 ] + ".ada" ) ] } )
	return res


# ------------------------------------------------------------------------------------------- construction, execution

OPTION = ""											# "/OPTIMIZE " si lance --optimise (lot 2)
CIBLES	= { 'X86_64': ( ".x86exe", None ), 'ARM64': ( ".arm64exe", "qemu-aarch64" ), 'RISCV64': ( ".riscv64exe", "qemu-riscv64" ),
	    'ARMV6': ( ".armv6exe", "qemu-arm" ) }
CIBLE	= 'X86_64'										# lance --cible (lot 5) : suffixe de l'executable, emulateur

def ligne_de_commande( x ):
	emulateur = CIBLES[ CIBLE ][ 1 ]
	return [ emulateur, x ] if emulateur else [ x ]

def construit( c, t, w, journal, delai ):
	"""Un projet neuf par programme : le catalogue reste de taille constante. Rend le chemin de l'executable."""
	shutil.rmtree( w, ignore_errors = True )
	os.makedirs( os.path.join( w, "ADA__LIB" ) )
	rc, out = tlaloc( c, [ "PROJECT " + w, "PARENT " + os.path.join( c, t[ 'parente' ] ) ] + [ "LOAD " + s for s in t[ 'sources' ] ]
			     + [ "MAKE " + OPTION + t[ 'nom' ] ], delai )
	journal.append( "$ MAKE (rc=%s)\n%s" % ( rc, out ) )
	x = os.path.join( w, "ADA__LIB", t[ 'nom' ] + CIBLES[ CIBLE ][ 0 ] )
	if not os.path.exists( x ):
		m = [ l.strip() for l in out.splitlines() if RE_MESSAGE.search( l ) ]
		return None, ( "delai depasse " if rc is None else "" ) + ' | '.join( m[ :3 ] )[ :220 ].replace( '\t', ' ' )
	os.chmod( x, 0o755 )
	return x, ''

def execute( x, cwd, sortie, delai ):
	"""Execute, sortie et erreur standard dans le meme fichier. Rend le code ('DELAI', ou -signal)."""
	with open( sortie, 'wb' ) as f:
		for essai in range( 20 ):
			try:
				p = subprocess.Popen( ligne_de_commande( x ), cwd = cwd, stdin = subprocess.DEVNULL, stdout = f, stderr = subprocess.STDOUT,
						      preexec_fn = pile_max )
				break
			except OSError as e:						# ETXTBSY : l'executable vient d'etre ecrit
				if e.errno != 26 or essai == 19:  raise
				time.sleep( 0.1 )
		try:
			return p.wait( timeout = delai )
		except subprocess.TimeoutExpired:
			p.kill(); p.wait()
			return 'DELAI'

def execute_mesure( c, x, cwd, sortie, delai ):
	"""Comme execute, par le lanceur C : rend ( code, memoire residente maximale en Ko ou None )."""
	lanceur = os.path.join( c, "lanceur" )
	if not os.path.exists( lanceur ) or CIBLES[ CIBLE ][ 1 ]:				# lot 5 : sous qemu, la memoire est celle de l'emulateur
		return execute( x, cwd, sortie, delai ), None
	r = subprocess.run( [ lanceur, sortie, str( delai ), x ], cwd = cwd, capture_output = True, text = True ).stdout.split()
	if len( r ) < 2:  return 'HARNAIS', None
	code = r[ 0 ]
	if code.startswith( "SIGNAL_" ):  code = -int( code[ 7: ] )
	elif code != 'DELAI':  code = int( code )
	return code, int( r[ 1 ] )

def issue( rc ):
	"""Le verdict que donne a lui seul le code de sortie, ou None."""
	if rc == 'DELAI':  return 'DELAI'
	if isinstance( rc, int ) and rc < 0:  return 'PLANTE'
	return None

def code_bash( rc ):
	"""Le code tel que le notaient les scripts d'origine (timeout : 124 ; signal n : 128 + n)."""
	if rc == 'DELAI':  return "EXEC_rc=124"
	return "EXEC_rc=%d" % ( rc if rc >= 0 else 128 - rc )

def classe( court, long_ ):
	"""Memoire residente : CROISSANTE avec le nombre de cycles, ou STABLE. Dans la reference les deux groupes sont
	nets (rapport long / court au plus 1 pour les formes gerees et bornees, au moins 5 pour les autres)."""
	return 'CROISSANTE' if long_ > 2 * court else 'STABLE'

def sans_bruit( trace ):
	return [ l.rstrip() for l in trace.decode( 'latin-1' ).splitlines() if 'ETREINTE' not in l and 'EXCEPTION NON' not in l ]

def oracle_gnat( trace, rc, trace_gnat, rc_gnat ):
	"""Position par rapport a la trace de GNAT gardee (regle de booch_b04_compare.py : une etreinte fatale annoncee
	par le noyau de TLALOC et un delai depasse sous GNAT sont le meme evenement)."""
	if trace_gnat is None:  return '-'
	t = trace.decode( 'latin-1' )
	bloq_t = 'ETREINTE FATALE' in t or rc == 'DELAI'
	bloq_g = rc_gnat == 'EXEC_rc=124'
	tl, g = sans_bruit( trace ), [ l.rstrip() for l in trace_gnat.decode( 'latin-1' ).splitlines() ]
	if tl == g and not bloq_t and not bloq_g:  return 'GNAT_IDENTIQUE'
	if bloq_t and bloq_g and tl == g:  return 'GNAT_BLOCAGE_COMMUN'
	return 'GNAT_ECART'

def bilan( s ):
	return '\n'.join( l.rstrip() for l in s.decode( 'latin-1' ).splitlines() if l.strip() and not l.startswith( 'INFO' ) )

def premier_ecart( a, b ):
	la, lb = a.decode( 'latin-1' ).splitlines(), b.decode( 'latin-1' ).splitlines()
	i = 0
	while i < len( la ) and i < len( lb ) and la[ i ] == lb[ i ]:  i += 1
	return ( "ligne %d : [%s] reference [%s]" % ( i + 1, la[ i ] if i < len( la ) else '(fin)', lb[ i ] if i < len( lb ) else '(fin)' ) )[ :200 ]


# ---------------------------------------------------------------------------------------------- un programme par genre

def juge_derniere( c, ref, t, x, w, a, journal ):
	sortie = os.path.join( c, "traces", t[ 'serie' ], t[ 'nom' ] + ".txt" )
	rc = execute( x, w, sortie, a.delai_exec )
	trace = lit( sortie )
	der = ( trace.decode( 'latin-1' ).splitlines() or [ '' ] )[ -1 ].replace( '\t', ' ' )[ :100 ]
	r = { l[ 0 ]: l for l in lit_tsv( os.path.join( ref, t[ 'serie' ], "reference", "resultats_tlaloc.tsv" ) ) }.get( t[ 'nom' ] )
	g = { l[ 0 ]: l for l in lit_tsv( os.path.join( ref, t[ 'serie' ], "reference", "resultats_gnat.tsv" ) ) }.get( t[ 'nom' ] )
	o = '-' if g is None or len( g ) < 3 else ( 'GNAT_IDENTIQUE' if g[ 2 ].rstrip() == der.rstrip() and g[ 1 ] == code_bash( rc ) else 'GNAT_ECART' )
	if r is None or len( r ) < 5:  return 'SANS_REFERENCE', der, o
	if r[ 3 ] == code_bash( rc ) and r[ 4 ].rstrip() == der.rstrip():  return 'IDENTIQUE', '', o
	return issue( rc ) or 'ECART', "%s [%s] reference %s [%s]" % ( code_bash( rc ), der, r[ 3 ], r[ 4 ] ), o

def juge_trace( c, ref, t, x, w, a, journal ):
	sortie = os.path.join( c, "traces", t[ 'serie' ], t[ 'nom' ] + ".txt" )
	rc = execute( x, w, sortie, a.delai_exec )
	trace = lit( sortie )
	d = os.path.join( ref, t[ 'serie' ], "reference" )
	attendu = lit( os.path.join( d, "traces_tlaloc", t[ 'nom' ] + ".txt" ) )
	r = { l[ 0 ]: l for l in lit_tsv( os.path.join( d, "tlaloc.tsv" ) ) }.get( t[ 'nom' ] )
	g = { l[ 0 ]: l for l in lit_tsv( os.path.join( d, "gnat.tsv" ) ) }.get( t[ 'nom' ] )
	o = oracle_gnat( trace, rc, lit( os.path.join( d, "traces_gnat", t[ 'nom' ] + ".txt" ) ), g[ 1 ] if g and len( g ) > 1 else '' )
	if attendu is None:  return 'SANS_REFERENCE', '', o
	if trace == attendu and ( r is None or len( r ) < 3 or r[ 2 ] == code_bash( rc ) ):  return 'IDENTIQUE', '', o
	if trace == attendu:  return issue( rc ) or 'ECART', "%s reference %s, meme trace" % ( code_bash( rc ), r[ 2 ] ), o
	return issue( rc ) or 'ECART', premier_ecart( trace, attendu ), o

def juge_memoire( c, ref, t, x, w, a, journal ):
	d = os.path.join( ref, t[ 'serie' ], "reference" )
	mes = { l[ 0 ]: l for l in lit_tsv( os.path.join( d, t[ 'serie' ] + "_mesure.tsv" ) ) }.get( t[ 'nom' ] )
	g = { l[ 0 ]: l for l in lit_tsv( os.path.join( d, "gnat.tsv" ) ) }.get( t[ 'nom' ] )
	v, det, orac, rss = 'IDENTIQUE', '', [], []
	for k, ( nom, cycles ) in enumerate( CYCLES ):
		wd = os.path.join( w, nom )
		os.makedirs( wd, exist_ok = True )
		with open( os.path.join( wd, "cycles.txt" ), "w" ) as h:  h.write( "%d\n" % cycles )
		sortie = os.path.join( c, "traces", t[ 'serie' ], "%s_%s.txt" % ( t[ 'nom' ], nom ) )
		rc, m = execute_mesure( c, x, wd, sortie, a.delai_exec_memoire )
		rss.append( m )
		trace = lit( sortie ) or b''
		attendu = lit( os.path.join( d, "traces_tlaloc", "%s_%s.txt" % ( t[ 'nom' ], nom ) ) )
		tg = lit( os.path.join( d, "traces_gnat", "%s_%s.txt" % ( t[ 'nom' ], nom ) ) )
		orac.append( oracle_gnat( trace, rc, tg, 'EXEC_rc=124' if g and len( g ) > 3 + 3 * k and g[ 3 + 3 * k ] == 'DELAI' else '' ) )
		if v != 'IDENTIQUE':  continue
		if attendu is None:		v, det = 'SANS_REFERENCE', nom
		elif issue( rc ):		v, det = issue( rc ), "%s : code %s" % ( nom, rc )
		elif trace != attendu:		v, det = 'ECART', nom + " : " + premier_ecart( trace, attendu )
		elif mes and len( mes ) > 3 + 3 * k and mes[ 3 + 3 * k ] != str( rc ):
			v, det = 'ECART', "%s : code %s reference %s, meme trace" % ( nom, rc, mes[ 3 + 3 * k ] )
	o = '-' if set( orac ) == { '-' } else ( orac[ 0 ] if len( set( orac ) ) == 1 else 'GNAT_ECART' )
	if None not in rss:
		journal.append( "memoire residente maximale : %d Ko (court), %d Ko (long)" % ( rss[ 0 ], rss[ 1 ] ) )
		if v == 'IDENTIQUE' and mes and len( mes ) > 7:
			avant, apres = classe( int( mes[ 4 ] ), int( mes[ 7 ] ) ), classe( rss[ 0 ], rss[ 1 ] )
			if avant != apres:
				v, det = 'MEMOIRE', "%s (%d Ko, %d Ko), reference %s (%s Ko, %s Ko)" % ( apres, rss[ 0 ], rss[ 1 ], avant, mes[ 4 ], mes[ 7 ] )
	return v, det, o

def juge_taches( c, ref, t, x, w, a, journal ):
	"""Les charges sont celles de la reference (fichiers sorties/<programme>_<charge>_t0.txt). Seul le bilan est
	compare : les lignes INFO dependent de l'ordonnancement. Reference : le bilan de TLALOC, lui-meme juge contre
	GNAT par la campagne B07 (b07*.tsv de la reference)."""
	d = os.path.join( ref, t[ 'serie' ], "reference", "sorties" )
	charges = sorted( f[ len( t[ 'nom' ] ) + 1 : -7 ] for f in os.listdir( d ) if f.startswith( t[ 'nom' ] + "_" ) and f.endswith( "_t0.txt" ) )
	if not charges:  return 'SANS_REFERENCE', '', '-'
	delai = a.delai_blocage if t[ 'famille' ] in BLOCAGES else a.delai_exec_taches
	for ch in charges:
		attendu = bilan( lit( os.path.join( d, "%s_%s_t0.txt" % ( t[ 'nom' ], ch ) ) ) )
		vus = set()
		for k in range( REPETITIONS ):
			wd = os.path.join( w, "%s_%d" % ( ch, k ) )
			os.makedirs( wd, exist_ok = True )
			with open( os.path.join( wd, "charge.txt" ), "w" ) as h:  h.write( ch.replace( '_', ' ' ) + "\n" )
			sortie = os.path.join( c, "traces", t[ 'serie' ], "%s_%s_t%d.txt" % ( t[ 'nom' ], ch, k ) )
			rc = execute( x, wd, sortie, delai )
			if issue( rc ):  return issue( rc ), "charge %s : code %s" % ( ch.replace( '_', ' ' ), rc ), '-'
			vus.add( bilan( lit( sortie ) or b'' ) )
		if len( vus ) > 1:  return 'VARIABLE', "charge %s : %d bilans differents" % ( ch.replace( '_', ' ' ), len( vus ) ), '-'
		if vus != { attendu }:
			return 'ECART', ( "charge %s : [%s] reference [%s]" % ( ch.replace( '_', ' ' ), vus.pop()[ -90: ], attendu[ -90: ] ) ).replace( '\n', ' / ' ), '-'
	return 'IDENTIQUE', '', '-'

def juge_report( c, ref, t, x, w, a, journal ):
	"""Un temoin s'auto-verifie par le paquetage REPORT, comme un test C de l'ACVC."""
	sortie = os.path.join( c, "traces", t[ 'serie' ], t[ 'composant' ] + ".txt" )
	rc = execute( x, w, sortie, a.delai_exec )
	l = ( lit( sortie ) or b'' ).decode( 'latin-1' ).splitlines()
	if any( s.startswith( "==== " ) and "PASSED" in s for s in l ):  return 'PASSED', '', '-'
	raisons = [ s.strip() for s in l if s.startswith( "   * " ) ]
	if any( s.startswith( "**** " ) for s in l ):  return 'FAILED', ( raisons or [ '' ] )[ 0 ][ :160 ], '-'
	return issue( rc ) or 'ECART', "pas de ligne finale de REPORT, code %s : %s" % ( rc, ( l or [ '' ] )[ -1 ][ :120 ] ), '-'

JUGES	= { 'derniere': juge_derniere, 'trace': juge_trace, 'memoire': juge_memoire, 'taches': juge_taches, 'report': juge_report }
BONS	= ( 'IDENTIQUE', 'PASSED' )

def lance_un( a, c, ref, t ):
	t0 = time.time()
	w = os.path.join( c, "travail", t[ 'serie' ], t[ 'nom' ] )
	journal = []
	try:
		x, msg = construit( c, t, w, journal, a.delai_compil )
		if x is None:  v, d, o = 'CONSTRUCTION_KO', msg, '-'
		else:	       v, d, o = JUGES[ SERIES[ t[ 'serie' ] ][ 0 ] ]( c, ref, t, x, w, a, journal )
	finally:
		with open( os.path.join( c, "journaux", t[ 'serie' ], t[ 'nom' ] + ".log" ), "w", errors = 'replace' ) as h:
			h.write( "\n".join( journal ) + "\n" )
	if not a.garder or v in BONS:  shutil.rmtree( w, ignore_errors = True )
	return v, d.replace( '\t', ' ' ).replace( '\n', ' ' ), o, time.time() - t0


# ------------------------------------------------------------------------------------------------------------ lance

CHAMPS	= [ 'serie', 'programme', 'composant', 'verdict', 'oracle', 'detail', 'duree' ]

def ecrit( fres, lignes ):
	with open( fres + ".tmp", "w", newline = '' ) as h:
		w = csv.DictWriter( h, CHAMPS, delimiter = '\t' )
		w.writeheader()
		for k in sorted( lignes, key = lambda k: ( list( SERIES ).index( k[ 0 ] ), k[ 1 ] ) ):  w.writerow( lignes[ k ] )
	os.replace( fres + ".tmp", fres )

def lit_resultats( fres ):
	if not os.path.exists( fres ):  return {}
	with open( fres, newline = '' ) as h:
		return { ( r[ 'serie' ], r[ 'programme' ] ): r for r in csv.DictReader( h, delimiter = '\t' ) }

def series_demandees( a ):
	s = a.series.split( ',' ) if a.series else list( SERIES )
	inconnues = [ x for x in s if x not in SERIES ]
	if inconnues:  sys.exit( "SERIE INCONNUE : %s (connues : %s)" % ( ", ".join( inconnues ), ", ".join( SERIES ) ) )
	return s

def cmd_lance( a ):
	global OPTION, CIBLE
	OPTION = "/OPTIMIZE " if a.optimise else ""
	CIBLE = a.cible										# lot 5
	emulateur = CIBLES[ CIBLE ][ 1 ]
	if emulateur:
		if a.optimise:  sys.exit( "--optimise : x86-64 seulement" )
		if not shutil.which( emulateur ):  sys.exit( "EMULATEUR INTROUVABLE : %s (cible %s)" % ( emulateur, CIBLE ) )
		OPTION = "/TARGET_CPU=" + CIBLE + " "
	c = os.path.abspath( a.campagne )
	verifie_base( c, a )
	ref = reference( c )
	series = series_demandees( a )
	for s in series:
		for d in ( "travail", "journaux", "traces" ):  os.makedirs( os.path.join( c, d, s ), exist_ok = True )
	tests = inventaire( ref, series, a.filtre )
	fres = os.path.join( c, "resultats_booch.tsv" )
	lignes = {} if a.refaire else lit_resultats( fres )
	if a.verdicts:
		lignes = { k: r for k, r in lignes.items() if r[ 'verdict' ] not in a.verdicts.split( ',' ) }
	a_lancer = [ t for t in tests if ( t[ 'serie' ], t[ 'nom' ] ) not in lignes ]
	print( "%d programmes inventories, %d a lancer (%d deja dans resultats_booch.tsv)" % ( len( tests ), len( a_lancer ), len( tests ) - len( a_lancer ) ) )
	n = 0
	with concurrent.futures.ThreadPoolExecutor( max_workers = a.jobs ) as ex:
		futurs = { ex.submit( lance_un, a, c, ref, t ): t for t in a_lancer }
		for f in concurrent.futures.as_completed( futurs ):
			t = futurs[ f ]
			try:
				v, d, o, du = f.result()
			except Exception as e:
				v, d, o, du = 'HARNAIS', repr( e )[ :200 ], '-', 0
			lignes[ ( t[ 'serie' ], t[ 'nom' ] ) ] = { 'serie': t[ 'serie' ], 'programme': t[ 'nom' ], 'composant': t[ 'composant' ],
								  'verdict': v, 'oracle': o, 'detail': d, 'duree': "%.1f" % du }
			n += 1
			if n % 50 == 0 or n == len( a_lancer ):
				ecrit( fres, lignes )
				print( "  %d/%d" % ( n, len( a_lancer ) ), flush = True )
	ecrit( fres, lignes )


# ---------------------------------------------------------------------------------------------------------- rapport

def cmd_rapport( a ):
	c = os.path.abspath( a.campagne )
	lignes = lit_resultats( os.path.join( c, "resultats_booch.tsv" ) )
	if not lignes:  sys.exit( "PAS DE RESULTATS dans " + c )
	out = []
	out.append( "CAMPAGNE BOOCH (composants Ada 83 de G. Booch, 1987) -- TLALOC" )
	f = os.path.join( c, "EMPREINTE_EXE" )
	if os.path.exists( f ):  out.append( "compilateur : " + open( f ).read().strip() )
	out.append( "" )
	comp = collections.Counter( l[ 2 ] for l in lit_tsv( os.path.join( c, "resultats_compil.tsv" ) )[ 1: ] )
	out.append( "BIBLIOTHEQUE : %d sources ; %s" % ( sum( comp.values() ), ", ".join( "%d %s" % ( comp[ v ], v ) for v in sorted( comp ) ) ) )
	out.append( "" )
	par = collections.defaultdict( collections.Counter )
	orac = collections.defaultdict( collections.Counter )
	for ( s, n ), r in lignes.items():
		par[ s ][ r[ 'verdict' ] ] += 1
		orac[ s ][ r[ 'oracle' ] ] += 1
	vus = [ v for v in ORDRE if any( par[ s ][ v ] for s in par ) ] + sorted( { v for s in par for v in par[ s ] } - set( ORDRE ) )
	out.append( "VERDICTS, par rapport aux traces de reference de TLALOC (temoins : verdict de REPORT)" )
	out.append( "%-7s %6s " % ( "serie", "progr." ) + " ".join( "%15s" % v for v in vus ) + "   objet" )
	tot = collections.Counter()
	for s in SERIES:
		if s not in par:  continue
		out.append( "%-7s %6d " % ( s, sum( par[ s ].values() ) ) + " ".join( "%15d" % par[ s ][ v ] for v in vus ) + "   " + SERIES[ s ][ 1 ] )
		tot.update( par[ s ] )
	out.append( "%-7s %6d " % ( "total", sum( tot.values() ) ) + " ".join( "%15d" % tot[ v ] for v in vus ) )
	out.append( "" )
	ovus = [ o for o in ( 'GNAT_IDENTIQUE', 'GNAT_BLOCAGE_COMMUN', 'GNAT_ECART', '-' ) if any( orac[ s ][ o ] for s in orac ) ]
	if any( set( orac[ s ] ) != { '-' } for s in orac ):
		out.append( "ORACLE : la trace obtenue contre la trace de GNAT 14.2 gardee ( - : pas de trace GNAT comparable )" )
		out.append( "%-7s " % "serie" + " ".join( "%20s" % o for o in ovus ) )
		for s in SERIES:
			if s in orac and set( orac[ s ] ) != { '-' }:  out.append( "%-7s " % s + " ".join( "%20d" % orac[ s ][ o ] for o in ovus ) )
		out.append( "" )
	mauvais = [ r for k, r in sorted( lignes.items() ) if r[ 'verdict' ] not in BONS ]
	if comp and set( comp ) != { 'OK' }:
		out.append( "SOURCES DE LA BIBLIOTHEQUE NON COMPILES" )
		for l in lit_tsv( os.path.join( c, "resultats_compil.tsv" ) )[ 1: ]:
			if l[ 2 ] != 'OK':  out.append( "  %-70s %-8s %s" % ( l[ 0 ], l[ 2 ], ( l[ 4 ] if len( l ) > 4 else '' )[ :150 ] ) )
		out.append( "" )
	if mauvais:
		out.append( "PROGRAMMES NON CONFORMES A LA REFERENCE : %d" % len( mauvais ) )
		for r in mauvais:
			out.append( "  %-5s %-5s %-16s %-60s %s" % ( r[ 'serie' ], r[ 'programme' ], r[ 'verdict' ], r[ 'composant' ][ :60 ], r[ 'detail' ][ :200 ] ) )
	else:
		out.append( "TOUS LES PROGRAMMES SONT CONFORMES A LA REFERENCE (%d)" % len( lignes ) )
	texte = "\n".join( out ) + "\n"
	with open( os.path.join( c, "RAPPORT_BOOCH.txt" ), "w" ) as h:  h.write( texte )
	print( texte, end = '' )


def main():
	ap = argparse.ArgumentParser( description = "campagne Booch pour TLALOC" )
	ap.add_argument( "--campagne", default = os.path.join( ICI, "run" ), help = "repertoire de travail" )
	sp = ap.add_subparsers( dest = "cmd", required = True )
	p = sp.add_parser( "prepare" )
	p.add_argument( "--cible", choices = sorted( CIBLES ), default = "X86_64", help = "lot 8 : ARMV6 prepare la bibliotheque du profil P32 (bin/comp_PREDEFS_P32 d'abord)" )
	p.add_argument( "--tlaloc", default = os.path.join( DEPOT, "bin", "TLALOC.x86exe" ) )
	p.add_argument( "--booch", default = os.path.join( ICI, "src" ), help = "les 1 002 sources Booch, jamais modifies" )
	p.add_argument( "--reference", default = os.path.join( ICI, "doc", "tests_booch_reference.zip" ),
			help = "archive des programmes d'essai et des traces de reference" )
	p = sp.add_parser( "lance" )
	p.add_argument( "--series", default = None, help = "liste separee par des virgules ; defaut : toutes (" + ",".join( SERIES ) + ")" )
	p.add_argument( "--filtre", default = None, help = "expression reguliere sur la ligne de liste.tsv : '^F0[0-4]', 'Stack_'" )
	p.add_argument( "--jobs", type = int, default = os.cpu_count() or 1 )
	p.add_argument( "--delai-compil", type = int, default = 300 )
	p.add_argument( "--delai-exec", type = int, default = 60 )
	p.add_argument( "--delai-exec-memoire", type = int, default = 300 )
	p.add_argument( "--delai-exec-taches", type = int, default = 120 )
	p.add_argument( "--delai-blocage", type = int, default = 10, help = "B07 : programmes dont l'interblocage est voulu" )
	p.add_argument( "--garder", action = "store_true", help = "garder le repertoire de travail des programmes non identiques" )
	p.add_argument( "--refaire", action = "store_true", help = "ignorer resultats_booch.tsv" )
	p.add_argument( "--verdicts", default = None, help = "ne relancer que les programmes ayant ces verdicts" )
	p.add_argument( "--base-perimee-ok", action = "store_true" )
	p.add_argument( "--cible", choices = sorted( CIBLES ), default = "X86_64", help = "lot 5 : cible des programmes ; ARM64 et RISCV64 passent par qemu" )
	p.add_argument( "--optimise", action = "store_true", help = "lot 2 : les programmes sont codes par MAKE /OPTIMIZE" )
	p = sp.add_parser( "rapport" )
	a = ap.parse_args()
	if getattr( a, 'cible', None ) == 'ARMV6':						# lot 8 : profil P32
		global RUNTIME
		os.environ[ 'QEMU_CPU' ] = 'arm1176'						# celui de la Raspberry Pi B+
		RUNTIME = os.path.join( DEPOT, "PROJECTS", "runtime_p32", "src" )
	{ "prepare": cmd_prepare, "lance": cmd_lance, "rapport": cmd_rapport }[ a.cmd ]( a )

if __name__ == "__main__":
	main()
