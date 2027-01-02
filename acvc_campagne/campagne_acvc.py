#!/usr/bin/env python3
# -----------------------------------------------------------------------------------------------------------------------
# SPDX-License-Identifier: GPL-3.0-or-later
#
# campagne_acvc.py -- campagne ACVC 1.11 (tests C, executables auto-verifiants) pour TLALOC, HORS TASKING.
#
#   prepare		construit le repertoire de campagne : copies PRIVEES des executables (le depot n'est pas
#			touche), bibliotheque de base (predefinis + REPORT) pour TLALOC et, si fourni, pour T1 (gnat).
#   lance		compile / BIND / CODE / execute chaque test, ecrit un verdict par test dans resultats.tsv
#   rapport		agrege resultats.tsv : par chapitre, par section du LRM, Pareto des sites de defaut
# -----------------------------------------------------------------------------------------------------------------------

import argparse, collections, concurrent.futures, csv, os, re, shutil, struct, subprocess, sys, time

ICI	= os.path.dirname( os.path.abspath( __file__ ) )
DEPOT	= os.path.dirname( ICI )						# 11/12 : ancre sur le script, plus sur le repertoire courant
RUNTIME	= os.path.join( DEPOT, "src", "runtime" )				# sources du runtime (PROJECTS/runtime en est la bibliotheque)

PREDEFS	= [ "_standrd.ads", "system.ads", "machine_code.ads", "calendar.ads", "io_exceptions.ads", "appels_systeme.ads", "text_io.ads",
	    "direct_io.ads", "sequential_io.ads", "unchecked_conversion.ads", "unchecked_deallocation.ads", "tasking.ads",
	    "_standrd.adb", "calendar.adb", "text_io.adb", "appels_systeme.adb", "direct_io.adb", "sequential_io.adb",
	    "tasking.adb" ]							# lot T1 (tasking, etape 1)
SUPPORT	= [ "repspec.ada", "repbody.ada" ]
SUPPORT_OPT	= [ "checkfile.ada", "enumchek.ada", "lencheck.ada" ]
SUPPORT_13	= [ "fcndecl.ada", "spprt13.ada" ]			# lot 72 : support des clauses d'adresse (cd5*)
BASE_MINIMALE	= [ "ADA__LIB.CAT", "_STANDRD.DCL", "TEXT_IO.BDY", "TASKING.BDY", "REPORT.BDY" ]	# 11/12 : verifie_base

RE_FICHIER	= re.compile( r'^(c[0-9a-e](?:\d{4}|[0-9a-z]\d{3}|\d[a-z]\d{2})[a-z])(\d|[a-z])?(m)?\.(ada|dep|tst)$' )
def re_fichier( serie ):								# lot 94 : series C et A (meme protocole REPORT)
	return re.compile( r'^(' + serie + r'[0-9a-e](?:\d{4}|[0-9a-z]\d{3}|\d[a-z]\d{2})[a-z])(\d|[a-z])?(m)?\.(ada|dep|tst|ads|adb)$' )	# .ads avant .adb (a38199c)
	# lot 104 : la section peut contenir une lettre (c35a02a, c4a010a, c54a42a) : 314 tests C et 27 tests A
	# n'etaient pas inventories
RE_TASKING	= re.compile( r"\b(task\b|accept\s|abort\s|select\b|terminate\s*;|entry\s)|'(callable|terminated|count)\b", re.I )
RE_RETIRE	= re.compile( r'^([A-E][0-9A-E](?:\d{4}|[0-9A-Z]\d{3}|\d[A-Z]\d{2})[A-Z])\w*\s*:' )
RE_ERREUR	= re.compile( r'^\s*\^ col \d+: (.*)$' )
RE_TROU		= re.compile( r'^!! TROU (.*)$' )
RE_EXC		= re.compile( r'EXCEPTION NON RATTRAPEE : *(\S*)' )
RE_GNAT_RAISE	= re.compile( r'^raised (\S+) : (\S+?):(\d+) ?(.*)$' )
RE_LOAD		= re.compile( r'^Load address: (0x[0-9a-f]+)' )
RE_REFUS_10_3	= re.compile( r"NON DISPONIBLE POUR L'INSTANCIER \(LRM 10\.3\)" )
RE_APPLICABILITE	= re.compile( r'^\s*--\s*APPLICABILITY CRITERIA', re.M )

CHAP_LRM	= { 'a': '10', 'b': '11', 'c': '12', 'd': '13', 'e': '14' }

RE_MACRO	= re.compile( r'\$([A-Z][A-Z_0-9]*)' )
MACROS_DEF	= os.path.join( ICI, "macros_tlaloc.dfs" )
	# lot 72 : substitution des macros ACVC (fichiers .tst) comme MACROSUB ; valeurs TLALOC dans
	# macros_tlaloc.dfs (format de support/MACRO.DFS), macros de longueur calculees depuis MAX_IN_LEN
	# (regles de support/getsubs.adb, CALC_MAX_VALS).

def lit_macros( fichier ):
	m = {}
	if not os.path.exists( fichier ):  return m
	for l in open( fichier, errors = 'replace' ):
		l = l.rstrip( '\n' )
		if not l.strip() or l.lstrip().startswith( '--' ):  continue
		x = l.strip().split( None, 1 )
		m[ x[ 0 ] ] = x[ 1 ].strip() if len( x ) > 1 else ''
	n = int( m.get( 'MAX_IN_LEN', '0' ) )
	if n:
		h = ( n + 1 ) // 2
		m.update( {
			'BIG_ID1':			'A' * ( n - 1 ) + '1',
			'BIG_ID2':			'A' * ( n - 1 ) + '2',
			'BIG_ID3':			'A' * h + '3' + 'A' * ( n - h - 1 ),
			'BIG_ID4':			'A' * h + '4' + 'A' * ( n - h - 1 ),
			'BIG_STRING1':			'"' + 'A' * h + '"',
			'BIG_STRING2':			'"' + 'A' * ( n - h - 1 ) + '1"',
			'MAX_STRING_LITERAL':		'"' + 'A' * ( n - 2 ) + '"',
			'BIG_INT_LIT':			'0' * ( n - 3 ) + '298',
			'BIG_REAL_LIT':			'0' * ( n - 5 ) + '690.0',
			'MAX_LEN_INT_BASED_LITERAL':	'2:' + '0' * ( n - 5 ) + '11:',
			'MAX_LEN_REAL_BASED_LITERAL':	'16:' + '0' * ( n - 7 ) + 'F.E:',
			'BLANKS':			' ' * ( n - 20 ) } )
	return m

