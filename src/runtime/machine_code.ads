			------------
	package		MACHINE_CODE
			------------

is

  type ASM_OPCODE		is (ET,	OU,	NON,	OUX,	SYSCALL,  SYS_CLOCK_GETTIME,
			    SYS_PUT_CHAR,	SYS_PUT_STR,
			    SYS_GET_CHAR,	SYS_GET_STR,
			    SYS_FILE_CREATE, SYS_FILE_OPEN, SYS_FILE_SET_POS, SYS_FILE_GET_POS, SYS_FILE_GET_SIZE,
			    SYS_FILE_WRITE, SYS_FILE_READ, SYS_FILE_CLOSE, SYS_FILE_DELETE,
			    SYS_CTX_SAVE,	SYS_CTX_RESTORE,						-- services machine 16 et 17 (LLIR V8)
			    DROP,	DUP,
			    DB,	LI,	LIF,	LCA,	SYS_EXIT,	LINK,	UNLINK,
			    BRA,	BT,	BF,	LBL,							-- branchements et pose d'une etiquette locale
			    LVA,
			    LB,	LW,	LD,	LQ,	LA,
			    SB,	SW,	SD,	SQ,	SA,
			    LIB,  LIW,	LID,	LIQ,	LIA,
			    SIB,  SIW,	SID,	SIQ,	SIA
			   );

  subtype ASM_OPCODE_0	is ASM_OPCODE range ET .. DUP;
  subtype ASM_OPCODE_1	is ASM_OPCODE range DB .. UNLINK;
  subtype ASM_OPCODE_B	is ASM_OPCODE range BRA .. LBL;
  subtype ASM_OPCODE_2	is ASM_OPCODE range LVA .. SIA;					-- lot 71 : aussi l'indirect (LIQ, SIQ...)
  subtype ASM_OPCODE_3	is ASM_OPCODE range LIB .. SIA;

  type ASM_OP_0		is record
			  OPCODE  : ASM_OPCODE_0;
			end record;

  type ASM_OP_1		is record
			  OPCODE  : ASM_OPCODE_1;
			  VAL	: INTEGER;
			end record;

  type ASM_OP_2		is record
			  OPCODE  : ASM_OPCODE_2;
			  LVL	: NATURAL;
			  OFS	: INTEGER;
			end record;

  type ASM_OP_3		is record
			  OPCODE  : ASM_OPCODE_2;
			  LVL	: NATURAL;
			  DISP	: INTEGER;
			  OFS	: INTEGER;
			end record;

			-- Branchement vers une etiquette locale du corps, ou pose de cette etiquette (OPCODE => LBL).
			-- CIBLE = 0 designe la sortie de la procedure (son epilogue) ; elle ne se pose pas.
  type ASM_OP_B		is record
			  OPCODE  : ASM_OPCODE_B;
			  CIBLE	: NATURAL;
			end record;

			-- Acces direct a une cellule du niveau 0 que le run-time partage avec le code engendre.
  type ASM_CELLULE		is (EXCEPTIONS_TOP_CTX, EXCEPTIONS_CURRENT);

  type ASM_OP_S		is record
			  OPCODE  : ASM_OPCODE_2;
			  CELLULE	: ASM_CELLULE;
			end record;

			-- Branchement vers une etiquette du run-time : EXC_RAISE designe STANDARD.exc_raise_, ou
			-- arrive tout RAISE une fois l'identite de l'exception rangee dans EXCEPTIONS_CURRENT.
  type ASM_ETIQUETTE	is (EXC_RAISE, CE_RAISE, NE_RAISE, PE_RAISE);

  type ASM_OP_R		is record
			  OPCODE	  : ASM_OPCODE_B;
			  ETIQUETTE : ASM_ETIQUETTE;
			end record;


end	MACHINE_CODE;
	------------
