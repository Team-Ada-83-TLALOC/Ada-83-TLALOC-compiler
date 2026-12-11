generic
	type NUMBER is range <>;
package A3_UTIL is
	type NUMBERS is array (POSITIVE range <>) of NUMBER;
	function MIN (LEFT : in NUMBER; RIGHT : in NUMBER) return NUMBER;
	function MIN (THE_NUMBERS : in NUMBERS) return NUMBER;
end A3_UTIL;
package body A3_UTIL is
	function MIN (LEFT : in NUMBER; RIGHT : in NUMBER) return NUMBER is
	begin
		if LEFT > RIGHT then
			return RIGHT;
		else
			return LEFT;
		end if;
	end MIN;
	function MIN (THE_NUMBERS : in NUMBERS) return NUMBER is
		SMALLEST : NUMBER := THE_NUMBERS (THE_NUMBERS'FIRST);
	begin
		for I in THE_NUMBERS'RANGE loop
			SMALLEST := MIN (SMALLEST, THE_NUMBERS (I));
		end loop;
		return SMALLEST;
	end MIN;
end A3_UTIL;