MACROS	= lit_macros( MACROS_DEF )
if not MACROS:
	sys.exit( "MACROS ACVC ABSENTES : %s introuvable ou vide -- le placer a cote de campagne_acvc.py" % MACROS_DEF )
	# 3/12 : sans ce fichier, les 96 tests .tst etaient ecartes (NON_SUBSTITUE) et la regle du type
	# predefini absent classait toute erreur en NA_REJET (motif vide) : decompte faux, sans alerte
TYPES_ABSENTS	= [ MACROS[ m ] for m in ( 'NAME', 'FLOAT_NAME', 'FIXED_NAME' ) if MACROS.get( m, '' ).startswith( 'NO_SUCH_' ) ]
SPPRT13_TST	= "$VARIABLE_ADDRESS $VARIABLE_ADDRESS1 $VARIABLE_ADDRESS2 $ENTRY_ADDRESS $ENTRY_ADDRESS1 $ENTRY_ADDRESS2"

def macros_manquantes( texte ):
	return sorted( { x for x in RE_MACRO.findall( texte ) if x not in MACROS } )

def substitue( texte ):
	return RE_MACRO.sub( lambda x: MACROS.get( x.group( 1 ), x.group( 0 ) ), texte )

def installe_sources( t, w ):
	# copie les fichiers du test dans w ; un .tst est ecrit substitue sous le nom <radical>.ada
	res = []
	for n, m, p in t[ 'fichiers' ]:
		if p.endswith( '.tst' ):
			d = os.path.join( w, os.path.splitext( os.path.basename( p ) )[ 0 ] + ".ada" )
			open( d, "w" ).write( substitue( open( p, errors = 'replace' ).read() ) )
		else:
			d = os.path.join( w, os.path.basename( p ) )
			shutil.copy( p, d )
		res.append( ( n, m, d ) )
	return res


def patch_memsz( fichier, reserve ):
	with open( fichier, 'r+b' ) as h:
		b = bytearray( h.read( 128 ) )
		if b[ :4 ] != b'\x7fELF'  or  b[ 4 ] == 1:  return				# ELF de 32 bits : rien a rogner (lot 8)
		phoff  = struct.unpack_from( '<Q', b, 32 )[ 0 ]
		filesz = struct.unpack_from( '<Q', b, phoff + 32 )[ 0 ]
		memsz  = struct.unpack_from( '<Q', b, phoff + 40 )[ 0 ]
		if memsz > filesz + reserve:
			struct.pack_into( '<Q', b, phoff + 40, filesz + reserve )
			h.seek( 0 ); h.write( b )

def plante( rc ):
	"""Code de retour de TLALOC : 0 tout a reussi, 2 un ordre a ete refuse (erreurs dans le source, unite non liee) ;
	tout autre code est un arret du compilateur (1 : exception non rattrapee, negatif : signal). None : delai depasse."""
	return rc is not None and rc not in ( 0, 2 )

def pile_max():
	try:
		import resource
		dur = resource.getrlimit( resource.RLIMIT_STACK )[ 1 ]
		veut = 1 << 30
		if dur != resource.RLIM_INFINITY:  veut = min( veut, dur )
		resource.setrlimit( resource.RLIMIT_STACK, ( veut, dur ) )
	except Exception:
		pass

CIBLES	= { 'X86_64': ( ".x86exe", None ), 'ARM64': ( ".arm64exe", "qemu-aarch64" ), 'RISCV64': ( ".riscv64exe", "qemu-riscv64" ),
	    'ARMV6': ( ".armv6exe", "qemu-arm" ) }
	# lot 5 : cible des programmes de test -> suffixe de l'executable, emulateur (le compilateur, lui, reste en x86-64)

def cible_de( a ):
	return getattr( a, 'cible', None ) or 'X86_64'

def choisit_profil( a ):
	"""Lot 8 : ARMV6 est du profil P32, qui a son runtime (bin/comp_PREDEFS_P32 en ecrit les sources) et ses macros."""
	global RUNTIME, MACROS, TYPES_ABSENTS
	if cible_de( a ) != 'ARMV6':  return
	os.environ[ 'QEMU_CPU' ] = 'arm1176'							# celui de la Raspberry Pi B+ : rien d'ARMv7
	RUNTIME	= os.path.join( DEPOT, "PROJECTS", "runtime_p32", "src" )
	MACROS	= lit_macros( os.path.join( ICI, "macros_tlaloc_p32.dfs" ) )
	if not MACROS:  sys.exit( "MACROS ACVC ABSENTES : macros_tlaloc_p32.dfs" )
	TYPES_ABSENTS	= [ MACROS[ m ] for m in ( 'NAME', 'FLOAT_NAME', 'FIXED_NAME' ) if MACROS.get( m, '' ).startswith( 'NO_SUCH_' ) ] + [ "LONG_INTEGER", "LONG_FLOAT" ]

def verifie_cible( a ):
	emulateur = CIBLES[ cible_de( a ) ][ 1 ]
	if emulateur and not shutil.which( emulateur ):  sys.exit( "EMULATEUR INTROUVABLE : %s (cible %s)" % ( emulateur, cible_de( a ) ) )
	if emulateur and getattr( a, 'optimise', False ):  sys.exit( "--optimise : x86-64 seulement" )

def appel( exe_dir, exe, commande, delai ):
	try:
		p = subprocess.run( [ os.path.join( exe_dir, exe ) ], input = commande + "\n", cwd = exe_dir,
				    capture_output = True, text = True, errors = 'replace', timeout = delai, preexec_fn = pile_max )
		return p.returncode, p.stdout + p.stderr, False
	except subprocess.TimeoutExpired as e:
		return None, ( e.stdout or b'' ).decode( errors = 'replace' ) if isinstance( e.stdout, bytes ) else ( e.stdout or '' ), True

