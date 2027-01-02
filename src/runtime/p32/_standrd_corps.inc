

			-------------
  function		QUOTIENT_FIXE	( X, K, Y :INTEGER )	return INTEGER
  is			-------------
  -- LRM 4.5.5 : X * 2**K / Y, tronque ; appelee pour le quotient de deux fixes quand 2**K ne tient pas dans un
  -- mot.  Calcul en negatif, comme INTEGER_IMAGE : INTEGER'FIRST n'est pas un cas a part.  Hors d'un mot, la
  -- faute de la machine (NUMERIC_ERROR).
    N		: INTEGER	:= X;									-- - abs X
    D		: INTEGER	:= Y;									-- - abs Y
    Q, R		: INTEGER;									-- quotient en negatif, reste en negatif
  begin
    if  N > 0  then  N := -N;  end if;
    if  D > 0  then  D := -D;  end if;
    R := N rem D;
    Q := - ( N / D );
    for  I in 1 .. K  loop
      if  R <= D - R  then										-- 2 R <= D, sans deborder
        R := R - ( D - R );
        Q := 2 * Q - 1;
      else
        R := 2 * R;
        Q := 2 * Q;
      end if;
    end loop;
    if  ( X < 0 ) /= ( Y < 0 )  then
      return  Q;
    end if;
    return  -Q;
  end	QUOTIENT_FIXE;
	-------------


