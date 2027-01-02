------------------------------------------------------------------------------------------------------------------------
-- SPDX-FileCopyrightText: 2026 VINCENT MORIN, UBO
-- SPDX-License-Identifier: GPL-3.0-or-later
------------------------------------------------------------------------------------------------------------------------
--	1	2	3	4	5	6	7	8	9	0	1	2

with MACHINE_CODE;	use MACHINE_CODE;
					--------
package body				CALENDAR							-- lot 8 : profil P32, jour et instant du jour
is					--------

  JOUR_1970	:constant INTEGER	:= 719_468;							-- 1970-01-01 depuis l'epoch Hinnant (0000-03-01)
  JOUR_1901	:constant INTEGER	:= 694_266;							-- bornes de YEAR_NUMBER
  JOUR_2100	:constant INTEGER	:= 766_950;
  SECONDS_PER_DAY	:constant INTEGER	:= 86_400;


			-------
  function		CHECKED		( JOUR :INTEGER; INSTANT :DURATION )	return TIME			-- LRM 9.6 : TIME_ERROR si l'annee du resultat sort de YEAR_NUMBER
  is			-------									-- INSTANT : de -86_400.0 a moins de 131_072.0
    J	: INTEGER		:= JOUR;
    S	: DURATION	:= INSTANT;
  begin
    while  S < 0.0  loop
      S := S + 86_400.0;
      J := J - 1;
    end loop;
    while  S >= 86_400.0  loop
      S := S - 86_400.0;
      J := J + 1;
    end loop;
    if  J < JOUR_1901  or else  J >= JOUR_2100  then
      raise TIME_ERROR;
    end if;
    return  ( JOUR => J, INSTANT => S );

  end	CHECKED;
	-------


			--------------
  function		DAYS_FROM_CIVIL	( Y_IN, M_IN, D_IN :INTEGER )	return INTEGER		-- Algorithme Hinnant DAYS_FROM_CIVIL : (Y, M, D) → jours depuis 0000-03-01.
  is			---------------								-- Domaine de validité : toutes dates grégoriennes proleptiques.
    Y, M_ADJ, ERA, YOE, DOY, DOE	: INTEGER;							-- Arithmétique entière pure, sans branche significative.

  begin
    if  M_IN <= 2  then
      Y     := Y_IN - 1;
      M_ADJ := M_IN + 9;										-- janvier=10, février=11 (de l'année précédente)
    else
      Y     := Y_IN;
      M_ADJ := M_IN - 3;										-- mars=0, avril=1, ..., décembre=9
    end if;

    if  Y >= 0  then
      ERA := Y / 400;
    else
      ERA := (Y - 399) / 400;
    end if;
    YOE := Y - ERA * 400;										-- [7FFD907EF1F00..399]
    DOY := (153 * M_ADJ + 2) / 5 + D_IN - 1;								-- [0..365]
    DOE := YOE * 365 + YOE / 4 - YOE / 100 + DOY;								-- [0..146096]
    return  ERA * 146_097 + DOE;

  end	DAYS_FROM_CIVIL;
	---------------


			---------------
  procedure		CIVIL_FROM_DAYS	( DAYS	:in INTEGER;					-- Algorithme Hinnant CIVIL_FROM_DAYS : jours depuis 0000-03-01 → (Y, M, D).
					  Y, M, D	:out INTEGER )
  is			---------------
    ERA, DOE, YOE, Y_OUT, DOY, MP, M_OUT, D_OUT	: INTEGER;
    TMP					: INTEGER;

  begin
    if  DAYS >= 0  then
      TMP := DAYS;
    else
      TMP := DAYS - 146_096;
    end if;
    ERA := TMP / 146_097;
    DOE := DAYS - ERA * 146_097;									-- [0..146096]
    YOE := (DOE - DOE/1460 + DOE/36524 - DOE/146096) / 365;							-- [0..399]
    Y_OUT := YOE + ERA * 400;
    DOY := DOE - (365 * YOE + YOE/4 - YOE/100);								-- [0..365]
    MP  := (5 * DOY + 2) / 153;									-- [0..11]
    D_OUT := DOY - (153 * MP + 2) / 5 + 1;								-- [1..31]
    if  MP < 10  then
      M_OUT := MP + 3;
    else
      M_OUT := MP - 9;
      Y_OUT := Y_OUT + 1;
    end if;
    Y := Y_OUT;
    M := M_OUT;
    D := D_OUT;

  end	CIVIL_FROM_DAYS;
	---------------


			-----
  function		CLOCK		return TIME
  is			-----

    type LINUX_TIMEVAL	is record									-- SYS_clock_gettime 32 bits : bon jusqu'en 2038
			  SEC, NANOSEC	: INTEGER;
			end record;
    LTV		: LINUX_TIMEVAL;
		---------------
    procedure	GETTIME_SYSCALL	( TV :out LINUX_TIMEVAL )
    is		---------------
    begin
        ASM_OP_2'( OPCODE=> LIa, LVL=> 2, OFS=> -4 );
        ASM_OP_0'( OPCODE=> SYS_CLOCK_GETTIME );

    end	GETTIME_SYSCALL;
	---------------

  begin
    GETTIME_SYSCALL( LTV );
    return  CHECKED( JOUR_1970 + LTV.SEC / SECONDS_PER_DAY,
		 DURATION( LTV.SEC rem SECONDS_PER_DAY ) + DURATION( LTV.NANOSEC / 61_036 ) / 16_384 );			-- un small : 61_035.16 ns

  end	CLOCK;
	-----


			----
  function		YEAR		( DATE :TIME )		return YEAR_NUMBER
  is			----
    Y, M, D	: INTEGER;
  begin
    CIVIL_FROM_DAYS( DATE.JOUR, Y, M, D );
    return  Y;

  end	YEAR;
	----


			-----
  function		MONTH		( DATE :TIME )		return MONTH_NUMBER
  is			-----
    Y, M, D	: INTEGER;
  begin
    CIVIL_FROM_DAYS( DATE.JOUR, Y, M, D );
    return  M;

  end	MONTH;
	-----


			---
  function		DAY		( DATE :TIME )		return DAY_NUMBER
  is			---
    Y, M, D	: INTEGER;
  begin
    CIVIL_FROM_DAYS( DATE.JOUR, Y, M, D );
    return  D;

  end	DAY;
	---


			-------
  function		SECONDS		( DATE :TIME )		return DAY_DURATION
  is			-------
  begin
    return  DATE.INSTANT;

  end	SECONDS;
	-------


			-----
  procedure		SPLIT		( DATE	:in TIME;
					  YEAR	:out YEAR_NUMBER;
					  MONTH	:out MONTH_NUMBER;
					  DAY	:out DAY_NUMBER;
					  SECONDS	:out DAY_DURATION
					)
  is			-----
    Y, M, D	: INTEGER;
  begin
    CIVIL_FROM_DAYS( DATE.JOUR, Y, M, D );
    YEAR    := Y;
    MONTH   := M;
    DAY     := D;
    SECONDS := DATE.INSTANT;

  end	SPLIT;
	-----


			-------
  function		TIME_OF		( YEAR	: YEAR_NUMBER;
					  MONTH	: MONTH_NUMBER;
					  DAY	: DAY_NUMBER;
					  SECONDS	: DAY_DURATION := 0.0 )	return TIME
  is			-------

    DAYS_FROM_HINNANT	: INTEGER
			  := DAYS_FROM_CIVIL( YEAR, MONTH, DAY );
    DAYS_IN_MONTH		: DAY_NUMBER	:= 31;

  begin
    if  MONTH = 4  or  MONTH = 6  or  MONTH = 9  or  MONTH = 11  then
      DAYS_IN_MONTH := 30;
    elsif  MONTH = 2  then
      if  YEAR mod 4 = 0  then									-- suffit de 1901 à 2099 (2000 est bissextile)
        DAYS_IN_MONTH := 29;
      else
        DAYS_IN_MONTH := 28;
      end if;
    end if;
    if  DAY > DAYS_IN_MONTH  then									-- LRM 9.6 : les paramètres ne forment pas une date
      raise TIME_ERROR;
    end if;
    return  CHECKED( DAYS_FROM_HINNANT, SECONDS );								-- 2099-12-31 a 86_400.0 s : annee 2100, TIME_ERROR

  end	TIME_OF;
	-------


			-------
  function		AVANCER		( T :TIME; D :DURATION; RECULER :BOOLEAN )	return TIME
  is			-------									-- jours et reste a part : ni l'un ni l'autre ne deborde
    N	: INTEGER		:= INTEGER( D ) / SECONDS_PER_DAY;						-- -1, 0 ou 1
    R	: DURATION	:= D;
  begin
    if     N > 0  then  R := D - 86_400.0;
    elsif  N < 0  then  R := D + 86_400.0;
    end if;
    if  RECULER  then
      R := - R;
      N := - N;
    end if;
    if  R > 44_000.0  then										-- T.INSTANT + R passerait 131_072.0
      R := T.INSTANT - 86_400.0 + R;
      N := N + 1;
    else
      R := T.INSTANT + R;
    end if;
    return  CHECKED( T.JOUR + N, R );

  end	AVANCER;
	-------


			---
  function		"+"		( LEFT :TIME; RIGHT :DURATION )	return TIME
  is			---
  begin
    return  AVANCER( LEFT, RIGHT, RECULER => FALSE );

  end	"+";
	---


			---
  function		"+"		( LEFT :DURATION; RIGHT :TIME )	return TIME
  is			---
  begin
    return  AVANCER( RIGHT, LEFT, RECULER => FALSE );

  end	"+";
	---


			---
  function		"-"		( LEFT :TIME; RIGHT :DURATION )	return TIME
  is			---
  begin
    return  AVANCER( LEFT, RIGHT, RECULER => TRUE );

  end	"-";
	---


			---
  function		"-"		( LEFT : TIME; RIGHT : TIME )		return DURATION
  is			---
    N	: INTEGER		:= LEFT.JOUR - RIGHT.JOUR;
    R	: DURATION	:= LEFT.INSTANT - RIGHT.INSTANT;
  begin
    if  N not in -2 .. 2  then										-- hors de DURATION : LRM 9.6, TIME_ERROR
      raise TIME_ERROR;
    end if;
    while  N > 0  loop
      R := R + 86_400.0;
      N := N - 1;
    end loop;
    while  N < 0  loop
      R := R - 86_400.0;
      N := N + 1;
    end loop;
    return  R;

  exception
    when CONSTRAINT_ERROR | NUMERIC_ERROR =>								-- debordement de DURATION
      raise TIME_ERROR;

  end	"-";
	---


			---
  function		"<"		( LEFT, RIGHT : TIME )		return BOOLEAN
  is			---
  begin
    return  LEFT.JOUR < RIGHT.JOUR  or else  ( LEFT.JOUR = RIGHT.JOUR  and then  LEFT.INSTANT < RIGHT.INSTANT );

  end	"<";
	---


			----
  function		"<="		( LEFT, RIGHT : TIME )		return BOOLEAN
  is			----
  begin
    return  not ( RIGHT < LEFT );

  end	"<=";
	----


			---
  function		">"		( LEFT, RIGHT : TIME )		return BOOLEAN
  is			---
  begin
    return  RIGHT < LEFT;

  end	">";
	---


			----
  function		">="		( LEFT, RIGHT : TIME )		return BOOLEAN
  is			----
  begin
    return  not ( LEFT < RIGHT );

  end	">=";
	----


	--------
end	CALENDAR;
	--------
