with TEXT_IO, Topological_Sort_Unbounded_Controlled;
procedure G07 is
	-- B04 : Topological_Sort_Unbounded_Controlled
	N : constant := 7;
	subtype SOMMET is INTEGER range 1 .. N;
	type MATRICES is array (1 .. 3, SOMMET, SOMMET) of BOOLEAN;
	ARC : MATRICES := (others => (others => (others => FALSE)));
	COURANT : INTEGER := 1;							-- le graphe parcouru
	type ITERATEUR is
		record
			SUR_ARCS : BOOLEAN := FALSE;
			ORIGINE  : INTEGER := 0;
			POS      : INTEGER := N + 1;
		end record;
	LIGNE : STRING (1 .. 60);
	LONG  : NATURAL := 0;
	VUS   : NATURAL := 0;
	LIMITE : NATURAL := 99;							-- Continue devient faux au sommet de ce rang

	procedure DIRE (TEXTE : in STRING) is
	begin
		TEXT_IO.PUT_LINE (TEXTE);
	end DIRE;

	procedure AVANCER (I : in out ITERATEUR) is
	begin
		loop
			I.POS := I.POS + 1;
			exit when I.POS > N or else not I.SUR_ARCS or else ARC (COURANT, I.ORIGINE, I.POS);
		end loop;
	end AVANCER;

	procedure SOMMETS_DE (I : in out ITERATEUR; G : in INTEGER) is
	begin
		COURANT := G;
		I := (SUR_ARCS => FALSE, ORIGINE => 0, POS => 0);
		AVANCER (I);
	end SOMMETS_DE;

	procedure ARCS_DE (I : in out ITERATEUR; V : in INTEGER) is
	begin
		I := (SUR_ARCS => TRUE, ORIGINE => V, POS => 0);
		AVANCER (I);
	end ARCS_DE;

	function VALEUR (I : in ITERATEUR) return INTEGER is
	begin
		return I.POS;
	end VALEUR;

	function FINI (I : in ITERATEUR) return BOOLEAN is
	begin
		return I.POS > N;
	end FINI;

	function NB_SOMMETS (G : in INTEGER) return NATURAL is
	begin
		return N;
	end NB_SOMMETS;

	function NB_ARCS (V : in INTEGER) return NATURAL is
		K : NATURAL := 0;
	begin
		for J in SOMMET loop
			if ARC (COURANT, V, J) then
				K := K + 1;
			end if;
		end loop;
		return K;
	end NB_ARCS;

	procedure NOTER (V : in INTEGER; MARQUE : in CHARACTER; CONTINUER : out BOOLEAN) is
	begin
		LONG := LONG + 1;
		LIGNE (LONG) := MARQUE;
		LONG := LONG + 1;
		LIGNE (LONG) := CHARACTER'VAL (48 + V);
		VUS := VUS + 1;
		CONTINUER := VUS < LIMITE;
	end NOTER;

	procedure VISITER (V : in INTEGER; CONTINUER : out BOOLEAN) is
	begin
		NOTER (V, ' ', CONTINUER);
	end VISITER;

	procedure CYCLIQUE (V : in INTEGER; CONTINUER : out BOOLEAN) is
	begin
		NOTER (V, '*', CONTINUER);
	end CYCLIQUE;

	procedure GARNIR is								-- 1 : sans circuit ; 2 : circuit 2-4-5 et boucles
	begin										-- sur 3 et 6 ; 3 : aucun arc
		ARC (1, 1, 2) := TRUE; ARC (1, 1, 3) := TRUE; ARC (1, 2, 4) := TRUE; ARC (1, 3, 4) := TRUE;
		ARC (1, 4, 5) := TRUE; ARC (1, 6, 5) := TRUE; ARC (1, 2, 7) := TRUE;
		ARC (2, 1, 2) := TRUE; ARC (2, 1, 3) := TRUE; ARC (2, 2, 4) := TRUE; ARC (2, 4, 5) := TRUE;
		ARC (2, 5, 2) := TRUE; ARC (2, 3, 3) := TRUE; ARC (2, 6, 6) := TRUE; ARC (2, 5, 7) := TRUE;
	end GARNIR;

	package TRI is new Topological_Sort_Unbounded_Controlled
		(Graph => INTEGER, Vertex => INTEGER, Iterator => ITERATEUR, Initialize_Vertices => SOMMETS_DE,
		 Initialize_Arcs => ARCS_DE, Get_Next => AVANCER, Number_Of_Vertices_In => NB_SOMMETS,
		 Value_Of => VALEUR, Is_Done => FINI);
	procedure TRI_1 is new TRI.Sort (Ignore_Self_Loops => False, Process_Cycles => False,
		Process_Acyclic => VISITER, Process_Cyclic => CYCLIQUE);
	procedure TRI_2 is new TRI.Sort (Ignore_Self_Loops => False, Process_Cycles => True,
		Process_Acyclic => VISITER, Process_Cyclic => CYCLIQUE);
	procedure TRI_3 is new TRI.Sort (Ignore_Self_Loops => True, Process_Cycles => False,
		Process_Acyclic => VISITER, Process_Cyclic => CYCLIQUE);
	procedure TRI_4 is new TRI.Sort (Ignore_Self_Loops => True, Process_Cycles => True,
		Process_Acyclic => VISITER, Process_Cyclic => CYCLIQUE);

	procedure ESSAI (G : in INTEGER; FORME : in INTEGER; JUSQUA : in NATURAL) is
	begin
		LONG := 0; VUS := 0; LIMITE := JUSQUA;
		begin
			case FORME is
				when 1 => TRI_1 (G);
				when 2 => TRI_2 (G);
				when 3 => TRI_3 (G);
				when 4 => TRI_4 (G);
				when others => null;
			end case;
			DIRE ("graphe" & INTEGER'IMAGE (G) & " forme" & INTEGER'IMAGE (FORME) & INTEGER'IMAGE (JUSQUA) & " :" & LIGNE (1 .. LONG));
		exception
			when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE ("graphe" & INTEGER'IMAGE (G) & " forme" & INTEGER'IMAGE (FORME) & " exception CE");
			when others => DIRE ("graphe" & INTEGER'IMAGE (G) & " forme" & INTEGER'IMAGE (FORME) & " exception AUTRE");
		end;
	end ESSAI;
begin
	GARNIR;
	for G in 1 .. 3 loop
		for FORME in 1 .. 4 loop
			ESSAI (G, FORME, 99);
			ESSAI (G, FORME, 2);
		end loop;
	end loop;
	DIRE ("G07 FIN");
end G07;
