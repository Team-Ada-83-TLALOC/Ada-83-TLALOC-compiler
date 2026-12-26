# Instances déclarées dans une spécification de bibliothèque — conception et réalisation (lots S1 et S2)

*11 décembre 2026. Note du matin validée par l'utilisateur le jour même (réponses au § 5), réalisée dans l'après-midi. Base : dépôt à `9505448`. Non poussé : `lot_S1.patch`, `lot_S2.patch`, `lots_S1_S2_blocs.md`, témoin `instspec1` (cinq fichiers).*

## 1. Ce qui ne marchait pas

Deux symptômes, une seule cause.

**a. Spécification générique** (Booch : les 8 Graph, `Vertex_Set` et `Arc_Set`).

```ada
with G3;
generic
	type T is range <>;
package GSPEC is
	package SPEC3 is new G3 (T);
end GSPEC;
```

`package A is new GSPEC (INTEGER);` dans une autre compilation : `symbole introuvable : …A.SPEC3.PLUS_UN_L1.elab`, ou `TROU CODE_SUBPROG_ENTRY_DECL : instance sans corps copie`.

**b. Spécification ordinaire.**

```ada
with SAC;
package VP is
	package S is new SAC (INTEGER);
end VP;
...
procedure PARCOURIR is new VP.S.ITERER (CUMULER);	-- dans une autre compilation
          ^ CORPS DU GENERIQUE ITERER NON DISPONIBLE POUR L'INSTANCIER (LRM 10.3)
```

**Cause.** Le corps d'une instance est accroché à son nom par `XD_BODY`, et sa table (original → copie) est dans `INSTANCES`. Les deux n'existaient que dans la compilation qui a fait l'instance : `WRITE_LIB` effaçait `XD_BODY`, `INSTANCES` est en mémoire. La recopie d'une instance de spécification (lot 90) et l'instanciation d'un générique déclaré dans une instance (lot 77) passent toutes deux par cette table.

## 2. Principe

Celui des lots A3 et A6, étendu aux spécifications : **le corps copié d'une instance fait partie du texte de l'unité qui la déclare**, et se lit en bibliothèque comme ce texte.

## 3. Réalisation

### 3.1 Écriture — `WRITE_LIB.INSTANCE_MODELE` (S1)

`XD_BODY` est gardé, dans une spécification comme dans un corps, pour une instance faite dans un générique ; et, dans une spécification seulement, pour une instance de paquetage dont le générique déclare un générique (`DECLARE_UN_GENERIQUE`, à la racine ou dans un paquetage interne). Les autres instances ne changent pas : leurs `.DCL` ne grossissent pas.

### 3.2 Lecture — `GEN_SUBS.NOTER_INSTANCES_LUES` (S1)

Appelée par `COMPILE_COMPILATION_UNIT` après `FIX_WITH_CLAUSES`. Pour chaque spécification lue de la fermeture (`XD_NBR_PAGES` non nul) : parcours des paquetages et génériques déclarés, spécifications d'instances comprises ; chaque instance qui porte un corps passe par `NOTER_GENERIQUES_INTERNES` (lot A6), qui pose la fiche des génériques dont le corps s'y trouve. Le codage n'est remis à zéro que sur le sous-arbre de ces corps génériques : le reste du corps de l'instance décrit, dans le cas (b), des objets réels déjà codés.

Cela donne le cas (b) : `VP.S.ITERER` a une fiche ; sa copie nomme les objets de `VP.S` par leurs nœuds d'origine.

### 3.3 Recopie — `GEN_SUBS.RECOPIER_CORPS_LU` (S2)

Repli de `RECOPIER_INSTANCE` quand la table de l'instance d'origine manque : copie forcée du sous-arbre du corps lu, par la table de la copie **en cours** ; la table est gardée dans `INSTANCES` pour la nouvelle instance. L'unité qui contient le corps est retrouvée par ses pages dans `UNITES_LUES`.

Cela donne le cas (a), et la chaîne des Graph : `Vertex_Set` copié avec son corps, puis `Vertex_Set.Iterate` instancié dans le corps de Graph.

## 4. Ce que la note laissait à vérifier

| Point | Constat |
|---|---|
| Retrouver l'unité d'un nœud lu | par les pages des unités de `UNITES_LUES` |
| Hypothèse de `FIN_DU_SOUS_ARBRE` pour un corps atteint par `XD_BODY` | non démontrée ; les essais passent (témoin, 8 Graph) |
| Objets du corps d'une instance nommables depuis une autre unité (cas b) | oui : l'état de `VP.S` est partagé entre l'appel direct et l'itérateur du client (témoin) |
| Obsolescence | la spécification qui déclare une instance dépend déjà au catalogue du `.BDY` du générique |

## 5. Réponses de l'utilisateur (11 décembre)

1. Garder le corps des seules instances qui en ont l'usage : **oui** (seconde solution).
2. Faire le cas du paquetage ordinaire maintenant : **oui**.
3. Deux lots : **oui**.

## 6. Mesures (S1 et S2 ensemble)

| Contrôle | Résultat |
|---|---|
| S1 seul (T1 par gnat) | cas (b) juste ; cas (a) inchangé |
| Point fixe, runtime et TLALOC reconstruits | `T_k` = `T_m` = 13 179 664 octets ; `.BDY` et `.DCL` du runtime et `.DCL` de TLALOC inchangés |
| ACVC série B (référence `b7845f0`) | 1 184 B_PASSED, aucun verdict ni compte de lignes manquées changé |
| ACVC série C hors tasking | 1 891 PASSED, aucun verdict changé sur 2 521 tests |
| Témoin `instspec1` | avant : quatre `CORPS DU GENERIQUE … NON DISPONIBLE` ; après : PASSED |
| Témoins des lots A3, A5, A6 | PASSED |
| Taille des `.DCL` du témoin | 2 560 → 7 168 ; 5 632 → 13 824 ; 4 608 → 8 704 octets |
| Corpus Booch recompilé | 1 002 / 1 002 ; bibliothèque 25 → 26 Mo |
| Booch, 8 Graph (`TGR1` à `TGR8`) | sommets, arcs, attributs, trois itérateurs, suppressions, vidage : 8 / 8 |
| Booch, essai de fumée des 222 composants | inchangé : 222 construits, 218 sans exception, 4 anneaux bornés |

S2 n'a pas été mesuré à part à l'ACVC ni au point fixe.

## 7. Vu en passant, hors de ces lots

- `TREE_ARBITRARY_SINGLE_UNBOUNDED_MANAGED` instancié : `TROU CHAMPS_REGULIERS : offset non statique (les offsets SUIVANTS seraient faux)`. Non réduit.
- `X.A := (others => 1);`, `A` composant tableau à bornes dynamiques : `TROU CODE_ARRAY_AGGREGATE_OPERAND`. Hors généricité (`a9b.ada`).
