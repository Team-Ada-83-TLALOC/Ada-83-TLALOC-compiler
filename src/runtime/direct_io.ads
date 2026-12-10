with IO_EXCEPTIONS;

generic
  type ELEMENT_TYPE is private;
					---------
package					DIRECT_IO
is					---------

  type FILE_TYPE is limited private;

  type	FILE_MODE		is (IN_FILE, INOUT_FILE, OUT_FILE);
  type	COUNT		is range 0 .. INTEGER'LAST;
  subtype POSITIVE_COUNT	is COUNT range 1 .. COUNT'LAST;

	 -- The upper bound for COUNT is implementation-defined.

	 -- File management

  procedure CREATE		( FILE :in out FILE_TYPE;
			  MODE :in FILE_MODE	:= INOUT_FILE;
			  NAME :in STRING		:= "";
			  FORM :in STRING		:= ""
			);

  procedure OPEN		( FILE : in out FILE_TYPE;
			  MODE : in FILE_MODE;
			  NAME : in STRING;
			  FORM : in STRING		:= ""
			);

  procedure CLOSE		( FILE :in out FILE_TYPE );
  procedure DELETE		( FILE :in out FILE_TYPE );

  procedure RESET		( FILE :in out FILE_TYPE; MODE :in FILE_MODE );
  procedure RESET		( FILE :in out FILE_TYPE );

  function MODE		( FILE :in FILE_TYPE )			return FILE_MODE;
  function NAME		( FILE :in FILE_TYPE )			return STRING;
  function FORM		( FILE :in FILE_TYPE )			return STRING;

  function IS_OPEN		( FILE :in FILE_TYPE )			return BOOLEAN;

	 -- Input and output operations

  procedure READ		( FILE :in  FILE_TYPE;
			  ITEM :out ELEMENT_TYPE;
			  FROM :in  POSITIVE_COUNT
			);
  procedure READ		( FILE :in  FILE_TYPE;
			  ITEM :out ELEMENT_TYPE
			);

  procedure WRITE		( FILE :in FILE_TYPE;
			  ITEM :in ELEMENT_TYPE;
			  TO   :in POSITIVE_COUNT
			);
  procedure WRITE		( FILE :in FILE_TYPE;
			  ITEM :in ELEMENT_TYPE );

  procedure SET_INDEX	( FILE :in FILE_TYPE;  TO :in POSITIVE_COUNT );

  function  INDEX		( FILE :in FILE_TYPE )			return POSITIVE_COUNT;

  function  SIZE		( FILE :in FILE_TYPE)			return COUNT;

  function  END_OF_FILE	( FILE :in FILE_TYPE)			return BOOLEAN;

	 -- Exceptions

  STATUS_ERROR : exception renames IO_EXCEPTIONS.STATUS_ERROR;
  MODE_ERROR   : exception renames IO_EXCEPTIONS.MODE_ERROR;
  NAME_ERROR   : exception renames IO_EXCEPTIONS.NAME_ERROR;
  USE_ERROR    : exception renames IO_EXCEPTIONS.USE_ERROR;
  DEVICE_ERROR : exception renames IO_EXCEPTIONS.DEVICE_ERROR;
  END_ERROR    : exception renames IO_EXCEPTIONS.END_ERROR;
  DATA_ERROR   : exception renames IO_EXCEPTIONS.DATA_ERROR;


private

  subtype FILE_NAME_BUFFER	is STRING( 1 .. 1024 );						-- lot 76 : chemin + nom de 255 octets

  type FILE_TYPE		is record
			  ID		: INTEGER		:= -1;
			  NAME		: FILE_NAME_BUFFER;
			  NAME_LEN	: NATURAL		:= 0;
			  IS_OPENED	: BOOLEAN		:= FALSE;
			  IS_TEMP		: BOOLEAN		:= FALSE;				-- lot 71 : detruit a CLOSE
			  MODE		: FILE_MODE;
			  INDEX		: POSITIVE_COUNT;
			  AT_END_OF_FILE	: BOOLEAN		:= FALSE;
			end record;

	---------
end	DIRECT_IO;
	---------
