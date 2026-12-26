--                       Original Booch Components
--
--                            (Ada 83 version)
--                               
--                     Copyright (C) 2000 Grady Booch
--
-- This is free software; you can redistribute it and/or modify it under
-- terms of the GNU General Public License as published by the Free Software
-- Foundation; either version 2, or (at your option) any later version.
-- This software is distributed in the hope that it will be useful, but 
-- WITHOUT ANY WARRANTY; without even the implied warranty of MERCHANTABILITY
-- or FITNESS FOR A PARTICULAR PURPOSE. See the GNU General Public License
-- for more details. Free Software Foundation, 59 Temple Place - Suite
-- 330, Boston, MA 02111-1307, USA.
--
-- As a special exception, if other files instantiate generics from this
-- unit, or you link this unit with other files to produce an executable,
-- this unit does not by itself cause the resulting executable to be
-- covered by the GNU General Public License. This exception does not
-- however invalidate any other reasons why the executable file might be
-- covered by the GNU General Public License.  
--
-- The book _SOFTWARE_COMPONENTS_WITH_Ada__Structures,_Tools,_and_Subsystems_
-- ISBN 0-8053-0609-9 by Grady Booch, fully describes the design and usage 
-- of this software.
--
-- The Ada 83 version of the components is the exact version described in
-- the book mentioned above.  The Ada 95 elaboration version differs only in
-- that each component unit is a child of a root package named "Booch" and
-- each package declaration includes the most appropriate elaboration control
-- pragma.  In addition, the Ada 95 child iteration version eliminates the
-- distinct iterator and noniterator forms for components that had them and
-- instead makes the associated "Iterate" procedures available as children of
-- those components.  More enhanced versions may be produced in the future.
--
-- The Original Booch Components are actively maintained and enhanced
-- by Vincent Marciante and Samuel T. Harris and may be found at the 
-- AdaPower web site (http://www.adapower.com) provided by David Botton.

package body Radix_Sort is

    procedure Sort (The_Items : in out Items) is
        procedure Sort_Recursive (Left_Index : in Index;
                                  Right_Index : in Index;
                                  Bit : in Positive) is
            Temporary_Left : Index;
            Temporary_Right : Index;
            Temporary_Item : Item;
        begin
            if Right_Index > Left_Index then
                Temporary_Left := Left_Index;
                Temporary_Right := Right_Index;
                loop
                    while (not Bit_Of (The_Items (Temporary_Left), Bit)) and
                             (Temporary_Left < Temporary_Right) loop
                        Temporary_Left := Index'Succ (Temporary_Left);
                    end loop;
                    while (Bit_Of (The_Items (Temporary_Right), Bit)) and
                             (Temporary_Left < Temporary_Right) loop
                        Temporary_Right := Index'Pred (Temporary_Right);
                    end loop;
                    Temporary_Item := The_Items (Temporary_Left);
                    The_Items (Temporary_Left) := The_Items (Temporary_Right);
                    The_Items (Temporary_Right) := Temporary_Item;
                    exit when (Temporary_Left = Temporary_Right);
                end loop;
                if not Bit_Of (The_Items (Right_Index), Bit) then
                    Temporary_Right := Index'Succ (Temporary_Right);
                end if;
                if Bit < Number_Of_Key_Bits then
                    if Temporary_Right > The_Items'First then
                        Sort_Recursive (Left_Index,
                                        Index'Pred (Temporary_Right), Bit + 1);
                    end if;
                    Sort_Recursive (Temporary_Right, Right_Index, Bit + 1);
                end if;
            end if;
        end Sort_Recursive;

    begin
        Sort_Recursive (The_Items'First, The_Items'Last, 1);
    end Sort;

end Radix_Sort;