def section_lrm( nom ):
	c = nom[ 1 ]
	return ( CHAP_LRM.get( c, c ) + '.' + nom[ 2 ] )

def code_sans_commentaires( texte ):
	return '\n'.join( l.split( '--' )[ 0 ] for l in texte.splitlines() )


def prepare_exe_dir( src_exe, dest, reserve ):
	os.makedirs( dest, exist_ok = True )
	if os.path.exists( os.path.join( dest, "diana.bin" ) ):			# 29/12 : ecrit par l'executable precedent, dans SA
		os.remove( os.path.join( dest, "diana.bin" ) )			# representation ; le nouveau le refait depuis diana.tbl
	for f in ( "diana.tbl", "parse.bin" ):
		shutil.copy( os.path.join( DEPOT, "bin", f ), dest )
	cible = os.path.join( dest, os.path.basename( src_exe ) )
	shutil.copy( src_exe, cible )
	patch_memsz( cible, reserve )
	with open( os.path.join( dest, "EXE" ), "w" ) as h:			# l'executable de la campagne, nomme :
		h.write( os.path.basename( src_exe ) + "\n" )			# d'autres peuvent trainer dans le repertoire
	return os.path.basename( src_exe )

def exe_de( exe_dir, suffixes ):
	"""Executable enregistre par prepare ; a defaut (ancienne campagne), le seul candidat, sinon erreur."""
	f = os.path.join( exe_dir, "EXE" )
	if os.path.exists( f ):  return open( f ).read().strip()
	cand = sorted( x for x in os.listdir( exe_dir ) if x.endswith( suffixes ) )
	if len( cand ) != 1:  sys.exit( "plusieurs executables dans %s : %s -- refaire prepare" % ( exe_dir, cand ) )
	return cand[ 0 ]

def prepare_base( exe_dir, exe, base, acvc ):
	manquants = [ p for p in [ os.path.join( RUNTIME, f ) for f in PREDEFS ]
				 + [ os.path.join( acvc, "support", f ) for f in SUPPORT + SUPPORT_OPT + [ "spprt13sp.tst" ] ]
		      if not os.path.exists( p ) ]
	if manquants:								# 11/12 : rien n'est touche tant qu'il manque un source
		sys.exit( "SOURCES INTROUVABLES, base non preparee :\n  " + "\n  ".join( manquants ) )
	if os.path.exists( base ):  shutil.rmtree( base )
	os.makedirs( os.path.join( base, "ADA__LIB" ) )
	with open( os.path.join( base, "ADA__LIB", "ADA__LIB.CTL" ), "w", newline = '' ) as h:
		h.write( "P ./ADA__LIB/\r\nT 1000\r\n" )
	for f in PREDEFS:
		shutil.copy( os.path.join( RUNTIME, f ), base )
	for f in SUPPORT:
		shutil.copy( os.path.join( acvc, "support", f ), base )
	for f in SUPPORT_OPT:
		shutil.copy( os.path.join( acvc, "support", f ), base )
	texte = open( os.path.join( ICI, "fcndecl_tlaloc.ada" ) ).read()								# lot 72 : SPPRT13
	if 'runtime_p32' in RUNTIME:  texte = texte.replace( "LONG_INTEGER", "INTEGER" )						# lot 8
	open( os.path.join( base, "fcndecl.ada" ), "w" ).write( texte )
	open( os.path.join( base, "spprt13.ada" ), "w" ).write( substitue( open( os.path.join( acvc, "support", "spprt13sp.tst" ), errors = 'replace' ).read() ) )
	lib = os.path.join( base, "ADA__LIB" )
	for f in PREDEFS + SUPPORT + SUPPORT_OPT + SUPPORT_13:
		avant = set( os.listdir( lib ) )
		rc, out, _ = appel( exe_dir, exe, "COMPILE /PROJECT=" + base + "/ " + f, 120 )
		ok = rc == 0 and "..... Ok" in out and not RE_ERREUR.search( out ) and not RE_EXC.search( out )
		print( ( "  ok  " if ok else "  KO  " ) + f )
		if not ok:
			print( out )
			if f not in SUPPORT_OPT + SUPPORT_13:  sys.exit( 1 )
			for x in set( os.listdir( lib ) ) - avant:  os.remove( os.path.join( lib, x ) )
	for f in os.listdir( os.path.join( base, "ADA__LIB" ) ):
		if f == "$$$.TMP":  os.remove( os.path.join( base, "ADA__LIB", f ) )

def cmd_prepare( a ):
	c = os.path.abspath( a.campagne )
	os.makedirs( c, exist_ok = True )
	print( "TLALOC :", a.tlaloc )
	exe = prepare_exe_dir( a.tlaloc, os.path.join( c, "tlaloc_bin" ), a.reserve )
	prepare_base( os.path.join( c, "tlaloc_bin" ), exe, os.path.join( c, "base_tlaloc" ), a.acvc )
	if a.t1:
		print( "T1 :", a.t1 )
		exe = prepare_exe_dir( a.t1, os.path.join( c, "t1_bin" ), a.reserve )
		prepare_base( os.path.join( c, "t1_bin" ), exe, os.path.join( c, "base_t1" ), a.acvc )


