					------
package					SYSTEM
is					------

  type NAME is (ARMV6);

  SYSTEM_NAME		:constant NAME	:= ARMV6;							-- lot 8 : profil P32
  STORAGE_UNIT		:constant		:= 8;
  MEMORY_SIZE		:constant		:= 2**31-1;						-- le nombre vrai, 2**32, n'est pas un INTEGER
  MAX_INT			:constant		:= 2**31-1;
  MIN_INT			:constant		:= -2**31;
  MAX_DIGITS		:constant		:= 6;							-- Pour virgule flottante
  MAX_MANTISSA		:constant		:= 31;							-- Pour virgule fixe
  FINE_DELTA		:constant		:= 2.0**(-31);
  TICK			:constant		:= 2.0**(-14);							--| lot 72 : granularite de CALENDAR.CLOCK (TIME est un DURATION)

  subtype PRIORITY		is INTEGER range 0 .. 10;

  subtype ADDRESS		is STANDARD._address;
  NULL_ADDRESS		:constant ADDRESS	:= 0;

   --  Following allows test for predefined SYSTEM withed
   --  (_SYSTEM is visible if it is)
   package _SYSTEM  renames SYSTEM;

	------
end	SYSTEM;
	------
