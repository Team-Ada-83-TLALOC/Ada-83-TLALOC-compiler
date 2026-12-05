-- COLLECT1 : lot 90.
--   clause T'STORAGE_SIZE d'un type d'acces (LRM 13.2) : la collection est
--   comptee ; un allocateur qui la depasse leve STORAGE_ERROR (LRM 4.8), le
--   type derive partage la collection ; sans clause, pas de limite.
WITH REPORT; USE REPORT;
PROCEDURE COLLECT1 IS
     TYPE AI IS ACCESS INTEGER;
     FOR AI'STORAGE_SIZE USE 64;
     TYPE DAI IS NEW AI;
     TYPE LIBRE IS ACCESS INTEGER;
     X : AI;
     Y : DAI;
     L : LIBRE;
     N : INTEGER := 0;
BEGIN
     TEST ("COLLECT1", "LOT 90 : CLAUSE 'STORAGE_SIZE D'UNE COLLECTION");
     IF AI'STORAGE_SIZE /= 64 THEN
          FAILED ("AI'STORAGE_SIZE");
     END IF;
     BEGIN
          FOR I IN 1 .. 100 LOOP
               X := NEW INTEGER'(I);
               N := N + 1;
               Y := NEW INTEGER'(I);
               N := N + 1;
          END LOOP;
          FAILED ("PAS DE STORAGE_ERROR");
     EXCEPTION
          WHEN STORAGE_ERROR =>
               IF N < 1 OR N > 16 THEN
                    FAILED ("N =" & INTEGER'IMAGE (N));
               END IF;
     END;
     FOR I IN 1 .. 1000 LOOP
          L := NEW INTEGER'(I);
     END LOOP;
     IF L.ALL /= IDENT_INT (1000) THEN
          FAILED ("SANS CLAUSE");
     END IF;
     RESULT;
EXCEPTION
     WHEN STORAGE_ERROR =>
          FAILED ("STORAGE_ERROR SANS CLAUSE");
          RESULT;
END COLLECT1;