def inventaire( acvc, chapitres, motif, serie = 'c', tasking = 'oui' ):
	retires = set()
	for l in open( os.path.join( acvc, "wdrwn83.txt" ), errors = 'replace' ):
		m = RE_RETIRE.match( l.strip() )
		if m:  retires.add( m.group( 1 ).lower() )
	tests = collections.OrderedDict()
	RE_F = re_fichier( serie )
	for ch in sorted( os.listdir( os.path.join( acvc, serie + "tests" ) ) ):
		if chapitres and ch not in chapitres:  continue
		rep = os.path.join( acvc, serie + "tests", ch )
		for f in sorted( os.listdir( rep ) ):
			m = RE_F.match( f )
			if not m:  continue
			t = tests.setdefault( m.group( 1 ), { 'nom': m.group( 1 ), 'chap': ch, 'fichiers': [] } )
			g2 = m.group( 2 ) or '0'
			rang = int( g2 ) if g2.isdigit() else 10 + ord( g2 ) - ord( 'a' )		# lot 93 : lettre apres les chiffres
			rang = 3 * rang + { 'ads': 0, 'adb': 2 }.get( m.group( 4 ), 1 )		# lot 94 : specification, puis corps
			t[ 'fichiers' ].append( ( rang, bool( m.group( 3 ) ), os.path.join( rep, f ) ) )
	res = []
	for nom, t in tests.items():
		if motif and not re.search( motif, nom ):  continue
		t[ 'fichiers' ].sort()
		textes = [ open( p, errors = 'replace' ).read() for _, _, p in t[ 'fichiers' ] ]
		t[ 'statut' ] = None
		if nom in retires:
			t[ 'statut' ] = 'RETIRE'
		elif any( RE_TASKING.search( code_sans_commentaires( x ) ) for x in textes ):
			t[ 'tasking' ] = True						# lot E5 : lance, avec son propre delai d'execution
			if tasking == 'non':  t[ 'statut' ] = 'TASKING'
		elif any( p.endswith( '.tst' ) and macros_manquantes( x ) for ( _, _, p ), x in zip( t[ 'fichiers' ], textes ) ) \
		     or any( re.search( r'\bWITH\s+SPPRT13', x, re.I ) for x in textes ) and macros_manquantes( SPPRT13_TST ):
			t[ 'statut' ] = 'NON_SUBSTITUE'
		t[ 'principal' ] = unite_principale( t, textes )
		if tasking == 'seuls' and not t.get( 'tasking' ):  continue		# lot E5 : le seul chapitre 9 (et ses voisins)
		res.append( t )
	return res

def unite_principale( t, textes ):
	for ( n, m, p ) in t[ 'fichiers' ]:
		if m:  return os.path.splitext( os.path.basename( p ) )[ 0 ].upper()
	if len( t[ 'fichiers' ] ) == 1:
		return os.path.splitext( os.path.basename( t[ 'fichiers' ][ 0 ][ 2 ] ) )[ 0 ].upper()
	cand = None
	for ( n, m, p ), x in zip( t[ 'fichiers' ], textes ):
		stem = os.path.splitext( os.path.basename( p ) )[ 0 ].upper()
		if re.search( r'^\s*PROCEDURE\s+' + stem + r'\s+IS', x, re.I | re.M ):  cand = stem
	return cand or os.path.splitext( os.path.basename( t[ 'fichiers' ][ -1 ][ 2 ] ) )[ 0 ].upper()


def compile_serie( exe_dir, exe, w, fichiers, delai ):
	journal = []
	for _, _, p in fichiers:
		f = os.path.basename( p )
		rc, out, dd = appel( exe_dir, exe, "COMPILE /PROJECT=" + w + "/ " + f, delai )
		journal.append( "$ COMPILE " + f + "\n" + out )
		if dd:  return 'COMPIL_DELAI', f, journal
		trous = [ m.group( 1 ) for m in map( RE_TROU.match, out.splitlines() ) if m ]
		if trous:  return 'TROU', trous[ 0 ], journal
		if plante( rc ) or RE_EXC.search( out ) or "unhandled exception" in out:
			return 'COMPIL_PLANTE', f, journal
		ls = out.splitlines()
		errs = [ ( m.group( 1 ), ls[ i - 1 ] if i else '' ) for i, m in enumerate( map( RE_ERREUR.match, ls ) ) if m ]
		if errs:
			reels = [ e for e, src in errs if not re.search( r'N/?A\s*=>\s*ERROR', src, re.I ) and not RE_ERREUR.match( src ) ]
			if not reels and all( re.search( r'N/?A\s*=>\s*ERROR', src, re.I ) for e, src in errs if not RE_ERREUR.match( src ) ):
				return 'NA_REJET', errs[ 0 ][ 0 ], journal
			na = [ e for e, src in errs if re.search( r'N/?A\s*=>\s*ERROR', src, re.I ) ]
			if na:  return 'NA_REJET', na[ 0 ] + " (+ erreurs consecutives)", journal
				# lot 72 : une ligne N/A => ERROR rejetee rend le test non applicable ; les erreurs
				# qui suivent (type inexistant reutilise plus loin) en sont la consequence
			refus = [ e for e in reels if RE_REFUS_10_3.search( e ) ]
			if refus and len( refus ) == len( reels ) and any( RE_APPLICABILITE.search( open( q, errors = 'replace' ).read() ) for _, _, q in fichiers ):
				return 'NA_REJET', refus[ 0 ] + " (critere d'applicabilite)", journal
				# lot 78 : corps generique compile dans un autre fichier, apres l'unite qui l'instancie : le refus
				# (LRM 10.3) est celui que le test declare non applicable (APPLICABILITY CRITERIA : ca2009c, ca2009f)
			trop = [ e for e in reels if 'TOO LARGE FOR IMPLEMENTATION' in e  or  'FIXED TYPE TOO LARGE' in e ]		# lot 8 : DELTA 2.0 ** (-48) en P32
			if trop and ( len( trop ) == len( reels )  or  'FIXED' in trop[ 0 ] ) and any( RE_APPLICABILITE.search( x ) and re.search( r'N/?A\s*=>\s*ERROR', x, re.I )
			                                                  for x in ( open( q, errors = 'replace' ).read() for _, _, q in fichiers ) ):
				return 'NA_REJET', trop[ 0 ] + " (critere d'applicabilite)", journal
				# lot 93 : c46012s -- DIGITS 23 non supporte, la declaration DOIT etre rejetee ; le
				# marqueur N/A => ERROR est sur l'en-tete de la procedure, pas sur la ligne rejetee
			longues = [ e for e in reels if 'LIGNE TROP LONGUE' in e ]
			if longues and any( re.search( r'ALLOW SOURCE LINES', open( q, errors = 'replace' ).read() ) for _, _, q in fichiers ):
				return 'NA_REJET', longues[ 0 ] + " (critere d'applicabilite : longueur de ligne)", journal
				# lot 93 : c24113w/x/y -- APPLICABILITY CRITERIA : lignes de 264 caracteres ; une
				# implementation qui ne les admet pas DOIT les rejeter (MAX_IN_LEN = 255 ici)
			absent = [ e for e, src in errs if TYPES_ABSENTS and re.search( r'\b(' + '|'.join( TYPES_ABSENTS ) + r')\b', e ) ]
			if absent:  return 'NA_REJET', absent[ 0 ] + " (type predefini absent)", journal
				# lot 72 : $NAME, $FLOAT_NAME, $FIXED_NAME valent un identificateur indefini quand le
				# type predefini n'existe pas (support/MACRO.DFS) : le rejet rend le test non applicable
			return 'COMPIL_ERREUR', ( reels or [ errs[ 0 ][ 0 ] ] )[ 0 ], journal
		anom = [ l for l in ls if "ANOMALIE" in l ]
		if anom:  return 'COMPIL_ERREUR', anom[ 0 ][ anom[ 0 ].find( "ANOMALIE" ): ][ :160 ], journal
		if "..... Ok" not in out:
			return 'COMPIL_ERREUR', ( out.strip().splitlines() or [ "?" ] )[ -1 ][ :160 ], journal
	return None, '', journal

