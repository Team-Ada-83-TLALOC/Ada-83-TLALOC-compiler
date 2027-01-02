
			-- Lot 8, profil P32 : un fixe a 31 bits de mantisse, FLOAT n'en a que 24.  FIXED_IO y passe par une
			-- partie entiere et une fraction exactes, au lieu du flottant de la version P64.
  type FRACTION		is delta 2.0 ** (-31) range -1.0 .. 1.0 - 2.0 ** (-31);
  type QUINZE_BITS		is delta 2.0 ** (-15) range -65_536.0 .. 65_535.0;
  type UNITES		is delta 1.0 range -2_147_483_648.0 .. 2_147_483_647.0;

