#!/usr/bin/env python3
# booch_b08.py <dest> : B08 -- corrections historiques des chaines non bornees (Harris, propositions 1 et 2).
# Un programme par forme String_*_Unbounded_* (18). Le meme texte est construit contre trois bibliotheques :
# l'original, la proposition 1 et la proposition 2. Matrice : chaque operation sur des operandes neufs,
# vides par Clear, vides par Delete, ou non vides ; on note l'exception, le resultat, puis l'etat des deux
# chaines. Formes Concurrent et Multiple : l'etat est lu par une tache de controle avec delai, qui vide
# ensuite les deux chaines (verrou d'ecriture) ; si elle reste bloquee, elle est avortee et l'etape notee
# (blocage consecutif a l'exception).
import os, sys
FORMES = [(g, s) for g in ('sequential', 'guarded', 'concurrent', 'multiple')
          for s in ('controlled', 'managed', 'unmanaged') if not (s == 'controlled' and g != 'sequential')]

def nom_ada(g, s, it):
    return 'String_%s_Unbounded_%s_%s' % (g.capitalize(), s.capitalize(), 'Iterator' if it else 'Noniterator')

def programme(n, comp, surveille):
    return '''with TEXT_IO, %(comp)s;
procedure %(n)s is
	-- B08 : %(comp)s -- matrice des operations sur chaines vides et non vides
	package I is new %(comp)s (Item => CHARACTER, Substring => STANDARD.STRING, "<" => "<");
	type ETAT is (NEUVE, VIDEE, EFFACEE, PLEINE);
	type OPERATION is (COPY_S, PREPEND_S, APPEND_S, INSERT_S, REPLACE_S, EQUAL_S, LESS_S, GREATER_S,
			   COPY_U, PREPEND_U, APPEND_U, INSERT_U, REPLACE_U, EQUAL_U, LESS_U, GREATER_U,
			   CLEAR, DELETE, LENGTH, IS_NULL, ITEM_OF, SET_ITEM, SUBSTRING_OF, SUBSTRING_OF_2);
	subtype AVEC_CHAINE is OPERATION range COPY_S .. GREATER_S;
	subtype AVEC_TRANCHE is OPERATION range COPY_U .. GREATER_U;
	SURVEILLE : constant BOOLEAN := %(surv)s;
	NUM : INTEGER := 0;
	BLOCAGES : INTEGER := 0;
	ETAPE : INTEGER := 0;
	pragma SHARED (ETAPE);
	type A_CHAINE is access I.String;					-- maitre : le programme principal
	type FICHE is
		record
			LS, LT : NATURAL := 0;
			BS, BT : STANDARD.STRING (1 .. 40);
		end record;
	type A_FICHE is access FICHE;
	task type CONTROLE is								-- lit puis vide S et T
		entry DEPART (S, T : in A_CHAINE; F : in A_FICHE);
		entry FINI;
	end CONTROLE;
	type A_CONTROLE is access CONTROLE;

	procedure PREPARER (X : in out I.String; E : in ETAT; TEXTE : in STANDARD.STRING) is
	begin
		case E is
			when NEUVE =>
				null;
			when VIDEE =>
				I.Copy (TEXTE, X);
				I.Clear (X);
			when EFFACEE =>
				I.Copy (TEXTE, X);
				I.Delete (X, 1, TEXTE'LENGTH);
			when PLEINE =>
				I.Copy (TEXTE, X);
		end case;
	end PREPARER;

	function IMAGE (X : in I.String) return STANDARD.STRING is
	begin
		declare
			R : STANDARD.STRING (1 .. I.Length_Of (X));
		begin
			for K in R'RANGE loop
				R (K) := I.Item_Of (X, K);
			end loop;
			return '"' & R & '"';
		end;
	exception
		when others =>
			return "ILLISIBLE";
	end IMAGE;

	task body CONTROLE is
		S, T : A_CHAINE;
		F : A_FICHE;
	begin
		accept DEPART (S, T : in A_CHAINE; F : in A_FICHE) do
			CONTROLE.S := S; CONTROLE.T := T; CONTROLE.F := F;
		end DEPART;
		ETAPE := 1;
		declare
			X : constant STANDARD.STRING := IMAGE (S.all);
		begin
			F.LS := X'LENGTH; F.BS (1 .. F.LS) := X;
		end;
		ETAPE := 2;
		declare
			X : constant STANDARD.STRING := IMAGE (T.all);
		begin
			F.LT := X'LENGTH; F.BT (1 .. F.LT) := X;
		end;
		ETAPE := 3;
		I.Clear (S.all);
		ETAPE := 4;
		I.Clear (T.all);
		ETAPE := 5;
		accept FINI;
	end CONTROLE;

	procedure ESSAI (OP : in OPERATION; ES : in ETAT; SUB : in STANDARD.STRING; ET : in ETAT) is
		AS : A_CHAINE := new I.String;
		AU : A_CHAINE := new I.String;
		B : BOOLEAN;
	begin
		NUM := NUM + 1;
		TEXT_IO.PUT (INTEGER'IMAGE (NUM) & " " & OPERATION'IMAGE (OP));
		if OP in AVEC_CHAINE then
			TEXT_IO.PUT (" S=" & ETAT'IMAGE (ES));
		elsif OP in AVEC_TRANCHE then
			TEXT_IO.PUT (" U=""" & SUB & """");
		end if;
		TEXT_IO.PUT (" T=" & ETAT'IMAGE (ET));
		PREPARER (AS.all, ES, "xy");
		PREPARER (AU.all, ET, "abc");
		begin
			case OP is
				when COPY_S	=> I.Copy (AS.all, AU.all);
				when PREPEND_S	=> I.Prepend (AS.all, AU.all);
				when APPEND_S	=> I.Append (AS.all, AU.all);
				when INSERT_S	=> I.Insert (AS.all, AU.all, 1);
				when REPLACE_S	=> I.Replace (AU.all, 1, AS.all);
				when EQUAL_S	=> B := I.Is_Equal (AS.all, AU.all); TEXT_IO.PUT (" = " & BOOLEAN'IMAGE (B));
				when LESS_S	=> B := I.Is_Less_Than (AS.all, AU.all); TEXT_IO.PUT (" = " & BOOLEAN'IMAGE (B));
				when GREATER_S	=> B := I.Is_Greater_Than (AS.all, AU.all); TEXT_IO.PUT (" = " & BOOLEAN'IMAGE (B));
				when COPY_U	=> I.Copy (SUB, AU.all);
				when PREPEND_U	=> I.Prepend (SUB, AU.all);
				when APPEND_U	=> I.Append (SUB, AU.all);
				when INSERT_U	=> I.Insert (SUB, AU.all, 1);
				when REPLACE_U	=> I.Replace (AU.all, 1, SUB);
				when EQUAL_U	=> B := I.Is_Equal (SUB, AU.all); TEXT_IO.PUT (" = " & BOOLEAN'IMAGE (B));
				when LESS_U	=> B := I.Is_Less_Than (SUB, AU.all); TEXT_IO.PUT (" = " & BOOLEAN'IMAGE (B));
				when GREATER_U	=> B := I.Is_Greater_Than (AU.all, SUB); TEXT_IO.PUT (" = " & BOOLEAN'IMAGE (B));
				when CLEAR	=> I.Clear (AU.all);
				when DELETE	=> I.Delete (AU.all, 1, 1);
				when LENGTH	=> TEXT_IO.PUT (" =" & INTEGER'IMAGE (I.Length_Of (AU.all)));
				when IS_NULL	=> TEXT_IO.PUT (" = " & BOOLEAN'IMAGE (I.Is_Null (AU.all)));
				when ITEM_OF	=> TEXT_IO.PUT (" = " & I.Item_Of (AU.all, 1));
				when SET_ITEM	=> I.Set_Item (AU.all, 1, 'z');
				when SUBSTRING_OF =>
					declare
						X : constant STANDARD.STRING := I.Substring_Of (AU.all);
					begin
						TEXT_IO.PUT (" = """ & X & """");
					end;
				when SUBSTRING_OF_2 =>
					declare
						X : constant STANDARD.STRING := I.Substring_Of (AU.all, 1, 1);
					begin
						TEXT_IO.PUT (" = """ & X & """");
					end;
			end case;
			TEXT_IO.PUT (" : aucune exception");
		exception
			when I.Position_Error =>
				TEXT_IO.PUT (" : POSITION_ERROR");
			when I.Overflow =>
				TEXT_IO.PUT (" : OVERFLOW");
			when CONSTRAINT_ERROR | NUMERIC_ERROR =>
				TEXT_IO.PUT (" : CONSTRAINT_ERROR");
			when others =>
				TEXT_IO.PUT (" : AUTRE EXCEPTION");
		end;
		if not SURVEILLE then
			TEXT_IO.PUT_LINE (" ; apres S=" & IMAGE (AS.all) & " T=" & IMAGE (AU.all));
			return;
		end if;
		ETAPE := 0;
		declare									-- lecture par une tache allouee, avec delai
			F : A_FICHE := new FICHE;
			C : A_CONTROLE := new CONTROLE;
		begin
			C.DEPART (AS, AU, F);
			select
				C.FINI;
				TEXT_IO.PUT_LINE (" ; apres S=" & F.BS (1 .. F.LS) & " T=" & F.BT (1 .. F.LT));
			or
				delay 0.3;
				BLOCAGES := BLOCAGES + 1;				-- la tache reste bloquee : elle ne retient pas l'essai
				case ETAPE is
					when 1 => TEXT_IO.PUT_LINE (" ; OBJET BLOQUE : S illisible");
					when 2 => TEXT_IO.PUT_LINE (" ; OBJET BLOQUE : S=" & F.BS (1 .. F.LS) & ", T illisible");
					when 3 => TEXT_IO.PUT_LINE (" ; OBJET BLOQUE : S=" & F.BS (1 .. F.LS) & " T=" & F.BT (1 .. F.LT)
							& ", S non modifiable");
					when others => TEXT_IO.PUT_LINE (" ; OBJET BLOQUE : S=" & F.BS (1 .. F.LS) & " T=" & F.BT (1 .. F.LT)
							& ", T non modifiable");
				end case;
			end select;
		end;
	end ESSAI;
begin
	for OP in OPERATION loop
		for ET in ETAT loop
			if OP in AVEC_CHAINE then
				for ES in ETAT loop
					ESSAI (OP, ES, "", ET);
				end loop;
			elsif OP in AVEC_TRANCHE then
				ESSAI (OP, NEUVE, "", ET);
				ESSAI (OP, NEUVE, "xy", ET);
			else
				ESSAI (OP, NEUVE, "", ET);
			end if;
		end loop;
	end loop;
	TEXT_IO.PUT_LINE ("%(n)s essais" & INTEGER'IMAGE (NUM) & " ; objets bloques" & INTEGER'IMAGE (BLOCAGES));
	TEXT_IO.PUT_LINE ("%(n)s FIN");
end %(n)s;
''' % {'n': n, 'comp': comp, 'surv': 'TRUE' if surveille else 'FALSE'}

if __name__ == '__main__':
    dest = sys.argv[1]; os.makedirs(dest, exist_ok=True); k = 0
    with open(dest + '/liste.tsv', 'w') as L:
        for g, s in FORMES:
            for it in (False, True):
                k += 1; n = 'Z%02d' % k; comp = nom_ada(g, s, it)
                t = programme(n, comp, g in ('concurrent', 'multiple'))
                assert max(len(l.expandtabs(8)) for l in t.splitlines()) < 250
                open('%s/%s.ada' % (dest, n), 'w').write(t)
                L.write('%s\t%s\t%s\tGENERE\t0\n' % (n, comp, g))
    print(k, 'programmes')