def localise_t1( a, t, journal ):
	c = os.path.abspath( a.campagne )
	t1_dir = os.path.join( c, "t1_bin" )
	if not os.path.isdir( t1_dir ):  return ''
	exe = exe_de( t1_dir, ( ".exe", ) )
	w = os.path.join( c, "travail", t[ 'nom' ] + "_t1" )
	if os.path.exists( w ):  shutil.rmtree( w )
	shutil.copytree( os.path.join( c, "base_t1" ), w )
	v, d, j = compile_serie( t1_dir, exe, w, installe_sources( t, w ), a.delai_compil )
	journal.append( "==== REJEU T1 ====\n" + "\n".join( j ) )
	msg = message_finc( w, t )
	if not a.garder:  shutil.rmtree( w, ignore_errors = True )
	out = "\n".join( j )
	site, load, adrs = '', None, []
	lignes = out.splitlines()
	for i, l in enumerate( lignes ):
		m = RE_GNAT_RAISE.match( l )
		if m:  site = m.group( 1 ) + " @ " + m.group( 2 ) + ":" + m.group( 3 )
		m = RE_LOAD.match( l )
		if m:
			load = int( m.group( 1 ), 16 )
			if i + 2 < len( lignes ):  adrs = [ int( x, 16 ) for x in lignes[ i + 2 ].split() if x.startswith( '0x' ) ]
	if not site and v == 'TROU':  site = "TROU " + d
	if msg:  site += " «" + msg + "»"
	if load and adrs:
		offs = [ hex( x - load ) for x in adrs[ :8 ] if x > load ]
		try:
			s = subprocess.run( [ "addr2line", "-f", "-C", "-e", os.path.join( t1_dir, exe ) ] + offs,
					    capture_output = True, text = True, timeout = 20 ).stdout.splitlines()
			cadres = []
			for k in range( 0, len( s ) - 1, 2 ):
				fn, ou = s[ k ], os.path.basename( s[ k + 1 ].split( ' ' )[ 0 ] )
				if fn.startswith( ( "__gnat", "ada__exceptions", "system__" ) ) or ou.startswith( "a-" ):  continue
				cadres.append( fn.replace( "__", "." ) + "(" + ou + ")" )
			site += " <- " + " <- ".join( cadres[ :3 ] )
		except Exception:
			pass
	return site

def message_finc( w, t ):
	lib = os.path.join( w, "ADA__LIB" )
	base = set( os.listdir( os.path.join( os.path.dirname( os.path.dirname( w ) ), "base_t1", "ADA__LIB" ) ) )
	finc = [ f for f in os.listdir( lib ) if f.endswith( ".FINC" ) and f not in base ]
	if not finc:  return ''
	f = max( finc, key = lambda x: os.path.getmtime( os.path.join( lib, x ) ) )
	l = [ x.rstrip() for x in open( os.path.join( lib, f ), errors = 'replace' ) if x.strip() ]
	if not l:  return ''
	der = l[ -1 ].strip()
	if re.match( r"^('?;|!!)", der ):  return re.sub( r"^'?; *", '', der )[ :140 ]
	return ''

SUITES	= { 'ce2108b': 'ce2108a', 'ce2108d': 'ce2108c', 'ce2108f': 'ce2108e', 'ce2108h': 'ce2108g',
	    'ce3112b': 'ce3112a', 'ce3112d': 'ce3112c' }
	# lot 71 : le second test d'une paire lit les fichiers externes laisses par le premier (LRM 14.2.1 :
	# fichier nomme encore accessible, fichier temporaire disparu apres la fin du programme principal) :
	# il est lance apres lui et execute dans son repertoire de travail.

def lance_paire( a, t1, t2 ):
	r1 = lance_un( a, t1, garder = True )
	w1 = os.path.join( os.path.abspath( a.campagne ), "travail", t1[ 'nom' ] )
	r2 = lance_un( a, t2, exec_dir = w1 )
	if not a.garder:  shutil.rmtree( w1, ignore_errors = True )
	return r1, r2

