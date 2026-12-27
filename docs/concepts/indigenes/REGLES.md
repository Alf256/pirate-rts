# Faction indigène : proposition de règles

Brouillon à valider. Rien n'est codé, aucune issue n'est ouverte, et `docs/SPEC.md` ne change pas avant accord. **Demandé** : vient du cahier des charges de Nurtal. **Proposé** : ajouté pour que la règle tienne dans le jeu actuel ; tout chiffre proposé est à régler en partie d'essai.

## L'idée

Un peuple qui gagne en vivant bien, pas en exportant. Il ne va pas en Europe et n'a pas de canon. Plus il exploite son île, moins il est heureux. Il vit de peu, chaparde chez ses voisins et compte sur sa discrétion.

## À trancher

Chaque question a une réponse conseillée ; les règles plus bas la suivent.

1. **Comment la production freine-t-elle le bonheur ?** Le cahier des charges se lit de trois façons, comparées dans « Bonheur ». Conseil : chaque exploitation au travail ajoute 10 secondes à l'attente.
2. **À quoi sert le bonheur ?** Conseil : il remplace l'or. Il paie les unités et les niveaux 4 et 5, et des fêtes le changent en points de victoire.
3. **Comment marquent-ils des points ?** Conseil : par les fêtes, et par chaque cargaison volée ramenée au village.
4. **Comment un port se défend-il des ouistitis ?** Conseil : ses soldats et ses canons les font fuir, et le propriétaire est prévenu au premier vol.
5. **Comment survivent-ils à une attaque sans canon ?** Conseil : des guetteurs qui voient loin et une embuscade en forêt, plutôt qu'un fort.

## Bonheur

- **Demandé** : une ressource propre à la faction, qui monte seule de 1 point toutes les 30 secondes, sauf quand on produit ou qu'on construit.
- **Demandé** : 10 secondes d'attente de plus par point de ressource venu d'une exploitation.
- **Proposé** : un seul compteur pour tout le peuple, et non un par village.
- **Proposé** : un chantier arrête le compteur tant qu'il dure. Deux chantiers à la fois ne l'arrêtent qu'une fois : mieux vaut bâtir d'un coup.
- **Proposé** : les exploitations dorment la nuit, comme chez les autres camps. La nuit, le bonheur monte donc à plein.

Bonheur gagné par minute, en moyenne sur un jour et une nuit (11 minutes), sans chantier :

| Lecture de la règle | Aucune exploitation | 3 exploitations | 6 exploitations |
| --- | --- | --- | --- |
| A. Chaque cargaison livrée retarde une fois le prochain point de 10 s | 2,0 | 1,9 | 1,7 |
| **B. Chaque exploitation au travail ajoute 10 s à l'attente (conseillé)** | 2,0 | 1,5 | 1,3 |
| C. Rien ne monte tant qu'une exploitation travaille | 2,0 | 0,9 | 0,9 |

A se sent à peine : une exploitation ne livre qu'une cargaison toutes les 4 minutes. C punit la première exploitation et rend les suivantes gratuites. B fait payer chacune.

### Ce que paie le bonheur (proposé)

| Dépense | Prix |
| --- | --- |
| Guerrier perroquet | 5 bonheur, 1 nourriture |
| Dresseur et ses deux ouistitis | 10 bonheur, 2 nourriture |
| Ouistiti perdu, à remplacer | 3 bonheur |
| Niveaux 4 et 5 d'un bâtiment, à la place du rhum et de la toile | 10 puis 20 bonheur |
| Fête : 50 points de victoire | 10 bonheur, 1 nourriture |

- Une fête dure 30 secondes au village, se voit et s'entend de près : elle trahit un village caché.
- Repère : sans rien dépenser d'autre, avec 3 exploitations, une fête toutes les 7 minutes environ. Deux mille points seraient alors très longs à atteindre : le vol doit rapporter une bonne part, ou la fête coûter moins cher. C'est le premier chiffre à régler.

## Bâtiments

| Bâtiment | Demandé | Proposé |
| --- | --- | --- |
| **El pueblo** | L'équivalent du port : quelques huttes et un ponton | Mêmes niveaux, stock et prise par des soldats que les autres ports. Construit la pirogue à balancier et recrute les unités. Ni Fort, ni chantier naval, ni canon au niveau 3 |
| **Camp de chasseurs** | L'équivalent des trappeurs | Bâti sur un gisement de gibier. Donne des fourrures et consomme les animaux, comme chez les autres |
| **Camp des cueilleurs** | L'équivalent de la ferme, tourné vers le verger | Bâti sur une terre fertile. Donne de la nourriture au rythme d'un champ. Une réserve, mais pas de moulin |
| **Village de pêche** | La fonction de la cabane de pêcheur | Un par village, au bord de l'eau. Donne de la nourriture et, au niveau 3, la pirogue de pêche |

