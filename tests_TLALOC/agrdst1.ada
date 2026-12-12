WITH REPORT; USE REPORT;
PROCEDURE AGRDST1 IS
	-- AFFECTATION (LRM 5.2) : L'EXPRESSION EST EVALUEE AVANT QUE LA VALEUR DE LA
	-- VARIABLE SOIT CHANGEE.  UN AGREGAT QUI LIT L'OBJET DE SA DESTINATION, QUAND
	-- LA DESTINATION EST UN COMPOSANT, UN ELEMENT DE TABLEAU OU UN OBJET DESIGNE.
	PROCEDURE ESSAI (N : IN INTEGER) IS
		TYPE V3 IS ARRAY (1 .. 3) OF INTEGER;
		TYPE VN IS ARRAY (1 .. N) OF INTEGER;					-- BORNES NON STATIQUES
		TYPE P IS
			RECORD
				A, B : INTEGER;
			END RECORD;
		SUBTYPE PETIT IS INTEGER RANGE 0 .. 5;
		TYPE DISC (D : PETIT := 2) IS
			RECORD
				A, B : INTEGER;
			END RECORD;
		TYPE VARI (D : PETIT := 2) IS
			RECORD
				CASE D IS
					WHEN 2 => A, B : INTEGER;
					WHEN OTHERS => C : INTEGER;
				END CASE;
			END RECORD;
		TYPE DYN IS								-- ARTICLE DE TAILLE NON STATIQUE
			RECORD
				V : VN;
				K : INTEGER;
			END RECORD;
		TYPE R IS
			RECORD
				A  : V3;
				Q  : P;
				VD : VN;
				DI : DISC;
				DC : DISC (2);
				VA : VARI;
				DY : DYN;
			END RECORD;
		TYPE TR IS ARRAY (1 .. 2) OF R;
		TYPE TP IS ARRAY (1 .. 2) OF P;
		TYPE TV IS ARRAY (1 .. 2) OF V3;
		TYPE TN IS ARRAY (1 .. 2) OF VN;
		TYPE TD IS ARRAY (1 .. 2) OF DISC;
		TYPE TY IS ARRAY (1 .. 2) OF DYN;
		TYPE MD IS ARRAY (1 .. 2, 1 .. 2) OF DISC;
		TYPE AR IS ACCESS R;
		TYPE AN IS ACCESS VN;
		TYPE AD IS ACCESS DISC;
		TYPE AY IS ACCESS DYN;
		X  : R;
		T  : TR;
		U  : TP;
		W  : TV;
		T1 : TN;
		T2 : TD;
		T3 : TY;
		M  : MD;
		L  : AR;
		L1 : AN;
		L2 : AD;
		L3 : AY;

		PROCEDURE INIT IS
		BEGIN
			X := (A => (1, 2, 3), Q => (4, 5), VD => (1, 2, 3), DI => (2, 4, 5), DC => (2, 4, 5),
			      VA => (2, 4, 5), DY => ((1, 2, 3), 7));
			T := (1 .. 2 => X);
			U := (1 .. 2 => (4, 5));
			W := (1 .. 2 => (1, 2, 3));
			T1 := (1 .. 2 => (1, 2, 3));
			T2 := (1 .. 2 => (2, 4, 5));
			T3 := (1 .. 2 => ((1, 2, 3), 7));
			M := (1 .. 2 => (1 .. 2 => (2, 4, 5)));
			L := NEW R'(X);
			L1 := NEW VN'(1, 2, 3);
			L2 := NEW DISC'(2, 4, 5);
			L3 := NEW DYN'((1, 2, 3), 7);
		END INIT;

		PROCEDURE VOIR (NOM : IN STRING; A, B, C : IN INTEGER; ATTENDU : IN INTEGER) IS
		BEGIN
			IF 100 * A + 10 * B + C /= ATTENDU THEN
				FAILED (NOM & " :" & INTEGER'IMAGE (100 * A + 10 * B + C) & ", ATTENDU" & INTEGER'IMAGE (ATTENDU));
			END IF;
		END VOIR;
	BEGIN
		-- COMPOSANT D'UNE VARIABLE
		INIT; X.A := (X.A (3), X.A (2), X.A (1)); VOIR ("X.A", X.A (1), X.A (2), X.A (3), 321);
		INIT; X.A := (3 => X.A (1), 1 => X.A (3), 2 => X.A (2)); VOIR ("X.A NOMME", X.A (1), X.A (2), X.A (3), 321);
		INIT; X.A := (1 .. 3 => X.A (1) + X.A (3)); VOIR ("X.A INTERVALLE", X.A (1), X.A (2), X.A (3), 444);
		INIT; X.Q := (X.Q.B, X.Q.A); VOIR ("X.Q", 0, X.Q.A, X.Q.B, 54);
		INIT; X.Q := (B => X.Q.A, A => X.Q.B); VOIR ("X.Q NOMME", 0, X.Q.A, X.Q.B, 54);
		INIT; X.VD := (X.VD (3), X.VD (2), X.VD (1)); VOIR ("X.VD", X.VD (1), X.VD (2), X.VD (3), 321);
		INIT; X.DI := (2, X.DI.B, X.DI.A); VOIR ("X.DI", 0, X.DI.A, X.DI.B, 54);
		INIT; X.DC := (2, X.DC.B, X.DC.A); VOIR ("X.DC", 0, X.DC.A, X.DC.B, 54);
		INIT; X.VA := (2, X.VA.B, X.VA.A); VOIR ("X.VA", 0, X.VA.A, X.VA.B, 54);
		INIT; X.DY := ((X.DY.V (3), X.DY.V (2), X.DY.V (1)), X.DY.V (1));
		VOIR ("X.DY", X.DY.V (1), X.DY.V (2), X.DY.V (3), 321); VOIR ("X.DY.K", 0, 0, X.DY.K, 1);
		INIT; X.DY.V := (X.DY.V (3), X.DY.V (2), X.DY.V (1)); VOIR ("X.DY.V", X.DY.V (1), X.DY.V (2), X.DY.V (3), 321);
		VOIR ("X.DY.K INTACT", 0, 0, X.DY.K, 7);

		-- COMPOSANT D'UN ELEMENT, ELEMENT
		INIT; T (2).A := (T (2).A (3), T (2).A (2), T (2).A (1)); VOIR ("T(2).A", T (2).A (1), T (2).A (2), T (2).A (3), 321);
		VOIR ("T(1).A INTACT", T (1).A (1), T (1).A (2), T (1).A (3), 123);
		INIT; T (1).Q := (T (1).Q.B, T (1).Q.A); VOIR ("T(1).Q", 0, T (1).Q.A, T (1).Q.B, 54);
		INIT; U (2) := (U (2).B, U (2).A); VOIR ("U(2)", 0, U (2).A, U (2).B, 54); VOIR ("U(1) INTACT", 0, U (1).A, U (1).B, 45);
		INIT; U (IDENT_INT (1)) := (U (1).B, U (2).A); VOIR ("U(I)", 0, U (1).A, U (1).B, 54);
		INIT; W (2) := (W (2)(3), W (2)(2), W (2)(1)); VOIR ("W(2)", W (2)(1), W (2)(2), W (2)(3), 321);
		INIT; T1 (2) := (T1 (2)(3), T1 (2)(2), T1 (2)(1)); VOIR ("T1(2)", T1 (2)(1), T1 (2)(2), T1 (2)(3), 321);
		INIT; T2 (2) := (2, T2 (2).B, T2 (2).A); VOIR ("T2(2)", 0, T2 (2).A, T2 (2).B, 54);
		INIT; T3 (2) := ((T3 (2).V (3), T3 (2).V (2), T3 (2).V (1)), T3 (2).V (1));
		VOIR ("T3(2)", T3 (2).V (1), T3 (2).V (2), T3 (2).V (3), 321); VOIR ("T3(2).K", 0, 0, T3 (2).K, 1);
		VOIR ("T3(1) INTACT", T3 (1).V (1), T3 (1).V (2), T3 (1).V (3), 123);
		INIT; T3 (1).V := (T3 (1).V (3), T3 (1).V (2), T3 (1).V (1)); VOIR ("T3(1).V", T3 (1).V (1), T3 (1).V (2), T3 (1).V (3), 321);
		INIT; M (1, 2) := (2, M (1, 2).B, M (1, 2).A); VOIR ("M(1,2)", 0, M (1, 2).A, M (1, 2).B, 54);
		VOIR ("M(2,1) INTACT", 0, M (2, 1).A, M (2, 1).B, 45);

		-- OBJET DESIGNE ET SES COMPOSANTS
		INIT; L.A := (L.A (3), L.A (2), L.A (1)); VOIR ("L.A", L.A (1), L.A (2), L.A (3), 321);
		INIT; L.Q := (L.Q.B, L.Q.A); VOIR ("L.Q", 0, L.Q.A, L.Q.B, 54);
		INIT; L.ALL.Q := (L.Q.B, L.ALL.Q.A); VOIR ("L.ALL.Q", 0, L.Q.A, L.Q.B, 54);
		INIT; L1.ALL := (L1 (3), L1 (2), L1 (1)); VOIR ("L1.ALL", L1 (1), L1 (2), L1 (3), 321);
		INIT; L2.ALL := (2, L2.B, L2.A); VOIR ("L2.ALL", 0, L2.A, L2.B, 54);
		INIT; L3.ALL := ((L3.V (3), L3.V (2), L3.V (1)), L3.V (1));
		VOIR ("L3.ALL", L3.V (1), L3.V (2), L3.V (3), 321); VOIR ("L3.K", 0, 0, L3.K, 1);

		-- L'AGREGAT NE LIT PAS LA DESTINATION : RIEN NE CHANGE
		INIT; X.A := (T (1).A (3), T (1).A (2), T (1).A (1)); VOIR ("X.A DEPUIS T", X.A (1), X.A (2), X.A (3), 321);
		INIT; U (1) := (X.Q.B, X.Q.A); VOIR ("U(1) DEPUIS X", 0, U (1).A, U (1).B, 54);
	END ESSAI;
BEGIN
	TEST ("AGRDST1", "AGREGAT QUI LIT L'OBJET DE SA DESTINATION : COMPOSANT, ELEMENT, OBJET DESIGNE");

	ESSAI (IDENT_INT (3));

	RESULT;
END AGRDST1;