def lance_un( a, t, garder = False, exec_dir = None ):
	c = os.path.abspath( a.campagne )
	exe_dir = os.path.join( c, "tlaloc_bin" )
	exe = exe_de( exe_dir, ( ".x86exe", ".exe" ) )
	w = os.path.join( c, "travail", t[ 'nom' ] )
	if os.path.exists( w ):  shutil.rmtree( w )
	shutil.copytree( os.path.join( c, "base_tlaloc" ), w )
	fichiers = installe_sources( t, w )
	t0 = time.time()
	verdict, detail, journal = compile_serie( exe_dir, exe, w, fichiers, a.delai_compil )
	if verdict == 'COMPIL_PLANTE':
		loc = localise_t1( a, t, journal )
		if loc:  detail = loc
	if verdict is None:
		u = t[ 'principal' ]
		suffixe, emulateur = CIBLES[ cible_de( a ) ]				# lot 5
		pour = "/TARGET_CPU=" + cible_de( a ) + " " if emulateur else ""
		for etape in ( "BIND", "CODE" ):
			opt = "/OPTIMIZE " if etape == "CODE" and getattr( a, 'optimise', False ) else ""	# lot 2
			if etape == "CODE" and getattr( a, 'debug', False ):  opt = "/DEBUG " + opt	# lot 7
			opt = pour + opt						# lot 5 : BIND et CODE pour la cible
			rc, out, dd = appel( exe_dir, exe, etape + " /PROJECT=" + w + "/ " + opt + u, a.delai_compil )
			journal.append( "$ " + etape + " " + opt + u + "\n" + out )
			if dd or rc != 0 or RE_EXC.search( out ):
				verdict, detail = etape + "_KO", diagnostic( rc, out, dd )
				break
		if verdict is None:
			x = os.path.join( w, "ADA__LIB", u + suffixe )
			if not os.path.exists( x ):
				verdict, detail = "CODE_KO", "executable absent"
			else:
				patch_memsz( x, a.reserve_test )
				os.chmod( x, 0o755 )
				delai = a.delai_exec_tasking if t.get( 'tasking' ) else a.delai_exec
				verdict, detail = execute( x, exec_dir or w, delai, journal, emulateur )
	duree = time.time() - t0
	with open( os.path.join( c, "journaux", t[ 'nom' ] + ".log" ), "w" ) as h:
		h.write( "\n".join( journal ) )
	if not ( a.garder or garder ):  shutil.rmtree( w, ignore_errors = True )
	return verdict, detail.replace( '\t', ' ' ), duree

def diagnostic( rc, out, dd ):
	if dd:  return "delai depasse"
	l = [ x.strip() for x in out.splitlines() if x.strip() ]
	fortes = [ x for x in l if re.search( r'dupliqu|erreur|error|inconnu|undefined|fault|illegal', x, re.I ) and not RE_EXC.search( x ) ]
	m = RE_EXC.search( out )
	s = ( fortes[ 0 ] if fortes else '' )
	if m:  s = ( s + " -> " if s else '' ) + m.group( 1 )
	if not s:  s = ( "signal %d" % -rc ) if rc is not None and rc < 0 else ( "rc=%s : " % rc ) + ( l[ -1 ] if l else '' )
	return s[ :200 ]

def execute( x, w, delai, journal, emulateur = None ):
	p = None
	try:
		for essai in range( 20 ):
			try:
				p = subprocess.run( [ emulateur, x ] if emulateur else [ x ], cwd = w, stdin = subprocess.DEVNULL, capture_output = True, timeout = delai )
				break
			except OSError as e:
				if e.errno != 26 or essai == 19:  raise
				time.sleep( 0.1 )
	except subprocess.TimeoutExpired:
		journal.append( "$ EXEC : delai depasse" )
		return "EXEC_DELAI", ""
	out = p.stdout.decode( errors = 'replace' ) + p.stderr.decode( errors = 'replace' )
	journal.append( "$ EXEC (rc=%d)\n" % p.returncode + out )
	l = out.splitlines()
	raisons = [ s.strip()[ 2: ].split( ' ', 1 )[ -1 ] for s in l if s.startswith( "   * " ) ]
	if any( s.startswith( "==== " ) and "PASSED" in s for s in l ):		return "PASSED", ""
	if any( s.startswith( "**** " ) for s in l ):				return "FAILED", ( raisons or [ "" ] )[ 0 ][ :160 ]
	if any( s.startswith( "++++ " ) for s in l ):				return "NON_APPLICABLE", ""
	if any( s.startswith( "!!!! " ) for s in l ):				return "TENTATIVE", ""
	m = RE_EXC.search( out )
	if m:									return "EXEC_EXCEPTION", m.group( 1 ) + ( " apres " + raisons[ 0 ][ :100 ] if raisons else "" )
	if p.returncode < 0:							return "EXEC_PLANTE", "signal %d" % -p.returncode
	return "INCOMPLET", "rc=%d" % p.returncode

def verifie_base( c, a, avec_t1 = True ):
	"""La base (predefinis, TEXT_IO...) doit avoir ete compilee par l'executable de la campagne : un
	executable remplace apres prepare (rebuild_t1m.sh) laisse une base PERIMEE, dont le code n'est pas
	celui du compilateur mesure -- regressions invisibles (TEXT_IO, 24/11)."""
	for bin_, base, suff in ( ( "tlaloc_bin", "base_tlaloc", ( ".x86exe", ".exe" ) ), ( "t1_bin", "base_t1", ( ".exe", ) ) ):
		exe_dir = os.path.join( c, bin_ )
		if bin_ == "t1_bin" and not avec_t1:  continue				# 11/12 : la serie B ne rejoue pas T1
		if bin_ == "tlaloc_bin" and not os.path.isdir( exe_dir ):
			sys.exit( "CAMPAGNE NON PREPAREE : %s absent -- lancer d'abord prepare" % exe_dir )
		if not os.path.isdir( exe_dir ):  continue					# pas de rejeu T1 : rien a verifier
		exe = os.path.join( exe_dir, exe_de( exe_dir, suff ) )
		lib = os.path.join( c, base, "ADA__LIB" )
		finc = [ os.path.join( lib, f ) for f in os.listdir( lib ) if f.endswith( ".FINC" ) ] if os.path.isdir( lib ) else []
		absents = [ u for u in BASE_MINIMALE if not os.path.exists( os.path.join( lib, u ) ) ]
		if absents:								# 11/12 : prepare interrompu -> base incomplete,
			sys.exit( "BASE INCOMPLETE : %s, manquent %s -- refaire prepare" % ( base, " ".join( absents ) ) )	# tout echouerait
		if not finc or os.path.getmtime( exe ) > min( os.path.getmtime( f ) for f in finc ) + 1:
			msg = "BASE PERIMEE OU ABSENTE : %s / %s -- refaire prepare" % ( exe, base )	# 24/11 : rejeu T1 sur base_t1 perimee ->
			if a.base_perimee_ok:  print( "ATTENTION " + msg )			# tous les plantages localises a lib_phase:960
			else:  sys.exit( msg + " (ou --base-perimee-ok)" )