- **Proposé** : ils gardent la scierie des autres camps, sous une autre apparence, car tout se bâtit en bois. Elle reste à dessiner.
- **Proposé** : la pierre vient de la carrière, elle aussi à dessiner. L'autre choix est de remplacer la pierre par du bois dans leurs prix. Mine et plantation leur sont fermées : l'or et les épices se volent.
- **Proposé** : distillerie, atelier de toile et poudrière leur sont fermés.

## Pirogues

| | Pirogue à balancier | Pirogue de pêche |
| --- | --- | --- |
| Rôle demandé | Porte ressources et unités, sans canon | Pêche |
| Règles proposées | Remplace le petit navire du camp : 45 s, 2 bois et 1 nourriture | Celles de la barque de pêche, sans changement |
| Coque proposée | 60 (petit navire : 90) | 30 |
| Vitesse proposée | 22 (petit navire : 20) | celle de la barque |
| Place proposée | 1 cargaison et 1 unité | aucune |

- **Demandé** : elle peut aborder, avec peu de chances de réussir. **Proposé** : 20 % à niveau égal, contre 65 % pour un pirate. Comme partout, la cible doit être sous 50 % de coque ; sans canon, la pirogue profite donc surtout des combats des autres.
- **Proposé** : elle ne choisit pas de classe, et un navire abordé avec succès rejoint leur flotte sous leurs couleurs.
- **Proposé** : le navire amiral est une grande pirogue, plus solide, à dessiner. Coulé, il devient un radeau comme les autres.

## Unités

### Dresseur de ouistitis

- **Demandé** : il dresse des ouistitis qui volent des ressources dans les ports ennemis, seulement sur la même île que lui.
- **Proposé** : clic droit sur un port ennemi de la même île, à 60 unités au plus. Un ouistiti y court, prend 1 cargaison en 5 secondes et la rapporte au dresseur, qui la garde jusqu'à son retour au village ou à une pirogue. Il en porte 2 au plus.
- **Proposé** : le ouistiti prend ce que le port a en plus grande quantité, jamais les 2 bois gardés pour la première scierie.
- **Proposé** : après un vol, le même port est sur ses gardes 60 secondes, pour ne pas être vidé d'un coup.
- **Proposé** : une cargaison volée et rapportée au village vaut 25 points, et 1 bonheur.
- **Défense proposée** : un tir de soldat ou de canon fait lâcher son butin au ouistiti et le renvoie au dresseur. Le propriétaire reçoit l'alerte habituelle, qui dit où il est volé, pas où se cache le dresseur.
- Le dresseur est seul et tombe vite : le protéger ou le cacher fait partie du jeu.

### Guerrier perroquet

- **Demandé** : un guerrier solitaire, en armure de plumes, très peu efficace.
- **Proposé** : un seul homme, qui se bat au contact et vaut environ 2 soldats. Il marche à 6 unités par seconde, contre 5 pour des mousquetaires.
- **Proposé** : il sert à escorter le dresseur, à faire fuir des charrettes et à défendre le village. Seul, il ne prend pas un port ; à trois, ils le peuvent, en deux fois plus de temps.

- **Proposé** : dresseurs et guerriers comptent dans la limite de 3 unités par joueur.

## Se défendre sans canon

- **Proposé** : un guetteur dans un palmier donne au village une vue plus longue que celle d'un port.
- **Proposé** : leurs unités à l'arrêt dans la forêt ne se voient qu'à 15 unités. C'est la règle la plus risquée : elle touche au brouillard de guerre de tous les camps. Elle peut attendre une deuxième version.

## Ce qui manque encore

- Les trois spécialités et leurs compétences, comme pour chaque camp : à écrire une fois ces règles essayées.
- Les quêtes : beaucoup parlent d'export ou de canons, et demandent une version à eux.
- À dessiner : scierie, carrière, grande pirogue, niveaux 2 à 5 des bâtiments, chantiers, charrette et porteurs.

## Ordre proposé

1. El pueblo, les trois exploitations et le bonheur : on peut habiter une île.
2. Les deux pirogues.
3. Les fêtes et leurs points : on peut gagner.
4. Le dresseur et ses ouistitis.
5. Le guerrier perroquet.
6. Spécialités, quêtes, niveaux et guetteurs.