def cmd_lance( a ):
	c = os.path.abspath( a.campagne )
	verifie_cible( a )							# lot 5
	verifie_base( c, a )
	for d in ( "travail", "journaux" ):  os.makedirs( os.path.join( c, d ), exist_ok = True )
	tests = inventaire( a.acvc, a.chapitres.split( ',' ) if a.chapitres else None, a.motif, a.serie, a.tasking )
	fres = os.path.join( c, "resultats.tsv" )
	deja = {}
	if os.path.exists( fres ) and not a.refaire:
		for r in csv.DictReader( open( fres ), delimiter = '\t' ):
			if a.verdicts and r[ 'verdict' ] in a.verdicts.split( ',' ):  continue
			deja[ r[ 'test' ] ] = r
	lignes = dict( deja )
	a_lancer = []
	for t in tests:
		if t[ 'statut' ]:
			lignes[ t[ 'nom' ] ] = ligne( t, t[ 'statut' ], '', 0 )
		elif t[ 'nom' ] not in deja:
			a_lancer.append( t )
	print( "%d tests inventories, %d a lancer (%d deja dans resultats.tsv)" % ( len( tests ), len( a_lancer ), len( deja ) ) )
	n = 0
	par_nom = { t[ 'nom' ]: t for t in a_lancer }
	seconds = { s for s, p in SUITES.items() if s in par_nom and p in par_nom }		# lot 71 : paires lancees ensemble
	with concurrent.futures.ThreadPoolExecutor( max_workers = a.jobs ) as ex:
		futurs = {}
		for t in a_lancer:
			if t[ 'nom' ] in seconds:  continue
			second = [ s for s in seconds if SUITES[ s ] == t[ 'nom' ] ]
			if second:  futurs[ ex.submit( lance_paire, a, t, par_nom[ second[ 0 ] ] ) ] = [ t, par_nom[ second[ 0 ] ] ]
			else:	    futurs[ ex.submit( lance_un, a, t ) ] = [ t ]
		for f in concurrent.futures.as_completed( futurs ):
			ts = futurs[ f ]
			try:
				rs = f.result()
				if len( ts ) == 1:  rs = [ rs ]
			except Exception as e:
				rs = [ ( "HARNAIS", repr( e )[ :160 ], 0 ) ] * len( ts )
			for t, ( v, d, du ) in zip( ts, rs ):
				lignes[ t[ 'nom' ] ] = ligne( t, v, d, du )
				n += 1
			if n % 25 == 0 or n == len( a_lancer ):
				ecrit( fres, lignes )
				print( "  %d/%d" % ( n, len( a_lancer ) ), flush = True )
	ecrit( fres, lignes )

def ligne( t, v, d, du ):
	return { 'test': t[ 'nom' ], 'chap': t[ 'chap' ], 'lrm': section_lrm( t[ 'nom' ] ), 'verdict': v,
		 'detail': d, 'duree': "%.1f" % du, 'fichiers': len( t[ 'fichiers' ] ) }

def ecrit( fres, lignes ):
	champs = [ 'test', 'chap', 'lrm', 'verdict', 'detail', 'duree', 'fichiers' ]
	with open( fres + ".tmp", "w", newline = '' ) as h:
		w = csv.DictWriter( h, champs, delimiter = '\t' )
		w.writeheader()
		for k in sorted( lignes ):  w.writerow( lignes[ k ] )
	os.replace( fres + ".tmp", fres )


ORDRE	= [ 'PASSED', 'NON_APPLICABLE', 'NA_REJET', 'TENTATIVE', 'FAILED', 'INCOMPLET', 'EXEC_EXCEPTION', 'EXEC_PLANTE', 'EXEC_DELAI',
	    'CODE_KO', 'BIND_KO', 'COMPIL_ERREUR', 'TROU', 'COMPIL_PLANTE', 'COMPIL_DELAI', 'HARNAIS' ]
NON_LANCES	= [ 'TASKING', 'NON_SUBSTITUE', 'RETIRE' ]
COURT	= { 'PASSED': 'PASS', 'NON_APPLICABLE': 'N/A', 'NA_REJET': 'N/A-R', 'TENTATIVE': 'TENT', 'FAILED': 'FAIL', 'INCOMPLET': 'INCPL',
	    'EXEC_EXCEPTION': 'X-EXC', 'EXEC_PLANTE': 'X-SIG', 'EXEC_DELAI': 'X-DEL', 'CODE_KO': 'CODE', 'BIND_KO': 'BIND',
	    'COMPIL_ERREUR': 'C-ERR', 'TROU': 'TROU', 'COMPIL_PLANTE': 'C-PLT', 'COMPIL_DELAI': 'C-DEL', 'HARNAIS': 'HARN' }

def normalise( v, d ):
	if v == 'COMPIL_PLANTE' or v == 'TROU':
		m = re.search( r'@ (\S+:\d+)', d )
		if v == 'TROU':  return "TROU " + re.sub( r' : DN_\w+$', '', d )
		if not m:  return "(non localise) " + d
		d = re.sub( r'<\d+\.\d+\]>', ']', d )
		msg = re.search( '«.*»', d )
		cadres = re.sub( ' «.*»', '', d ).split( ' <- ' )
		cle = cadres[ 0 ] + ( " " + msg.group( 0 ) if msg else '' )
		if re.search( r'@ idl[-.]', cle ):
			for f in cadres[ 1: ]:
				if not re.search( r'\(idl[-.]', f ):  return cle + " <- " + f
		return cle
	if v == 'COMPIL_ERREUR':
		return re.sub( r'\b[A-Z_0-9]+\b(?=\s*$)', '<id>', re.sub( r'"[^"]*"', '"<x>"', d ) )
	if v == 'EXEC_EXCEPTION':
		return d.split( ' apres ' )[ 0 ]
	return d

def cmd_rapport( a ):
	c = os.path.abspath( a.campagne )
	R = list( csv.DictReader( open( os.path.join( c, "resultats.tsv" ) ), delimiter = '\t' ) )
	sortie = []
	def p( s = '' ):  sortie.append( s )
	lances = [ r for r in R if r[ 'verdict' ] not in NON_LANCES ]
	tot = collections.Counter( r[ 'verdict' ] for r in R )
	p( "CAMPAGNE ACVC 1.11 -- TESTS %s -- TLALOC" % a.serie.upper() )
	p( "=======================================" )
	p()
	p( "Tests inventories : %d    non lances : %s" % ( len( R ), "  ".join( "%s %d" % ( k, tot[ k ] ) for k in NON_LANCES ) ) )
	p( "Tests lances      : %d" % len( lances ) )
	ok = tot[ 'PASSED' ] + tot[ 'NON_APPLICABLE' ] + tot[ 'NA_REJET' ]
	if lances:  p( "PASSED + N/A      : %d  (%.1f %% des lances)" % ( ok, 100.0 * ok / len( lances ) ) )
	p()
	for k in ORDRE:
		if tot[ k ]:  p( "  %-16s %5d" % ( k, tot[ k ] ) )
	def tableau( cle, titre ):
		p(); p( titre ); p( "-" * len( titre ) )
		cols = [ k for k in ORDRE if tot[ k ] ]
		p( "%-8s %5s  " % ( "", "lanc" ) + " ".join( "%5s" % COURT[ k ] for k in cols ) + "   %ok" )
		groupes = collections.defaultdict( list )
		for r in lances:  groupes[ r[ cle ] ].append( r )
		def tri( x ):
			try:  return [ int( y ) for y in x.split( '.' ) ]
			except ValueError:  return [ 99, x ]
		for g in sorted( groupes, key = tri ):
			cc = collections.Counter( r[ 'verdict' ] for r in groupes[ g ] )
			n = len( groupes[ g ] )
			p( "%-8s %5d  " % ( g, n ) + " ".join( "%5s" % ( cc[ k ] or '.' ) for k in cols )
			   + "   %3.0f" % ( 100.0 * ( cc[ 'PASSED' ] + cc[ 'NON_APPLICABLE' ] + cc[ 'NA_REJET' ] ) / n ) )
	tableau( 'chap', "PAR CHAPITRE" )
	tableau( 'lrm', "PAR SECTION DU LRM (nom du test : c34xxxx -> 3.4)" )
	for v, titre in ( ( 'TROU', "SITES TROU" ), ( 'COMPIL_PLANTE', "PLANTAGES DU COMPILATEUR (site T1)" ),
			  ( 'COMPIL_ERREUR', "REJETS A LA COMPILATION" ), ( 'EXEC_EXCEPTION', "EXCEPTIONS A L'EXECUTION" ),
			  ( 'FAILED', "ECHECS SIGNALES PAR LES TESTS" ), ( 'CODE_KO', "ECHECS CODE" ), ( 'BIND_KO', "ECHECS BIND" ) ):
		sel = [ r for r in lances if r[ 'verdict' ] == v ]
		if not sel:  continue
		grp = collections.defaultdict( list )
		for r in sel:  grp[ normalise( v, r[ 'detail' ] ) ].append( r[ 'test' ] )
		p(); p( "%s : %d tests, %d cles distinctes (Pareto)" % ( titre, len( sel ), len( grp ) ) ); p( "-" * 60 )
		for k, l in sorted( grp.items(), key = lambda kv: -len( kv[ 1 ] ) )[ :a.top ]:
			p( "%5d  %s" % ( len( l ), k[ :150 ] ) )
			p( "       ex. " + " ".join( sorted( l )[ :6 ] ) )
	texte = "\n".join( sortie ) + "\n"
	open( os.path.join( c, "RAPPORT.txt" ), "w" ).write( texte )
	print( texte )


def main():
	ap = argparse.ArgumentParser( description = "Campagne ACVC 1.11 (tests C, hors tasking) pour TLALOC" )
	ap.add_argument( "--campagne", default = os.path.join( DEPOT, "acvc_campagne", "run" ), help = "repertoire de travail" )
	ap.add_argument( "--acvc", default = os.path.join( DEPOT, "acvc83_11" ) )
	ap.add_argument( "--serie", default = "c", choices = [ "c", "a" ], help = "lot 94 : serie C ou A" )
	sp = ap.add_subparsers( dest = "cmd", required = True )
	p = sp.add_parser( "prepare" )
	p.add_argument( "--tlaloc", default = os.path.join( DEPOT, "bin", "TLALOC.x86exe" ) )
	p.add_argument( "--t1", default = None )
	p.add_argument( "--reserve", type = int, default = 4 << 30 )
	p.add_argument( "--cible", choices = sorted( CIBLES ), default = "X86_64", help = "lot 8 : ARMV6 prepare la base du profil P32 ; les autres ont la meme" )
	p = sp.add_parser( "lance" )
	p.add_argument( "--chapitres", default = None )
	p.add_argument( "--motif", default = None )
	p.add_argument( "--jobs", type = int, default = os.cpu_count() or 1 )
	p.add_argument( "--delai-compil", type = int, default = 60 )
	p.add_argument( "--delai-exec", type = int, default = 20 )
	p.add_argument( "--delai-exec-tasking", type = int, default = 400, help = "lot E5 : tests a taches (DELAY, attentes)" )
	p.add_argument( "--tasking", default = "oui", choices = [ "oui", "non", "seuls" ],
			help = "lot E5 : oui = tests a taches lances (defaut) ; non = verdict TASKING, non lances ; seuls = eux seuls" )
	p.add_argument( "--reserve-test", type = int, default = 1 << 30 )
	p.add_argument( "--garder", action = "store_true" )
	p.add_argument( "--refaire", action = "store_true" )
	p.add_argument( "--verdicts", default = None )
	p.add_argument( "--base-perimee-ok", action = "store_true", help = "lancer meme si l'executable est plus recent que la base" )
	p.add_argument( "--cible", choices = sorted( CIBLES ), default = "X86_64", help = "lot 5 : cible des tests ; ARM64 et RISCV64 passent par qemu" )
	p.add_argument( "--debug", action = "store_true", help = "lot 7 : les tests sont codes par CODE /DEBUG" )
	p.add_argument( "--optimise", action = "store_true", help = "lot 2 : les tests sont codes par CODE /OPTIMIZE" )
	p = sp.add_parser( "rapport" )
	p.add_argument( "--top", type = int, default = 25 )
	a = ap.parse_args()
	choisit_profil( a )
	{ "prepare": cmd_prepare, "lance": cmd_lance, "rapport": cmd_rapport }[ a.cmd ]( a )

if __name__ == "__main__":
	main()
