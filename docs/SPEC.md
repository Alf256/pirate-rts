# Spécification de la première version

**Statut : décidé avec Nurtal et confirmé par Alf le 24/12/2026.**

Ce document fait référence pour les règles et les chiffres de la première version. S'il contredit un autre document, c'est lui qui compte. Les mots du domaine sont définis dans [GLOSSARY.md](../GLOSSARY.md).

## But

Un prototype à jouer entre amis, pour vérifier que le jeu est amusant. 3 joueurs en ligne, une carte : Français, Espagnols et Pirates. Formes 3D propres à chaque civilisation, d'après les planches de `docs/style/`.

## Règles

### Départ et victoire

- Chaque joueur a un port, un navire et un explorateur à bord de ce navire.
- Le premier à atteindre le score fixé avant la partie gagne. Par défaut : 2 000.
- Le score ne se dépense pas et ne baisse jamais.
- Chacun pour soi, sans alliance officielle.
- L'hôte peut lancer une **partie d'essai**, décochée par défaut et visible de tous dans le salon. Les attentes (récolte, abattage, repousse, construction, exploitations, amélioration, raffinage, retour des charrettes, fondation, voyage, tempêtes, vent, jour et nuit) sont divisées par 3 ; pas les combats. Chaque premier port commence avec 500 de chaque ressource que son camp peut se procurer sans voler et les arbres abattus à moins de 16 unités, et un stock peut contenir 600 de chaque au niveau 1 : de quoi bâtir et améliorer tous les bâtiments et toutes les extensions d’une colonie.
- Dans une partie d'essai, chaque joueur commence aussi avec cinq navires de plus : le petit navire de son camp, une frégate, un galion, un vaisseau de ligne et un baleinier. Un joueur indigène ne reçoit que son petit navire, une pirogue à balancier. Sa limite de flotte monte d'autant, donc il peut construire comme d'habitude. Un banc de 4 baleines vit près de chaque port de départ, à moins d'une minute de navigation.
- **Adversaires de l'ordinateur** : dans le salon, la case « Avec IA », décochée par défaut, en ajoute un ; l'hôte choisit ensuite leurs camps, un par camp libre, sauf les Indigènes, qu'il ne sait pas jouer. La décocher les enlève tous. Chacun prend une des trois places. Il suit les règles de tous : il ne connaît que ce qu'il voit et n'agit que par des ordres, sans ressource offerte. Il bâtit ses exploitations, agrandit ses ports, fonde des colonies, construit des navires, exporte et achète ses compétences. Les Pirates abordent. Les frégates et les vaisseaux de ligne d'un marchand s'arment, attaquent les ennemis qu'ils voient et, après 4 minutes de partie, croisent devant les ports de départ des autres. Il évite les navires protégés par les canons d'un port et rentre se réparer sous 40 % de coque.
- **Pause** : la touche F3 arrête la partie pour tous les joueurs, et n'importe lequel la reprend de la même façon. Une feuille en haut de l'écran dit qui l'a arrêtée. Rien n'avance et aucun ordre ne passe, mais chacun peut encore parcourir la carte et lire les menus. La mer continue de bouger. Un joueur qui revient pendant une pause la retrouve.

### Paliers

| Score | Navires max | Ports max |
| --- | --- | --- |
| 0 | 3 | 2 |
| 200 | 4 | 3 |
| 400 | 4 | 4 |
| 600 | 5 | 5 |
| 800 | 6 | 6 |

Peu de navires, mais précieux : le port sert à les soutenir. On commence avec un seul, et trois places.

### Points

| Action | Points |
| --- | --- |
| Cargaison exportée (marchands) | 50 |
| Commande de la métropole expédiée (marchands) | 50, et 10 par cargaison au-delà de la deuxième |
| Port fondé | 50 |
| Navire abordé (pirates, corsaires et baleiniers) | 50 |
| Place de cale occupée du navire abordé (pirates, corsaires et baleiniers) | 50 de plus |
| Cargaison d'indigo du navire abordé | encore 50 de plus |
| Baleine prise | 50, et 10 par niveau de la baleine |
| Quête réussie | 25 |
| Navire coulé | 0 |

Le joueur voit ses points s'élever là où il les gagne : au bord Europe, au quai, au nouveau port, au navire abordé, à la baleine prise, au port d'une quête réussie.

### Spécialité et compétences

- Chaque joueur choisit une des trois spécialités de son camp. Le choix est définitif, mais peut attendre : sans lui, on joue normalement.
- Une compétence s'achète avec des points de compétence (PC). Chacun commence avec 3 PC, dans toute partie, d'essai ou non, et les quêtes en donnent d'autres.
- Chaque arbre a huit compétences sur trois étages. Il en faut une du premier pour ouvrir le deuxième, et deux du deuxième pour ouvrir le troisième. Elles coûtent 1, 1 puis 2 PC.

| Camp | Spécialité | Étage 1 | Étage 2 | Étage 3 |
| --- | --- | --- | --- | --- |
| Pirates | Contrebande | Comptoir pirate, Entrepôts pleins, Bonnes routes | Passages de nuit, Manœuvre, Ateliers | Doubles fonds, Longue-vue |
| Pirates | Piraterie | À bout portant, Bon vent, Charpentiers | Crochets d'abordage, Canonniers, Manœuvre | Part du butin, Amirauté |
| Pirates | Militaire | Marche forcée, Solde, Remparts | Déserteurs, Tir groupé, Siège | Grande armée, Élite |
| Français | Marine royale | Ligne de bataille, Charpentiers du bord, École des mousses | Première bordée, Tir au gréement, Arsenal royal | Amirauté, Jusqu'au dernier homme |
| Français | Corsaire | Lettre de marque, Marche forcée, Bon vent | Crochets d'abordage, Siège, Manœuvre | Part de prise, Élite |
| Français | Les Négociants | Maison des fourrures, Convois, Assurance | Indigoterie, Commandes au choix, Navire de commerce | Crédit, Monopole |
| Espagnols | Flotte au trésor | Cales sèches, Entrepôts pleins, Quint du roi | Canonniers, Chêne massif, Flotte des Indes | Bonnes affaires, Escorte royale |
| Espagnols | Foi | Solde, Bonnes récoltes, Reliques | Vétérans, Contremaîtres, Pèlerinage | Colonie prospère, Reliquaire |
| Espagnols | Fortification | Solde, Remparts, Charpentiers | Tir groupé, Casemates, Poudre sèche | Grande armée, Grand fort |

| Étage | Compétence | Effet |
| --- | --- | --- |
| 1 | Marche forcée | Soldats 15 % plus rapides |
| 1 | Solde | Renforts 40 % plus rapides |
| 1 | Remparts | Bâtiments 25 % plus solides |
| 1 | Bon vent | Navires 8 % plus rapides |
| 1 | Charpentiers | 1 bois répare 75 points de coque au lieu de 50 |
| 1 | Cales sèches | Navires construits 25 % plus vite |
| 1 | Bonnes récoltes | Récolte 15 % plus rapide |
| 1 | Entrepôts pleins | 1 place de plus par ressource dans chaque port |
| 1 | Bonnes routes | Charrettes 40 % plus rapides |
| 2 | Tir groupé | Tirs des soldats 15 % plus forts |
| 2 | Vétérans | Une recrue commence au moins au niveau 2 |
| 2 | Siège | Un port se prend 40 % plus vite |
| 2 | Canonniers | Canons rechargés 15 % plus vite |
| 2 | Chêne massif | 15 % de coque en plus |
| 2 | Manœuvre | Navires : virage 20 % plus rapide |
| 2 | Ateliers | Recettes 25 % plus rapides |
| 2 | Négoce | La commande suivante arrive deux fois plus tôt |
| 2 | Contremaîtres | Chantiers 30 % plus rapides |
| 3 | Grande armée | Une unité de soldats de plus |
| 3 | Élite | Unités spéciales dès le niveau 1 du Fort ou de la taverne |
| 3 | Amirauté | Un navire de plus, à tous les paliers |
| 3 | Longue-vue | Navires voient 30 % plus loin |
| 3 | Colonie prospère | Une charrette de chantier de plus par port |
| 3 | Bonnes affaires | 10 points de plus par export, commande ou abordage |

Propres aux pirates :

| Étage | Compétence | Effet |
| --- | --- | --- |
| 1 | Comptoir pirate | Débloque ce bâtiment : voir « Comptoir pirate » |
| 1 | À bout portant | Tirs 25 % plus forts à 24 unités ou moins, la bonne distance d'un canon à courte portée |
| 2 | Passages de nuit | Contrebandiers 50 % plus fréquents |
| 2 | Crochets d'abordage | 10 points de chance de plus à l'abordage, comme chez les corsaires français |
| 2 | Déserteurs | Des soldats d'élite rejoignent le joueur : voir « Unités spéciales » |
| 3 | Doubles fonds | Un contrebandier prend 2 cargaisons de plus |
| 3 | Part du butin | 25 points de plus par cargaison à bord d'un navire abordé |

Propres aux Français :

| Étage | Compétence | Effet |
| --- | --- | --- |
| 1 | Ligne de bataille | Trois navires proches rechargent 20 % plus vite : voir « Marine royale » |
| 1 | Charpentiers du bord | Hors combat, un navire se répare seul, jusqu'à mi-coque |
| 1 | École des mousses | Débloque cette extension de la cabane de pêcheur |
| 1 | Lettre de marque | Tous les navires du joueur peuvent aborder, comme ceux des pirates |
| 1 | Maison des fourrures | Débloque ce bâtiment |
| 1 | Convois | Deux navires chargés qui voguent ensemble vont 20 % plus vite : voir « Négociants » |
| 1 | Assurance | Une cargaison coulée revient à la colonie |
| 2 | Première bordée | Après 30 secondes sans tirer, la première bordée compte double |
| 2 | Tir au gréement | Un boulet chaîné qui touche ralentit sa cible de 30 % pendant 10 secondes |
| 2 | Arsenal royal | Débloque ce bâtiment |
| 2 | Crochets d'abordage | 10 points de chance de plus à l'abordage |
| 2 | Indigoterie | Débloque cette extension de la carrière |
| 2 | Commandes au choix | La métropole propose deux commandes, le joueur en prend une |
| 2 | Navire de commerce | Un navire vient vendre le trop-plein des ports : voir « Navire de commerce » |
| 3 | Jusqu'au dernier homme | Un navire perdu flotte et tire encore 10 secondes |
| 3 | Part de prise | 25 points de plus par abordage |
| 3 | Crédit | Un chantier se lance avec la moitié de son prix, le reste se paie pendant les travaux |
| 3 | Monopole | Trois voyages de suite avec la même ressource : 30 % de points en plus |

Propres aux Espagnols :

| Étage | Compétence | Effet |
| --- | --- | --- |
| 1 | Quint du roi | 15 points de plus par or exporté |
| 1 | Reliques | Des reliques à rapporter à une mission : voir « Reliques » |
| 2 | Flotte des Indes | Un galion escorté exporte l'or en trop : voir « Flotte des Indes » |
| 2 | Pèlerinage | 2 or de plus par relique |
| 2 | Casemates | À moins de 20 unités d'un de leurs Forts, les soldats résistent 40 % mieux |
| 2 | Poudre sèche | Canons des ports rechargés 25 % plus vite |
| 3 | Escorte royale | Une frégate de plus avec la flotte |
| 3 | Reliquaire | 50 points par relique |
| 3 | Grand fort | 2 canons de plus par Fort, sur deux batteries hautes que tous les joueurs voient |

**Marine royale.** Ces compétences agissent seules, sans ordre à donner.

- Ligne de bataille : trois navires armés du joueur, à 40 unités au plus de celui qui tire, lui compris. Un navire sans canon ne compte pas. La fiche du navire dit quand la ligne est formée.
- Charpentiers du bord : 20 secondes sans tirer ni être touché, puis 1 point de coque par seconde, où que soit le navire. Un tir ou un coup reçu les arrête.
- Première bordée : un seul flanc, celui qui tire le premier. Elle peut emporter plus de la moitié de la coque d'un petit navire.
- Tir au gréement : plusieurs boulets ne ralentissent pas davantage, mais relancent les 10 secondes. Seul le propriétaire du navire touché le lit sur sa fiche.
- Jusqu'au dernier homme : pendant ces 10 secondes, le navire ne se touche plus, ne s'aborde pas, ne se répare pas et ne peut pas partir en Europe. Tous ceux qui le voient savent qu'il coule. Un navire amiral devient ensuite un radeau, comme d'habitude.

**Négociants.** Ces compétences agissent seules, elles aussi, sauf le choix d'une commande.

- Convois : deux navires du joueur, à 40 unités l'un de l'autre au plus, avec au moins une cargaison chacun. La fiche du navire le dit. Une barque de pêche ou un navire marchand ne compte pas.
- Assurance : tout ce que portait un navire coulé va au port du joueur le plus proche, même au-delà de la limite du stock. Un navire pris à l'abordage n'est pas assuré, ni un navire marchand.
- Commandes au choix : les deux commandes demandent des ressources différentes. Accepter l'une retire l'autre, et refuser retire les deux. Un port qui n'a qu'une ressource à offrir n'en reçoit qu'une.
- Crédit : pour un bâtiment, une exploitation, une extension ou une amélioration, pas pour une réparation ni un navire. Le port verse tout ce qu'il a sur ce prix, au moins la moitié des cargaisons. Le reste est pris sur son stock dès qu'il y arrive, et le chantier attend ce qui n'est pas payé. Le bois gardé pour la première scierie n'est jamais pris.
- Monopole : le bonus commence au troisième voyage de suite et dure tant que la ressource ne change pas. Un voyage qui en vend deux remet le compte à zéro. Seuls comptent les voyages des navires du joueur, pas ceux du navire de commerce.

**Bâtiments à débloquer.** L'école des mousses, l'arsenal royal, la maison des fourrures et l'indigoterie ne se bâtissent qu'avec leur compétence. Pris avec une colonie, ils gardent leur effet, mais une école ou une indigoterie ne s'améliore qu'avec la compétence.

**Flotte des Indes.** Quand le stock d'or d'un port est plein, un galion y charge 3 or et part pour l'Europe avec une frégate. Une seule flotte à la fois par colonie, puis 2 minutes d'attente. Personne ne la commande, et elle ne compte pas dans la flotte du joueur. L'or rapporte autant qu'un export ordinaire quand le galion quitte la carte. D'ici là, on peut le couler ou le prendre : l'escorte finit alors la route seule.

**Reliques.** La première apparaît une minute après l'achat de la compétence, la suivante 5 minutes après la remise ou la perte de la précédente. Elle attend sur une île, à plus de 50 unités de tout port et de la relique d'avant, là où des soldats peuvent débarquer et marcher. Seul son joueur la voit, d'une croix d'or sur la minicarte. Une de ses unités la ramasse en passant et la porte à une de ses missions, contre 3 or. Les autres joueurs peuvent attaquer l'unité, sans savoir ce qu'elle porte : si elle tombe à terre, la relique reste là ; en mer, elle est perdue.

- Une compétence peut servir plusieurs spécialités. Toutes sont dans `Balance.skill_list` : en ajouter une demande une entrée dans cette liste, son icône et son test.
- L'effet est immédiat et vaut pour tout ce que le joueur possède, même acquis ensuite. Ce qu'il perd suit les compétences de son nouveau joueur.
- Une coque ou un bâtiment renforcés gardent la même part de dégâts.
- Tout se lit dans le livre de bord, qui couvre l'écran sans arrêter la partie. Au début, il montre trois feuilles, une par spécialité du camp, avec sa scène peinte. On signe d'un cachet de cire, en deux clics pour éviter une erreur, ou on remet à plus tard.
- Ensuite, le bouton du livre, en haut à droite, ou la touche K ouvre l'arbre : la scène à gauche, les compétences à droite. Acquise, elle porte un cachet ; disponible, son prix est entouré ; verrouillée, elle a un cadenas, et son étage dit combien de compétences il attend. Échap referme le livre.
- Le bouton brille et affiche les PC tant qu'il en reste.
- Les adversaires ne reçoivent ni la spécialité, ni les PC, ni les compétences. La coque et les dégâts d'un bâtiment leur arrivent sans le bonus, pour ne pas le trahir.

### Quêtes

- Chaque tranche de 10 minutes de jeu apporte à chaque joueur une quête de la colonie, à un moment tiré au sort pour lui, mais jamais avant 3 minutes. Un voyageur débarque alors au port avec elle. Ces durées sont divisées par 3 dans une partie d'essai. Il choisit le premier comptoir commercial du joueur, sinon son premier port.
- Une quête est pour cette colonie-là, qu'elle nomme : « Quête pour Port-Margot ». Ce qui se fait à terre s'y fait : seuls le rhum de ses distilleries et les unités de sa caserne comptent. Ce qui se fait en mer, baleines, convois et exportations, compte d'où que partent les navires. La récompense arrive dans cette colonie.
- Un joueur a une seule quête de la colonie à la fois. Il l'accepte, la refuse ou l'ignore, sans limite de temps. Si l'heure de la suivante passe entre-temps, elle arrive dès que celle-ci est finie, refusée ou abandonnée. Rien d'autre n'attend sa réponse.

| Quête | Camp | But | Récompense | À chaque retour |
| --- | --- | --- | --- | --- |
| Fête à la taverne | Pirates | Fabriquer 4 cargaisons de rhum | 1 PC et 10 or | 2 rhums de plus |
| Fête du gouverneur | Français | Avoir 3 unités de mousquetaires recrutées dans la colonie, celles déjà formées comprises | 1 PC et 10 or | Un niveau de plus, jusqu'au dernier |
| Fête de la sardine | Espagnols | Chasser une baleine | 1 PC et 10 nourriture | 1 baleine de plus |

- Le rhum et les baleines comptent à partir de l'acceptation. Une unité spéciale n'est pas une unité de mousquetaires.
- Toute quête réussie, maritime comprise, donne aussi 25 points de score, qui s'élèvent au-dessus du port de la récompense. Ses adversaires ne voient que son score monter.
- La récompense arrive une seule fois, même au-delà de la limite du stock. Si la colonie est perdue, la quête passe à une autre et garde ce qui est déjà fabriqué ou chassé ; s'il n'en reste aucune, elle attend la prochaine. Une annonce le dit au joueur.
- Les pirates ne vendent pas leur or : chez eux, 1 or remplace 1 ressource manquante dans un prix, comme avec un hôtel des monnaies.
- Les adversaires ne savent rien des quêtes d'un joueur.
- Le voyageur attend sur le quai et un parchemin s'ouvre en haut à droite. Replié, il laisse une ligne qui nomme la quête et sa colonie, dit où elle en est, et le rouvre d'un clic en menant la caméra à la colonie. Un clic sur le nom de la colonie, dans le parchemin, y mène aussi.
- Toutes les quêtes sont dans une liste de `Balance` : origine, camps, but et récompense. En ajouter une demande une entrée et son test. Un nouveau but demande aussi un appel à `QuestSystem.advance`.

### Quêtes maritimes

- Chacun reçoit aussi des quêtes maritimes : une par tranche de 10 minutes de jeu, à un autre moment tiré au sort, à 1 minute au moins de celui de sa quête de la colonie. Un joueur en a une seule à la fois, en plus de sa quête de la colonie. Elles reviennent telles quelles, sauf celle des fourrures, qui en demande 2 de plus à chaque fois.

| Quête | Camp | But | Récompense |
| --- | --- | --- | --- |
| Intercepter un convoi | Pirates | Couler ou aborder un navire du convoi | 1 PC |
| Défendre un galion | Espagnols | Un galion de la métropole arrive au port | 1 PC |
| Expédier des fourrures | Français | 5 fourrures exportées en Europe | 1 PC et 10 or |

- **Convoi** : à l'acceptation, deux galions anglais, 2 or chacun, et une frégate d'escorte traversent la carte d'un bord au bord opposé. S'ils en sortent, ou si un autre les coule tous, la quête est perdue et une autre viendra.
- **Galion** : à l'acceptation, il part du bord Europe vers le port de la quête, et deux corsaires de niveau 3 l'attaquent en chemin : seul, il coule presque toujours. À quai, la quête est gagnée et il repart. S'il coule ou s'il est pris, elle est perdue. Si le port change de camp, il va à l'autre port de la quête, ou rentre s'il n'y en a plus.
- **Fourrures** : toutes comptent à partir de l'acceptation, d'où qu'elles viennent, y compris celles d'une commande de la métropole.
- La route du convoi ou du galion est dessinée à l'encre sur la mer et sur la petite carte de celui qui a la quête. Elle ne dit pas où sont les navires : comme les autres, ils se voient à portée de vue seulement, et personne n'apprend un combat ou un naufrage qu'il ne voit pas.
- Ces navires n'appartiennent à aucun joueur. Tout le monde peut les attaquer. Ils ne tirent que sur qui les attaque, sauf les corsaires, déjà ennemis du galion et de son joueur. Un port, des soldats ou un navire marchand que personne ne commande ne tirent pas les premiers sur eux. Les autres navires le font s'ils sont en « Feu à volonté ».
- Couler un de ces navires ne rapporte aucun point. L'aborder rapporte autant qu'un navire marchand : 50 points, et 50 par cargaison à bord.
- Une quête abandonnée ne fait pas disparaître ses navires : ils finissent leur route.

### Ports

- Chaque port est une **colonie**, avec son nom : un nom au hasard, propre à son camp et différent des autres colonies de la partie. Son propriétaire le change d'un clic en tête du menu du port, en 20 caractères au plus. Les annonces la nomment. Un port pris garde son nom, que son nouveau propriétaire peut changer. Un adversaire ne reçoit ce nom que lorsqu'il voit le port.
- Au début de la partie, une fois le livre de bord fermé, une fenêtre propose de nommer sa première colonie : le joueur écrit un nom, ou en tire un autre avec « Au hasard ». Elle revient à chaque colonie fondée, mais pas pour un port pris. La partie ne s'arrête pas ; fermer la fenêtre garde le nom déjà donné.
- Un port ne produit rien seul : ses exploitations et ses ateliers remplissent son stock.
- Exploitations, scieries, distillerie, atelier de toile et poudrière s'arrêtent au début du crépuscule et reprennent au début de l'aurore, là où ils en étaient. Seul un camp de trappeurs qui a des coureurs des bois continue, avec sa charrette : voir « Exploitations ». Une charrette déjà chargée finit son trajet et livre. **Les charrettes des exploitations passent la nuit à l'entrepôt**, ou au port s'il n'y en a pas : une charrette vide y rentre dès le crépuscule, et toutes repartent à l'aurore. À l'intérieur, personne ne les voit ni ne les vise. Les charrettes de chantier et les porteurs travaillent aussi la nuit.
- Au crépuscule, les ouvriers des exploitations rentrent à pied dans la maison de l'exploitation, et ceux des ateliers et des quais dans leur bâtiment. Ils ressortent à l'aurore. Restent dehors les gardes, les recrues, les gens de la taverne et les ouvriers d'un chantier, qui continue la nuit. C'est un décor. Les chantiers, le chantier naval et le recrutement continuent la nuit.
- Le stock est compté par ressource et limité à 3 de chaque au niveau 1.
- Le port de départ d'un marchand commence avec 1 cargaison d'or, d'épices ou de fourrures. Un port fondé ensuite ne reçoit que le chargement du navire qui le fonde.
- Tout port construit le petit navire de son camp, et lui seul : 45 secondes, dans la limite de flotte. Voir « Petits navires et classes ».
- Il coûte 2 bois et 1 nourriture, pris dans le stock du port qui construit. Annuler lui rend tout.
- Un camp ne paie que les ressources qu'il peut se procurer sans voler : les pirates ne paient jamais d'or, d'épices ni de fourrures.
- Un port tire faiblement sur l'ennemi le plus proche à portée, navire ou soldats à terre, mais seulement avec les canons qu'on voit : la petite tour de son quai à partir du niveau 3, et ceux de son Fort. Avant, il ne tire pas. La Tour, bâtiment à poser, tire avec les siens depuis sa place, même dans un port de niveau 1.
- Chaque canon visible tire un boulet, qui part de sa bouche, sur l'ennemi le plus proche de lui.
- Un canon ne tire que devant lui, dans un arc de 110°, à 60 unités au plus. La petite tour ne couvre que la mer ; les canons du Fort suivent ses côtés, et ceux de l'arrière gardent les terres sans jamais tirer vers la mer. La Tour tourne avec la molette au moment de la poser : ses canons tournent avec elle.
- L'arc de chaque canon se dessine au sol quand on choisit son port, toujours pour un port ennemi, et pendant qu'on pose une Tour. Un clic sur une de ses Tours montre les arcs de ses canons, et en vert celui du canon qu'ajoutera le niveau suivant. Un port sans canon n'en montre aucun.
- Un canonnier sert chaque canon. Il abaisse son boutefeu quand le coup part, puis le canon fume 3 à 4 secondes. Les Français ont leur unité de canonniers ; les autres camps, leurs propres soldats. Ce n'est qu'un décor : il ne se blesse pas.
- Un port ne se détruit pas, il se prend : voir « Attaque des ports ».
- Un port ne monte de niveau que par une amélioration payée, jusqu'au niveau 5 : voir « Améliorations ».
- Chaque niveau ajoute 1 place au stock de chaque ressource, la moitié des dégâts de départ aux canons et une charrette de chantier. Tous voient le niveau d'un port.

### Indigènes

Quatrième camp, sur la branche `faction-indigene`. Ses règles arrivent une par une : voir `docs/concepts/indigenes/REGLES.md`.

- Trois joueurs au plus, comme avant. Les Indigènes n'ont pas de départ à eux sur la carte : ils prennent celui d'un camp absent, avec du gibier à portée si possible.
- Leur port est **El pueblo** : trois huttes et un ponton. Stock, niveaux, colonies et prise suivent les règles des autres ports.
- Un village bâtit l'entrepôt, la scierie, la cabane de pêcheur et les exploitations de nourriture et de pierre, et un camp de dressage. Ni Fort, ni chantier naval, ni Tour, ni atelier. Au niveau 3, il n'a pas la petite tour à canon : il ne tire jamais.
- Ils ne sont pas marchands : ni voyage en Europe, ni comptoir, ni cargaison de départ. L'or, les épices, les fourrures et ce qui se fabrique se volent. Leurs prix n'en demandent donc pas.
- Un Fort ou une Tour pris gardent leurs canons.
- **Bonheur** : un seul compteur pour tout le peuple, connu de son joueur seul. Il monte d'un point toutes les 30 secondes. Chaque exploitation au travail ajoute 10 secondes à cette attente ; celles que la nuit, un stock plein, le manque d'arbres ou de ouistitis arrêtent n'ajoutent rien, et le camp de dressage non plus. Durées divisées par 3 dans une partie d'essai, qui commence avec 20 points.
- Un chantier, amélioration et réparation comprises, arrête le compte tant qu'il dure. Plusieurs ne l'arrêtent qu'une fois, et il reprend où il en était. Construire un navire ne l'arrête pas.
- Le bonheur se paie comme une ressource, depuis n'importe quel village. Il ne se stocke pas, ne se transporte pas, ne se remplace pas par de l'or et ne se vole pas : qui prend un village n'en reçoit pas.
- **Troupe de ouistitis** : une seule pour tout le peuple, connue de son joueur seul. Elle commence avec 4 ouistitis. Le joueur les attribue un à un à une exploitation, scierie et village de pêche compris, ou les en retire, depuis le menu de cette exploitation. Les autres sont libres et vont d'eux-mêmes aux chantiers.
- Une exploitation avance avec ses ouistitis : à la vitesse des autres camps avec 2, à la moitié avec 1, au double avec 4, qui est le maximum. Sans ouistiti, elle s'arrête, et ce qui est déjà prêt part quand même au dépôt. Une exploitation neuve ou prise attend les siens : une annonce le dit.
- Les chantiers se partagent les ouistitis libres à parts égales, de tous les villages à la fois, à la même vitesse : 4 libres mènent un chantier au double, ou deux à la vitesse des autres camps. Un chantier qui attend une livraison laisse les siens aux autres. Sans ouistiti libre, tous attendent. Construire un navire ou recruter n'en demande pas.
- **Camp de dressage** : ce que les Indigènes bâtissent sur un gisement de gibier. Il donne 1 ouistiti toutes les 4 minutes, contre 1 nourriture de son village payée au début, sans en occuper aucun. Il dort la nuit, comme une exploitation. Il ne donne pas de fourrures et laisse les animaux. Temps divisé par 3 dans une partie d'essai.
- Sans camp, la troupe ne dépasse pas 4 ouistitis, ceux des dresseurs compris. Chaque niveau de chaque camp en permet 4 de plus : 8 avec un camp de niveau 1, 24 au niveau 5. Il s'améliore au prix d'une exploitation, et les niveaux 4 et 5 demandent 10 puis 20 bonheur. Un camp perdu ne chasse personne, mais la troupe ne grandit plus tant qu'elle dépasse la limite.
- Qui perd un village garde les ouistitis qui y travaillaient : ils redeviennent libres. Un autre camp qui prend un camp de dressage y met des trappeurs.
- La barre du haut montre les ouistitis libres, puis tous. Un adversaire ne sait pas combien travaillent dans une exploitation.
- Leur barre du haut ne montre l'or, les épices et ce qui se fabrique qu'une fois volés.
- La barre du haut le montre par un soleil, pâle pendant un chantier. Au survol : le temps avant le prochain point et ce qui le rallonge.
- Un clan ne cultive pas : son champ est un **camp des cueilleurs**, avec sa treille basse et son carré d'ananas et de courges, et son camp de trappeurs un camp de dressage, avec un portique, un cerceau et un établi. Le premier a le rythme et le prix d'un champ. Chacun est d'un seul tenant, sans ferme ni clôture.
- Sa carrière et sa scierie gardent leur nom : des galeries étayées dans la roche, avec une chèvre qui lève les blocs, et un camp de bûcherons avec sa hutte, sans clôture.
- Leurs exploitations n'ont pas de niveaux ni d'extension : ni réserve, ni moulin, ni scie à eau, ni pépinière. Celles d'un port pris gardent l'effet de ce qu'un autre camp y a bâti. Seuls le village, son entrepôt et le camp de dressage s'améliorent.
- Leurs niveaux 4 et 5 se paient 10 puis 20 bonheur, à la place du rhum et de la toile. Pour le village, le niveau 2 ajoute une palissade sur chaque flanc, le 3 deux huttes, le 4 un étage sur le grand toit, le 5 une couronne de plumes et deux miradors. Pour l'entrepôt : un petit grenier, puis un autre, un étage, enfin des plumes et deux étendards.
- Leurs chantiers sont une hutte qui monte : piquets, charpente, toit de paille, puis murs.
- Sa cabane de pêcheur est un **village de pêche** : deux huttes sur pilotis au bord de l'eau.
- **Guerrier perroquet** : l'unité de combat d'un village, recrutée dès le niveau 1 dans le groupe « Soldats » de son menu, sans bâtiment ni charrette, pour 5 bonheur et 1 nourriture. Un homme seul, à la massue : il frappe comme deux soldats, reçoit la moitié des coups et va 20 % plus vite que les autres soldats : 2,4 unités par seconde en marchant, 6 en courant. Il bat un soldat isolé et perd contre une unité complète. Il ne peut rien contre un navire, garde son arme et n'a pas de renforts.
- Il compte dans la limite de 3 unités. Des guerriers sans autres soldats doivent être 3 pour prendre un port, et y mettent 60 secondes au lieu de 30 ; moins nombreux, la prise ne commence pas et leur fiche le dit.
- **Dresseur de ouistitis** : recruté lui aussi dès le niveau 1, pour 10 bonheur et 2 nourriture. Il emmène deux ouistitis libres de la troupe, et ne se recrute pas sans eux. Il compte dans la limite de 3 unités, ne se bat pas, et ni ne prend ni ne garde un port.
- **Vol** : un clic droit sur un port ennemi y envoie un ouistiti, qui court à 9 unités par seconde, fouille 5 secondes au pied du port, du côté d'où il vient, et rapporte 1 cargaison au dresseur. Le port doit être sur la même terre, à 60 unités au plus du dresseur, qui porte 2 cargaisons au plus.
- Il prend ce que le port a en plus grande quantité, jamais le bois gardé pour la première scierie. Ce port est ensuite à l'abri 60 secondes, de tous les ouistitis. S'il n'a rien à prendre, le ouistiti revient les mains vides.
- À 30 unités d'un village, le butin va à son stock, même plein : chaque cargaison donne 1 bonheur et 25 points. Le dresseur garde son butin en mer, et le perd s'il meurt.
- Des soldats à portée et les canons d'un port tirent sur un ouistiti : touché, il lâche sa cargaison, qui revient au port, et court rejoindre son dresseur sans plus être visé. Un canon le vise avant tout le reste. Un port sans canon ni soldats ne se défend pas.
- Un ouistiti parti voler est perdu si son dresseur embarque ou meurt, ou s'il ne peut plus le rejoindre. Un ouistiti libre de la troupe le remplace, depuis la fiche du dresseur, près d'un village.
- Le propriétaire apprend ce qu'on lui a volé et dans quel port, jamais d'où vient le ouistiti. Il voit le ouistiti courir là où il a la vue.
- **Fête** : un village en donne une depuis son menu, pour 10 bonheur et 1 nourriture. Elle dure 30 secondes (divisées par 3 dans une partie d'essai), puis donne 50 points à son propriétaire. Une à la fois par village ; un village pris pendant sa fête la perd, sans points ni remboursement.
- La fête se voit (feu, ronde, tambours) et s'entend de tous ceux qui voient le village, et d'eux seuls. Le son s'affaiblit quand la vue s'éloigne ou prend de la hauteur.
- Pas encore de spécialité ni de quête.
- Un village ne garde aucune place pour s'agrandir : on bâtit jusqu'à ses huttes. Son entrepôt est un grenier sur pilotis, que le joueur pose où il veut comme ses autres bâtiments. Debout, les routes partent de lui, et une route le relie au village.
- Ses routes sont de simples sentiers de terre, sans bordure ni lanterne. Des ouistitis y portent les ressources sur leur dos, à la place des charrettes : mêmes règles, même allure, même charge. Ce sont aussi des ouistitis qui récoltent, abattent les arbres, bâtissent et apportent les quêtes.
- Pris par un autre camp, un village garde ce grenier. Un chantier naval ou un Fort y est refusé si un bâtiment occupe sa place.
- Son menu n'a pas de groupe « Agrandir » : le niveau du village et l'entrepôt sont dans « Bâtir ».
- **Pirogue à balancier** : le petit navire de tout village, au prix et au temps des autres, 2 bois et 1 nourriture, 45 secondes. 60 points de coque, vitesse 22, 1 cargaison, 1 unité de soldats. On la creuse dans un tronc, sur la grève.
- **Grande pirogue** : leur navire amiral, deux coques à proues de perroquet, une cabine de chaume, quatre pagayeurs et le grand chef debout à la proue, coiffe en éventail et bâton au soleil. 135 points de coque, vitesse 19, 1 cargaison. Coulée, elle devient un radeau comme les autres.
- Une pirogue ne porte jamais de canon et ne change pas de classe : ni onglet d'armes, ni consigne de tir. À chaque niveau, elle choisit entre « Grande cale » et « À contre-vent ». Cela reste vrai pour le camp qui la prend.
- Elle aborde un navire sous 50 % de coque, avec 30 points de chance de moins que les autres : 20 % à niveau égal. Une prise rejoint la flotte, avec ses canons et son type. Des marins indigènes la mènent, avec un chef de bord à la barre ; à bord d'un baleinier pris, la chaloupe aussi. Elle porte leurs voiles écrues à bandes jade et rouge, et leur pavillon au soleil.
- Ses pagayeurs pagaient en route et se reposent à l'arrêt. Voiles renforcées, ancre et voiles repliées agissent comme sur les autres navires, mais ne se voient pas sur elle.
- **Pirogue de pêche** : leur barque de pêche, aux mêmes règles. Le pêcheur hale son filet tant qu'il est à l'eau.
- En attendant leurs modèles, leurs autres bâtiments, leurs routes et leurs gens ont l'allure de ceux des pirates (`FactionLook`).

### Menu d'un port

- Un clic sur un de ses ports ouvre un menu en cercle autour de lui. Un clic ailleurs ou Échap le ferme.
- Ce menu a trois groupes, choisis au centre du cercle : « Bâtir » (navire et bâtiments), « Agrandir » (niveau du port et ses extensions) et « Exploiter » (champ, carrière, plantation, trappeurs, mine). Un port devenu Fort en a un quatrième, « Soldats » : voir « Fort et taverne ». Il s'ouvre sur « Bâtir ».
- Ce qui est bâti se gère sur place : un clic sur un de ses bâtiments ouvre son propre menu en cercle, avec son niveau, son effet, l'amélioration et, s'il est abîmé, la réparation. Un atelier s'y arrête et s'y relance. Ce menu s'ouvre aussi sur un chantier : il dit où en sont les travaux et les ressources qui manquent encore. Un bouton grisé dit pourquoi.
- L'entrepôt et le chantier naval touchent le port : un clic sur eux ouvre leur menu, un clic au milieu du port ouvre celui du port. Un clic sur un bâtiment adverse n'ouvre rien.
- Sur le cercle : le navire à construire, le niveau suivant du port et chaque bâtiment, avec leur prix ou ce qui empêche de les faire. Au centre : le nom de la colonie, le niveau et le stock du port. À côté : ses charrettes de chantier, libres ou occupées, ses travaux et leurs livraisons, ce que fabriquent ses bâtiments et la commande de la métropole.
- Le bouton survolé grandit et passe devant tout le reste, dans tous les menus en cercle.
- Le menu suit le port quand la carte bouge, garde sa taille à tous les zooms et reste entier à l'écran. Il s'efface pendant le choix de la place d'un bâtiment.
- Au-dessus d'un port, seuls son niveau et le temps avant la fin d'un navire s'affichent. Son stock se lit dans le menu et, d'un coup d'œil, aux caisses posées sur le quai.
- La barre du haut tient sur une seule ligne fine : le nom et les onze ressources de la colonie sélectionnée, ou de la première, avec le total du joueur au survol, ses navires et ses ports, les scores de tous, le sien en doré, et le score à atteindre.
- La barre du bas, à gauche, montre les navires et les soldats choisis et laisse voir la carte : au plus 125 pixels de haut sur les 720 de l'écran de référence pour un navire, 80 pour des soldats. Ce que fait le clic droit se lit en passant la souris sur son « ? ».
- Un navire seul y a trois **onglets**. Son nom, sa coque et ses réglages de tir restent visibles dans tous.
  - **Caractéristiques** : classe, niveau, expérience, vitesse, modules et améliorations, avec les choix à faire, la réparation et les baleinières. L'onglet porte un « ! » quand un choix peut se faire tout de suite.
  - **Cale** : chargement, places libres, explorateur et soldats à bord.
  - **Armes** : canons de chaque sorte, boulets et poudre. Près d'un port qui a un chantier naval, on y embarque et on y débarque canons et munitions ; ailleurs, l'onglet dit où aller.
  - L'onglet choisi reste ouvert quand on choisit un autre navire. Un radeau ou un baleinier a les trois aussi, qui disent ce qu'il n'a pas.
  - Choisi en même temps que des soldats, un navire n'a que sa petite fiche, comme dans un groupe : la barre passerait sous la boussole.
  - Seuls ses propres navires se choisissent : un clic sur un navire adverse n'ouvre rien.

### Soldats

- Chaque camp a deux sortes d'unités terrestres. L'ordinaire, de 6 soldats : mousquetaires pour les Français, conquistadors pour les Espagnols, boucaniers pour les pirates. La spéciale : voir « Unités spéciales ». Une unité agit d'un bloc. 3 au maximum par joueur, toutes sortes confondues.
- Un Fort français ou espagnol, ou une taverne pirate, recrute l'unité de son camp contre 2 nourriture et 1 poudre noire, pris dans son port. Elle sort aussitôt, à terre devant ce bâtiment. Un port sans ce bâtiment ne recrute pas : voir « Fort et taverne ».
- Clic gauche sur l'unité : la choisir. Clic droit à terre : elle y marche, à 2 unités par seconde. Double-clic droit : elle y court, à 5 unités par seconde ; de même pour attaquer ou embarquer. Au prochain ordre, elle se remet à marcher. Elle contourne la mer, les falaises, les parois, les ports et les bâtiments, et cherche un autre chemin si un bâtiment s'élève sur le sien. Une autre île est refusée : il faut un navire.
- Clic droit sur un de ses navires à moins de 25 unités d'une plage : l'unité marche jusqu'à cette plage et embarque. Si le navire s'éloigne ou est perdu avant, elle s'arrête. Un navire porte une seule unité, en plus de sa cargaison et de son explorateur.
- Navire choisi, clic droit à terre : il va à la plage la plus proche, à 60 unités au plus de la côte visée, y débarque ses soldats, puis ils marchent jusqu'au point visé si un chemin existe.
- Un navire coulé ou capturé emporte les soldats à bord. Pendant un voyage en Europe, ils restent à bord.
- Un adversaire ne voit des soldats qu'à portée de vue de ses navires et de ses ports. À bord, leur nombre se lit en passant la souris sur le navire. Il ne sait jamais où ils vont.
- Rien n'est écrit au-dessus d'une unité à terre. Une barre dit combien restent debout quand elle est choisie, ou pendant 5 secondes après une perte. Le nombre se lit dans la barre de commande, ou en passant la souris sur l'unité, à soi comme à l'ennemi.
- À terre, une unité voit à 60 unités autour d'elle.
- Chaque unité se reconnaît à sa tenue : casaque bleue à croix blanche et chapeau à plume, morion et cuirasse, manteaux et foulards dépareillés. Une troupe marche au pas et tire ensemble, des boucaniers non.
- Un soldat perdu tombe sur place ; son corps reste trois quarts de minute, même si son unité est détruite, puis disparaît. C'est un décor.
- Les soldats d'un joueur absent s'arrêtent, mais se défendent.

### Fort et taverne

Le **Fort** n'est pas un bâtiment de plus : c'est le port qui se transforme, au même endroit. Il garde son quai, son entrepôt et son chantier naval, bâtis avant ou après, et s'entoure de murs et de canons. Les Français et les Espagnols y recrutent. Les pirates recrutent à la **taverne**, un bâtiment à poser ; leur Fort n'a que ses canons. Un de chaque par port au plus, cinq niveaux.

| Bâtiment | Camp | Coût | Fonction aux niveaux 1 à 5 |
| --- | --- | --- | --- |
| Fort | Tous | 3 bois, 3 pierres | 1, 2, 3, 4 et 5 canons de plus, qui s'ajoutent à ceux de la tour |
| Fort | Français | | Une recrue commence avec 2, 3, 4, 5 et 6 points d'expérience |
| Fort | Espagnols | | Les renforts arrivent 2, 2,5, 3, 3,5 et 4 fois plus vite |
| Taverne | Pirates | 3 bois, 2 pierres | Un abordage offre la prochaine recrue ; on peut en garder 1, 2, 3, 4 et 5 d'avance. Un navire réparé dans ce port gagne 4, 8, 12, 16 et 20 points de chance à l'abordage, jusqu'à sa prochaine prise |

- Les murs du Fort sont une étoile à quatre bastions, collée au rempart du port, entre ses deux ailes, d'où il tire. Murs de pierre et toits d'ardoise chez les Français, murs blancs et tuiles chez les Espagnols, pieux, plateformes et toits de paille chez les pirates. Chaque niveau montre un canon de plus : le niveau 2 ajoute la poudrière, le niveau 3 des guérites vers la mer, le niveau 4 une haute tour, le niveau 5 un belvédère et des guérites vers les terres.
- Les murs de l'étoile sont plus hauts que ceux du port, et sa cour est surélevée. Ses canons tirent du parapet et leurs boulets passent au-dessus des toits du port. La portée et les dégâts ne changent pas.
- Autour de cette étoile, une enceinte ferme tout le port côté terres. Elle suit le bord de l'entrepôt et du chantier naval, bâtis ou en travaux, et longe les flancs du port quand ils manquent. Le quai reste ouvert sur la mer. Une porte s'ouvre dans l'enceinte devant chaque grande porte d'une aile. Ses murs montent à mi-hauteur pendant les travaux du Fort. Bannières au niveau 2, toits des tours au niveau 3, toit des portes au niveau 4, fanions au niveau 5. C'est un décor : elle n'arrête ni les tirs ni les soldats.
- La taverne : salle de pierre, étage à galerie, table où l'on s'engage et cour aux lanternes. Le niveau 2 ajoute un terrain d'exercice, le niveau 3 une armurerie, le niveau 4 une tour de guet et le niveau 5 une porte fortifiée.
- Recruter, changer d'arme et recevoir des renforts se font là où l'on recrute.
- Le port et son Fort n'ont qu'un menu : un clic sur l'un ou l'autre l'ouvre, et son groupe « Soldats » apparaît avec le Fort. Un clic sur la taverne ouvre le sien, en cercle lui aussi. Les deux montrent l'unité à recruter, les armes et les renforts, avec la raison du refus et, sauf pour une arme, le prix. Armes et renforts valent pour toutes les unités à portée. On y améliore et on y répare aussi le bâtiment ; on le bâtit dans le menu du port.
- Dans un port pris, le Fort reste et sert les unités du nouveau camp, avec la fonction de ce camp. Un camp recrute seulement dans son propre bâtiment : un pirate qui prend un Fort garde ses canons et doit bâtir une taverne, un Français ou un Espagnol qui prend une taverne doit bâtir un Fort. Le menu du bâtiment pris le dit.
- Détruit, le Fort perd ses murs, ses canons et sa fonction : il redevient le port d'avant, avec ses ailes, et on peut le rebâtir. Sans lieu de recrutement, plus de recrues ni de renforts. Un soldat déjà payé arrive dès que l'unité en retrouve un.
- Taverne : l'abordage d'un navire de secours ne compte pas. La recrue gratuite se prend dans n'importe quelle taverne du joueur, et seul lui la voit.
- Taverne : l'équipage est reposé quand la coque est de nouveau entière, réparation payante ou non. Seul le propriétaire le voit, sur la fiche du navire. Un navire pris perd ce repos.

### Combat terrestre

Valeurs d'un mousquet au niveau 1 ; les autres armes sont décrites plus bas.

| Réglage | Valeur |
| --- | --- |
| Portée | 22 |
| Une salve | toutes les 4 secondes |
| Effet par soldat et par salve | 0,2 soldat à terre, ou 1 point de coque ; une charrette fuit au premier coup |
| Renforts | 1 nourriture et 6 secondes par soldat |

- À l'arrêt, une unité tire seule sur l'ennemi le plus proche : d'abord les soldats, puis les charrettes et les navires. **En marche, elle ne tire pas** : battre en retraite sauve les survivants, mais sous le feu.
- Clic droit sur un ennemi : l'unité s'approche jusqu'à portée, s'arrête, tire sur lui et le suit s'il bouge. Elle abandonne s'il sort de vue ou s'il n'y a pas de chemin. Concentrer les tirs de deux unités fait gagner un combat égal.
- Une unité perd ses soldats un par un et tire moins fort à mesure. Toutes les salves d'un même instant partent ensemble : deux unités peuvent s'anéantir.
- Une montagne, une falaise, un port ou un bâtiment arrête les tirs ; les arbres, non.
- Des soldats peuvent viser et couler un navire à portée du rivage, sauf un navire de secours protégé ou un navire que leur camp aborde. Un navire ne tire pas sur des soldats.
- Une charrette touchée rentre en hâte, à 6 unités par seconde : voir « Routes et charrettes ».
- Renforts : le bouton du panneau envoie l'unité à son lieu de recrutement le plus proche. À moins de 30 unités de lui, elle retrouve ses soldats un par un, payés au fur et à mesure, sauf pendant qu'elle tire. Un autre ordre l'arrête.
- Un joueur attaqué hors de son écran est prévenu : une annonce, un cercle rouge sur la minimap, et Espace pour y aller. Au plus une alerte toutes les 20 secondes au même endroit. Elle dit où il est touché, pas d'où l'on tire.

### Armes et niveaux des soldats

| Arme | Camp | Portée | Une attaque toutes les | Effet sur des soldats | Bâtiments et navires | Marche |
| --- | --- | --- | --- | --- | --- | --- |
| Mousquet | Français | 22 | 4 s | 0,2 | 1 et 1 | 5 |
| Grenades | Français | 12 | 5 s | 0,15 | 3,75 et 2 | 5 |
| Arquebuse | Espagnols | 20 | 5 s | 0,28 | 1 et 1 | 5 |
| Épée | Espagnols | 5 | 2 s | 0,2 | 0,5 et rien | 6 |
| Long fusil | Pirates | 27,5 | 5 s | 0,2 | 1 et 1 | 5 |
| Sabre | Pirates | 5 | 2 s | 0,18 | 0,5 et rien | 6,5 |

- Les effets sont ceux d'un seul soldat, à chaque attaque. Une unité recrutée porte la première arme de son camp.
- Changer d'arme : un bouton du panneau, du menu du port devenu Fort ou de celui de la taverne, à moins de 30 unités de là où l'on recrute. C'est gratuit, autant de fois qu'on veut. L'unité attend ensuite le temps d'une attaque : changer ne fait pas tirer plus vite.
- Une lame ne touche qu'au contact. À l'arrêt, une unité qui en porte une n'attaque que ce qui passe à côté d'elle : pour charger, il faut lui désigner une cible. Elle n'atteint pas un navire.
- Des tireurs atteints par une épée, un sabre, une pique ou une massue (à moins de 5,5 unités) doivent se battre au corps à corps contre cette unité : à la baïonnette pour les Français et les Anglais, à coups de crosse pour les autres. Leurs coups sont deux fois plus fréquents et deux fois plus faibles que leurs tirs ; des canonniers frappent quatre fois moins fort. Ils peuvent encore battre en retraite sur ordre, et reprennent leur arme une fois l'ennemi mort ou parti.
- Le sol garde la trace de la bataille. Un boulet qui tombe à terre, d'un canon de campagne ou d'un port, y laisse un léger creux et rejette la terre autour, surtout dans le sens du tir. Les suivants creusent le même trou, jusqu'à 1,5 unité ; ses bords trop raides s'éboulent et il s'élargit. Les arbres à moins de 2,2 unités sont brisés et ne repoussent pas.
- **Tranchée** : une unité creuse sur place en 10 secondes, face à l'ennemi le plus proche avec le bouton, ou face au pointeur avec la touche T. La terre s'entasse devant. Deux unités voisines qui creusent en même temps font une seule ligne. Les hommes s'y alignent, accroupis, et se relèvent pour tirer. Elle ne tire pas pendant ce temps ; un autre ordre ou un ennemi au corps à corps l'arrête, et le sol reste comme il est. Un dresseur de ouistitis ne creuse pas.
- Un creux de 0,6 unité ou plus, tranchée ou trou de boulet, couvre qui s'y tient, ennemi compris : seuls 40 % des balles et des boulets touchent. Moins profond, il protège en proportion. Il n'arrête ni les grenades, ni une lame. On y marche à 60 % de sa vitesse.
- **Pilonnage** : Ctrl et un clic droit à terre font tirer les navires choisis sur ce point. Ils s'en approchent, présentent un flanc, puis tirent à chaque recharge jusqu'à un autre ordre ou la fin des munitions. « Cessez le feu » les retient, et « À mon commandement » attend chaque « Feu ! ». Un navire à l'ancre la garde si un flanc porte déjà le point, sinon il la lève pour tourner. Une montagne arrête le tir, et la portée est celle de leurs canons.
- Chaque canon du flanc tire un boulet, qui tombe au hasard à 2,5 unités du point visé de tout près, et jusqu'à 6 à bout de portée. Il creuse, brise les arbres et abat un peu plus d'un soldat en moyenne dans chaque unité à découvert à 2,2 unités de l'impact, **amis compris**. Il n'abîme pas les bâtiments.
- Rien ne se creuse au bord de l'eau, ni sous un bâtiment ou une route. Le sol ne se rebouche pas seul ; bâtir dessus le remet à plat.
- Un joueur ne connaît le sol remué et les arbres brisés que là où il a vu la place, sur le moment ou plus tard.
- Une unité gagne 1 point d'expérience par soldat abattu, 2 par bâtiment détruit ou navire coulé de sa main. Une charrette n'en rapporte pas. Niveau 2 à 4 points, niveau 3 à 10 points : 15 % de force en plus à chaque niveau.
- Elle garde son niveau en changeant d'arme, en recevant des renforts et en mer. Il disparaît avec elle.
- Tous voient l'arme et le niveau d'une unité ; son propriétaire voit aussi son expérience.

### Unités spéciales

Au niveau 2, un Fort français ou espagnol et une taverne pirate recrutent aussi l'unité spéciale de leur camp.

| Unité | Camp | Hommes | Prix | Rôle |
| --- | --- | --- | --- | --- |
| Canonniers | Français | 4 et un petit canon | 2 nourriture, 2 pierres, 1 poudre noire | Portée 35, un coup toutes les 8 s : 40 points sur un bâtiment, 32 sur un navire. Marchent à 3 ; à moins de 12, le canon ne touche presque plus |
| Piquiers | Espagnols | 6 | 2 nourriture, 1 bois, 1 pierre | Au contact, deux fois plus forts contre épées et sabres. Reçoivent 20 % de coups en moins, marchent à 3,5 |
| Artificiers | Pirates | 4 | 2 nourriture, 1 bois, 1 poudre noire | Posent un baril contre un bâtiment. Marchent à 7, faibles au combat |

- Une unité spéciale garde son arme. Elle gagne de l'expérience, reçoit des renforts, embarque et prend un port comme les autres.
- Baril : posé contre le mur, il explose après 3 secondes et fait 45 points de dégâts au bâtiment. Il en faut deux pour un bâtiment de niveau 1. L'unité en pose un toutes les 12 secondes.
- Tous ceux qui voient l'endroit voient le baril et ses secondes. Le défenseur est prévenu dès qu'il est posé. Un de ses groupes de soldats qui arrive à moins de 5 unités éteint la mèche.
- Dans des combats simulés à un contre un, les piquiers battent les lames et perdent contre les fusils ; les canonniers battent les fusils et perdent contre tout ce qui les atteint ; les artificiers battent les canonniers et perdent contre presque tous les autres.
- La recrue gratuite d'une taverne est toujours une unité ordinaire.
- Chacune a ses propres modèles. Canonniers : gilet bleu, tablier de cuir, bonnet et écouvillon autour d'un canon de campagne, sous les ordres d'un officier. Piquiers : cuirasse et casque d'acier, longues piques à flamme. Artificiers : baril sur le dos, torche à la main.
- Le canon roule avec ses servants, recule et fume à chaque tir. Les piquiers baissent leurs piques et poussent. En tempête, tous se courbent et tiennent leur coiffure, comme les autres soldats.
- Déserteurs : avec cette compétence, un pirate reçoit toutes les 6 minutes une unité de canonniers français ou de piquiers espagnols, tirée au sort. Elle arrive gratuitement dans son premier port, au niveau 2, et garde sa tenue et son arme. Si l'armée est au complet, elle attend qu'une place se libère. La première arrive 6 minutes après l'achat.

### Attaque des ports

| Réglage | Valeur |
| --- | --- |
| Solidité d'un bâtiment | 60, et 30 de plus par niveau |
| Dégâts d'un soldat au mousquet | 1 par salve |
| Réparation | 1 bois pour 30 points, 2 points par seconde |
| Prise d'un port | 30 secondes, à moins de 25 unités |
| Défenseurs | des soldats à moins de 35 unités du port |
| Boulet d'un port ou d'une tour | 0,3 soldat |

- Clic droit sur un bâtiment ennemi : les soldats l'abîment, puis le détruisent. Ils n'y tirent jamais sans ordre : un port pris debout vaut mieux que des ruines.
- Un bâtiment abîmé garde son effet. Détruit, il le perd et sa place redevient libre. Les travaux en cours y sont perdus, avec ce qui était déjà livré ; le port garde le reste du prix.
- Un port répare ses bâtiments, comme un chantier : voir « Chantiers ». Le prix, affiché, se paie au départ, et la solidité revient à mesure du travail. Le bouton remplace celui de l'amélioration tant que le bâtiment est abîmé.
- Les canons du port et de ses tours tirent sur les soldats à portée, sauf derrière une montagne.
- Des soldats à côté d'un port ennemi le prennent en 30 secondes. Des soldats d'un autre camp tout proches arrêtent le compte ; si les assaillants partent ou tombent, il repart de zéro.
- Le propriétaire est prévenu dès la première seconde, où qu'il regarde. Lui et l'assaillant lisent le temps restant au-dessus du port.
- Le port pris change de camp pour tous, avec son niveau, son stock, ses bâtiments et ses exploitations. Les chantiers en cours sont perdus. Un navire en construction est annulé et remboursé aux ports qui l'ont payé.
- Un bâtiment unique pris garde son effet et s'améliore, même si son nouveau camp ne sait pas en construire.
- Prendre un port ne rapporte aucun point. Un joueur à sa limite de ports ne peut pas en prendre : il est prévenu à l'arrivée.
- Une prise en cours et les dégâts ne parviennent pas aux joueurs qui ne voient pas le port : ils trahiraient des soldats cachés.

### Forêt

- Chaque arbre de la carte peut tomber, chez tous les joueurs au même moment, puis il repousse. Un arbre brisé par un boulet fait exception. Personne ne l'abat à la main : une scierie coupe ceux qui l'entourent, et un chantier dégage sa place, sans donner de bois.
- Les rochers, les buissons et l'herbe ne donnent rien.

### Repousse et gibier

- Un arbre repousse au même endroit 8 minutes après sa coupe, au même moment pour tous : on voit une pousse, un jeune arbre, puis l'arbre, à intervalles égaux. Une pépinière accélère cette repousse autour de sa scierie. Seul l'arbre entier se récolte et empêche de bâtir.
- Rien ne repousse à moins de 12 unités d'un port, d'un bâtiment, d'un chantier ou d'une exploitation : une pousse déjà là disparaît. Si le bâtiment est détruit, la forêt reprend sa place.
- Un arbre attend que les soldats posés à sa place soient partis.
- Une forêt rasée d'un coup repousse par morceaux, 150 arbres par seconde au plus.
- Un gisement de gibier a 6 animaux. Chaque cargaison de fourrures en prend un, quand elle est prête. Il revient après 5 minutes. S'il n'en reste plus, les trappeurs attendent.
- Le nombre d'animaux affichés est ce qui reste à prendre. Un joueur le connaît autour de ses ports et là où il voit ; ailleurs, il garde ce qu'il a vu en dernier.
- Dans une partie d'essai, ces durées sont divisées par 3, et le terrain dégagé au départ autour des ports le reste.

### Chantiers

- Un bâtiment, une exploitation, une extension, une amélioration et une réparation sont des chantiers. Le prix se paie à la commande, sauf à crédit (voir « Négociants »), puis des charrettes le portent à l'ouvrage par la route, une ressource par voyage. La route se trace dès la commande.
- L'ouvrage avance avec ce qui est arrivé : la moitié du prix permet la moitié du travail. Sans livraison, les ouvriers attendent.
- Un port a 2, 3, 4, 5 et 6 charrettes de chantier aux niveaux 1 à 5. Deux charrettes partent à 1,5 seconde d'intervalle au moins. Plusieurs chantiers se les partagent : la suivante va à celui que le moins de charrettes servent. Le nombre de chantiers n'a pas de limite.
- Ces charrettes sont celles des routes : même vitesse, 2 unités par seconde, et elles fuient de même sous le feu, avec leur chargement. Le chantier attend alors leur retour.
- Les travaux du port lui-même n'ont pas de trajet : le dépôt est sur place.
- Les arbres à la place d'un bâtiment tombent dès la commande, sans donner de bois. Autour d'un Fort, ils tombent jusqu'à 12 unités de son milieu. Aucun arbre ne pousse là où il le cacherait à l'écran.
- Si aucune charrette ne peut aller du port à la place choisie, elle est refusée. Un gisement ou une aile du port, dont la place est imposée, se bâtit quand même : ses ressources arrivent alors sans charrette.
- Un bâtiment monte en quatre étapes visibles : fondations, charpente, murs, toit. L'extension d'une exploitation aussi, à sa place, au premier niveau : la clôture du domaine s'agrandit dès le début, les ailes d'un moulin et la roue d'une scie à eau se posent à la fin, et une pépinière se borde, se remplit de terre, puis se plante.
- Ce qu'on améliore garde son modèle jusqu'à la fin des travaux. Ses matériaux arrivent d'abord, puis des échafaudages l'entourent dès le quart de l'ouvrage : autour des bâtiments, de la tour du port, des maisons d'exploitation et de leurs extensions. Une pépinière n'a que ses matériaux.
- Les ouvriers d'un chantier ne sont pas des unités du joueur : personne ne les commande ni ne les vise. À portée de vue, un adversaire voit le chantier et ses charrettes, sans savoir ce qu'il attend.

### Bâtiments

- Un port construit un exemplaire de chaque bâtiment, sauf la scierie, en 1 min 30 de travail (45 secondes pour une exploitation) : voir « Chantiers ».
- Le joueur choisit la place : dans la zone du port, sur la terre ferme et à peu près plate, sans autre bâtiment, là où une charrette peut aller. Cette zone est un cercle de 85 unités de rayon, tourné vers les terres : elle va à 130 unités du port vers l'intérieur de l'île, à 70 environ le long de la côte. Pendant qu'il choisit, un cercle posé sur le relief montre cette limite.
- Pendant ce choix, la molette tourne le bâtiment de 15 degrés par cran, au lieu de zoomer. Au départ, sa façade fait face au joueur, là où vivent ses figurants. L'angle choisi vaut pour le chantier, le bâtiment et ses niveaux, et tous les joueurs voient le même. Un chantier naval ne tourne pas : sa cale reste face à l'eau. Une cabane de pêcheur non plus : elle regarde le large.

| Bâtiment | Coût | Effet, dès la fin du chantier |
| --- | --- | --- |
| Tour | 2 pierres, 2 or | Un canon, qui tire depuis la Tour en même temps que ceux du port |
| Distillerie | 2 bois, 1 pierre | Fabrique du rhum |
| Atelier de toile | 3 bois, 1 pierre | Fabrique de la toile |
| Poudrière | 1 bois, 3 pierres | Fabrique de la poudre noire |
| Comptoir commercial, Français et Espagnols | 3 bois, 2 pierres | Reçoit les commandes de la métropole : voir « Comptoir commercial » |
| Phare, Français et Espagnols | 3 bois, 4 pierres | Voit très loin : voir « Phares » |

- Le prix se paie à la commande, comme pour un navire. Les pirates ne paient ni l'or ni les fourrures. Un chantier ne s'annule pas.
- Tous voient les bâtiments terminés.
- Un chantier passe par quatre stades, un par quart du travail : fondations, charpente, murs, toit. C'est visuel : la durée ne change pas.

### Extensions du port

- L'entrepôt, le chantier naval et le Fort ne se posent pas en ville : ils agrandissent le port. On les commande dans le groupe « Agrandir » de son menu, sans choisir de place. On améliore et on répare ensuite les deux premiers en cliquant dessus, et le Fort dans le menu du port.
- Le reste suit les règles des bâtiments : 1 min 30 de travail, une solidité et cinq niveaux, et un port pris les garde.

| Extension | Coût | Ce qui s'ajoute au port | Effet, dès la fin du chantier |
| --- | --- | --- | --- |
| Entrepôt | 2 bois, 1 fourrure | Trois magasins, une grue et la porte de la ville | 2 places de plus pour chaque ressource |
| Chantier naval | 3 bois, 1 pierre | Une cale en partie dans l'eau, une halle et un parc à bois | Un navire se construit en 30 s au lieu de 45 s |
| Fort | 3 bois, 3 pierres | Le port entier devient un Fort : des murs et une cour, collés à son rempart | Un canon de plus, et les soldats des Français et des Espagnols : voir « Fort et taverne » |

- Le port s'étend lui-même : l'entrepôt et le chantier naval sont deux ailes qui prolongent son quai d'un côté, en suivant la forme de la côte. Au bord de l'eau, le quai porte les magasins ou la cale ; derrière lui, une rue puis un deuxième rang de bâtiments vers les terres. Un port neuf n'a aucune aile, et elles grandissent avec les travaux puis avec chaque niveau.
- La cale du chantier naval est abritée par une grande halle, avec ses murs, son toit et la porte de son atelier. L'avant d'une coque sort de sa grande arche, face à la mer ; le navire du joueur se construit devant, sur la rampe, toujours visible. Le niveau 3 ajoute une machine à mâter, le niveau 5 une forge et un lanterneau.
- Le sol d'une aile est d'un seul tenant, du bord de l'eau au fond des cours, avec une bordure nette et sans pointe. Ses dalles, ou ses planches chez les pirates, ont partout la taille et le sens de celles du port. Les pavés sont petits, de toutes formes et de toutes tailles, posés sans rangs : une image couvre 1,3 mètre des maquettes. Un rang de pierres plates borde le pied des murs, sauf chez les pirates.
- Deux ports ne se ressemblent pas. Le côté de chaque aile, l'ordre de ses bâtiments, leur écart et la placette au bord de l'eau se déduisent de la place du port : les mêmes chez tous les joueurs, à chaque partie. Le chantier naval prend toujours une place d'où un navire part vers le large, et un navire se construit sur sa rampe dès le début de ses travaux.
- Rien ne pousse et on ne peut rien bâtir où une aile viendra, ni là où viendront les murs du Fort, à 11 unités du port, et jusqu'à 14,5 si ses ailes manquent de place. Cette place gardée suit le tour complet de l'enceinte du Fort, tours comprises, comme si tout était déjà bâti (`PortPlan.reserve`). Elle ne se voit pas. La clôture d'une exploitation ou d'une scierie n'y entre pas non plus.
- Dès la fondation, les routes contournent la place gardée du port : agrandir le port ne coupe aucune route. Tant que l'entrepôt et le Fort manquent, elles partent de la porte du port et sortent de cette place au plus court. Une route ne la traverse que s'il n'y a pas d'autre passage.
- De même, une clôture n'empiète pas sur une route : dès qu'un domaine s'agrandit, les routes en font le tour et n'y entrent que pour finir à sa porte, au plus court. S'il n'y a pas d'autre passage, la clôture s'interrompt le long de la route.
- Les routes et les soldats contournent les ailes et les murs du Fort. On entre dans une aile par la grande porte, côté terres, ou par les marches au bout du quai.
- Un Fort ferme la porte du rempart : sans entrepôt, les routes partent de la sienne, vers les terres, dès le début de ses travaux. Les ressources de ses travaux et de ses recrues sont alors déjà sur place, sans charrette.
- Ajouter une aile demande une ligne dans `PortExtension.ALL`, ses bâtiments et ses plans dans `PortWing`, et leurs modèles dans `tools/models/port_wings.js`.

### Architecture et bâtiments uniques

- Chaque camp a ses propres modèles pour tous les bâtiments, chantiers compris, et ses images dans le menu. Français : pierre claire, ardoise grise aux teintes naturelles et volets bleus, avec des ardoises posées rang par rang, des bossages au rez-de-chaussée, des corniches et des lucarnes à fronton. Espagnols : crépi blanc, tuiles et coupoles, avec des tuiles posées une à une, des chaînes d'angle ocre, des grilles de fer forgé et des balcons de bois. Pirates : bois de récupération, chaume, voiles et vieilles coques, avec des bardeaux et des bottes de chaume de travers, des planches dépareillées tenues par des cordages, des filets aux murs et des toits de vieille voile rapiécée. Une même coque attend sur la cale de tous les chantiers navals, l'outillage change.
- Les cheminées ont leur allure par camp : pierre de taille et mitrons de terre cuite chez les Français, souche blanchie sous un petit toit de tuiles chez les Espagnols, pierres sèches et tonneau défoncé chez les Pirates. Chacune dépasse son toit, et la fumée ne sort que du haut d'un conduit ou d'un feu à ciel ouvert.
- Aucun bâtiment n'a de socle : il est posé au sol, et sa porte s'ouvre de plain-pied sur la route. Les détails des niveaux 2 à 5 se placent sur les côtés, au-dessus ou à l'arrière, jamais devant la porte.
- Sur une pente, le terrain s'aplatit en douceur sous chaque bâtiment et chaque chantier, sur 3,4 unités, puis rejoint le relief à 6,5 unités. Il reprend sa forme si le bâtiment disparaît. C'est un dessin : les règles gardent la hauteur d'origine.
- Chaque camp est seul à pouvoir construire certains bâtiments, un de chaque par port, aux mêmes conditions que les autres, l'arsenal royal et la maison des fourrures demandant aussi leur compétence : deux pour les Français et les Espagnols, un pour les Pirates, qui recrutent à leur taverne. Pris avec un port, un bâtiment unique garde son effet et sert son nouveau propriétaire.

| Bâtiment unique | Camp | Coût | Effet aux niveaux 1 à 5 |
| --- | --- | --- | --- |
| Maison des fourrures | Français | 3 bois, 2 pierres | Chaque fourrure exportée rapporte 20, 30, 40, 50 et 60 points de plus |
| Arsenal royal | Français | 3 bois, 3 pierres | Un navire y change un module déjà posé ; tout module y coûte 1, 2, 3, 4 et 5 ressources de moins |
| Mission | Espagnols | 2 bois, 3 pierres | La mine d'or de ce port produit 25, 40, 55, 70 et 85 % plus vite |
| Hôtel des monnaies | Espagnols | 3 pierres, 2 or | 1 or remplace 2, 3, 4, 5 et 6 ressources manquantes dans un prix |
| Phare des naufrageurs | Pirates | 2 bois, 3 pierres | Un phare, et les navires ennemis à moins de 120, 160, 200, 240 et 280 unités sont 20 % plus lents |

- Maison des fourrures : la meilleure du joueur compte, d'où que vienne la fourrure. Deux maisons ne s'ajoutent pas.
- Mission : son effet s'ajoute à celui de la maison de la mine.
- Arsenal royal : il sert les navires à moins de 55 unités de son port. Le nouveau module prend la place de l'autre choix du même niveau, qui est perdu sans remboursement. La réduction porte sur la ressource la plus demandée et laisse toujours 1 ressource à payer. Une grande cale trop pleine se décharge d'abord, et perdre une coque doublée ne coule jamais le navire.
- Hôtel des monnaies : il sert son port, et lui seul. Le stock paie d'abord ; l'or ne complète que ce qui manque, arrondi à l'or supérieur, et seulement s'il suffit. Le menu affiche ce qui sera vraiment payé. Il vaut pour tous les prix, réparations et renforts compris, mais pas pour une recette d'atelier ni pour une commande de la métropole, qui veut les marchandises elles-mêmes. Un remboursement rend l'or versé.
- Phare des naufrageurs : c'est le phare des pirates, avec la même portée et la même règle de l'huile. Il ralentit les navires même éteint. Deux phares ne ralentissent pas davantage. Le cercle où il ralentit se voit avec celui des canons du port, et la fiche d'un navire ralenti le dit.

### Phares

- **Phare** : un par port, au bord de l'eau, jusqu'à 80 unités du port, même sur un sol un peu raide. Il voit à 400 unités, et 60 de plus par niveau. Pris avec son port, il sert son nouveau propriétaire, et le port ne peut pas en avoir un second.
- Il brûle 1 huile de baleine par nuit, prise au crépuscule dans le stock de son port. De jour, il n'en faut pas.
- Son propriétaire l'allume et l'éteint dans le menu du phare, ouvert par un clic dessus. Un phare neuf est allumé. Éteint, de jour comme de nuit, il ne voit plus rien et ne brûle pas d'huile. Rallumé en pleine nuit, il prend 1 huile, sauf s'il a déjà payé cette nuit.
- Sans huile, il s'éteint et son propriétaire est prévenu : il ne voit plus rien. S'il arrive de l'huile pendant la nuit, il la prend et se rallume.
- Un port pirate qui a un phare garde 3 huiles et revend le reste.
- Aspect : tour ronde de pierre blanche sous un toit d'ardoise pour les Français, tour carrée à crépi blanc et beffroi à coupole pour les Espagnols, celui des naufrageurs pour les pirates. La nuit, un faisceau tourne autour des deux premiers. Le feu n'éclaire que le sommet : le pied de la tour reste dans la nuit. Un phare éteint n'a ni flamme, ni halo, ni faisceau.
- La nuit, une lumière allumée se voit de partout, sur la mer et sur la petite carte, même là où l'on n'est jamais allé.

### Comptoir commercial

- Les Français et les Espagnols peuvent en bâtir un par port. Il propose une commande de la métropole à la fois : 2 à 4 cargaisons d'une ressource que ce port peut réunir à lui seul, jamais de l'or : ce qu'il produit ou peut exploiter, dans la limite de son stock, ou ce qu'il a déjà. Deux colonies avec comptoir ont chacune leur commande.
- Une commande qui attend une réponse laisse un petit parchemin en haut à droite, sous les quêtes : il nomme la colonie et dit l'échange. Un clic y mène la caméra et ouvre le menu du port. Il part avec la réponse.
- Accepter met ces cargaisons de côté aussitôt, prises dans le port du comptoir. Refuser amène une autre commande après 60 secondes, d'une autre ressource si possible.
- Un navire marchand part alors du bord Europe, à la hauteur du port, avec de l'or : autant de cargaisons que la commande, et 1 de plus par niveau du comptoir.
- À quai, il laisse l'or dans le stock du port, même au-delà de la limite, charge en 12 secondes et repart. Il disparaît au bord Europe. La commande rapporte ses points quand il quitte le quai chargé, même s'il est coulé ensuite ; coulé à quai, il n'en rapporte aucun. L'or, exporté ensuite, en rapporte aussi. La suivante arrive 60 secondes après.
- Personne ne lui donne d'ordre. Il ne compte pas dans la flotte, ne remplace pas un navire de secours et voyage même si son joueur est absent. Il a la coque et les canons d'un galion et se défend seul.
- Les adversaires le voient à portée de vue seulement, avec ce qu'il porte. Ils ne savent rien de la commande.
- Il s'attaque et s'aborde comme un autre navire : 50 points, et 50 par cargaison à bord. C'est ainsi que les pirates profitent de ce commerce.

| Ce qui arrive | Avant le port | Après le port |
| --- | --- | --- |
| Coulé ou abordé | L'or est perdu, la commande est remboursée | Seul le chargement est perdu |
| Port pris ou comptoir détruit | Il fait demi-tour avec son or, la commande est remboursée | Rien ne change : il repart |

- Un remboursement va au port du comptoir, le seul à avoir payé.
- Un comptoir pris par les pirates reste fermé.

### Navire de commerce

- Demande la compétence du même nom, mais pas de comptoir commercial. Quand le stock d'un port est plein d'une ressource que l'Europe achète, un navire marchand part du bord Europe pour ce port. Le joueur n'a rien à faire.
- Il charge en 12 secondes jusqu'à 2 cargaisons de ce qui est plein, et repart. Il ne touche pas au reste : le joueur garde de quoi bâtir. Si plus rien n'est plein à son arrivée, il repart à vide.
- Chaque cargaison rapporte autant qu'un export, et 10 points de plus, quand il quitte le quai chargé. Elle compte pour une quête d'export.
- Il n'y en a qu'un à la fois par colonie. Le suivant part au plus tôt 120 secondes après la disparition du précédent, 40 dans une partie d'essai.
- Pour le reste, c'est un navire marchand comme un autre : il s'attaque, s'aborde et ne reçoit aucun ordre. Coulé ou abordé, il perd seulement ce qu'il porte. Si son port est pris, il fait demi-tour. Les adversaires voient un navire marchand, sans apprendre d'où il vient.

### Comptoir pirate

- Un par port, 3 bois et 2 pierres. Il faut la compétence du même nom : sans elle, le menu ne le montre pas. Pris par un joueur qui ne l'a pas, il ne sert à rien.
- Un contrebandier vient d'Europe toutes les 5 minutes, si le port a de quoi lui vendre : épices, fourrures ou rhum. Un seul à la fois par colonie. Le joueur n'a rien à faire.
- Il achète 2 cargaisons du port et laisse 1, 2, 3, 4 ou 5 or pour chacune, selon le niveau du comptoir, même au-delà de la limite du stock. Chacune rapporte aussi 25 points quand il quitte le quai chargé. S'il en trouve moins, il paie seulement celles-là ; s'il n'en trouve aucune, il repart avec son or.
- Les épices, fourrures et rhum pris à l'abordage vont au stock de ce port, s'il a de la place. Ils rapportent toujours leurs points d'abordage.
- Pour le reste, c'est un navire marchand comme un autre : il s'attaque, s'aborde et ne reçoit aucun ordre. Il porte de l'or à l'aller et des marchandises au retour. Si le port est pris ou le comptoir détruit, il fait demi-tour. Les adversaires voient un navire marchand, sans apprendre d'où il vient.

### Routes et charrettes

- Une route se trace seule entre l'entrepôt, ou le port s'il n'y en a pas, et chaque bâtiment et chaque exploitation. Elle va de porte à porte : elle part de la façade du dépôt, ou de la porte dans le rempart ou la palissade du port, et arrive de face devant celle du bâtiment, même tourné. Au chantier naval, on entre par la terre ; à la carrière et à la mine, du côté opposé à la roche. Un champ, une plantation et un camp de trappeurs ont une clôture et tournent son ouverture vers la ville : la route s'arrête juste devant, sans toucher ni traverser la clôture. Si rien ne mène à cette porte, la route va à la plus proche des trois autres côtés. Elle contourne la mer, les pentes, le port, les autres bâtiments et les exploitations, et préfère le plat aux arbres et aux gisements. Elle se refait quand la ville change. Tous la voient, comme les bâtiments.
- Une route qui va du même côté qu'une autre la suit, puis s'en détache à un croisement : la ville n'a qu'un réseau, sans routes côte à côte. Suivre une autre route ne rallonge pas le chemin de plus de 70 %.
- Chaque camp a son revêtement : pavés et bordure de pierre pour les Français, dalles claires et galets pour les Espagnols, terre battue et planches en travers pour les Pirates. Une petite place termine la route devant chaque bâtiment desservi. La chaussée va jusqu'au seuil et reste ouverte : ni bordure, ni galet, ni planche, ni borne, ni lanterne devant une entrée. Bornes, touffes d'herbe et lanternes, allumées la nuit, sont un décor sans effet. Un port pris est repavé à la façon du nouveau camp.
- Des porteurs apportent, avec une charrette tirée par une mule, à chaque bâtiment qui en consomme (chantier naval, distillerie, atelier de toile, poudrière, Fort, taverne), à 2 unités par seconde, les ressources d'une recette, d'un navire ou d'une recrue. Le travail commence quand elles sont arrivées : un bâtiment proche de l'entrepôt tourne plus vite. Ils reviennent les mains vides, puis repartent.
- Une charrette porte les couleurs et le blason de son camp. Ses roues, sa mule et son conducteur se posent sur le sol que l'on voit, route comprise, sans s'y enfoncer.
- Chaque exploitation a aussi sa charrette, qui porte ses cargaisons au dépôt : voir « Exploitations ».
- Les charrettes ne comptent pas dans les unités du joueur et personne ne les commande. Un adversaire ne les voit qu'à portée de vue.
- On reconnaît la ressource dans la charrette : grumes, pierres taillées, coffres d'or, sacs et maïs, paniers d'épices, peaux, ou caisses et tonneaux pour ce qui se fabrique. La couverture de la mule est aux couleurs du camp. Pour repartir, l'attelage pivote autour de ses roues ; roues et sabots suivent le chemin parcouru, sans glisser, à toutes les vitesses.
- Des soldats ennemis tirent sur les charrettes à leur portée. Touchée, une charrette rentre en hâte avec son chargement, au dépôt ou à son exploitation, et repart après 60 secondes. Personne ne meurt, mais le bâtiment ou l'exploitation attend. Ce qui était déjà arrivé continue de servir.
- Un bâtiment détruit rend au port les ressources qu'il attendait ou travaillait. Sans chantier naval, le navire commencé se finit au port. Un port pris rembourse un navire et une recrue à ceux qui les ont payés ; le reste suit le port.
- Un Fort ou une taverne prépare une seule recrue à la fois. Une recrue gratuite, une arme et des renforts n'attendent pas de porteurs.
- Sans chemin à pied, il n'y a ni route ni porteurs, et le bâtiment n'attend rien.

### Raffinage

| Bâtiment | Recette |
| --- | --- |
| Distillerie | 2 nourriture → 1 rhum |
| Atelier de toile | 2 fourrures → 1 toile ; chez les pirates, 2 nourriture (le chanvre des champs) |
| Poudrière | 1 bois et 1 pierre → 1 poudre noire |

- Le bâtiment travaille seul avec le stock de son port, une recette par minute.
- Des porteurs lui apportent d'abord les ressources : voir « Routes et charrettes ». S'il en manque, ou si le produit n'a plus de place dans le stock, il s'arrête et repart seul où il en était.
- Le joueur peut arrêter et relancer chaque atelier, pour garder ses ressources, dans son menu ou dans celui du port.
- Seul le propriétaire voit ce qui se fabrique. Tous voient le bâtiment.
- Les pirates distillent du rhum mais, comme pour le reste, ne l'exportent pas.

### Améliorations

- Un port améliore un bâtiment, une exploitation ou lui-même, jusqu'au niveau 5 : voir « Chantiers ». Le travail dure 1 min pour le niveau 2, 1 min 30 pour le niveau 3, 2 min pour le niveau 4 et 2 min 30 pour le niveau 5.
- Le prix se paie à la commande et une amélioration ne s'annule pas. Un seul chantier à la fois par ouvrage.
- L'ouvrage garde l'effet de son niveau pendant le travail.

| Ouvrage | Niveau 2 | Niveau 3 | Effet aux niveaux 1 à 5 |
| --- | --- | --- | --- |
| Port | 2 bois, 2 pierres | 3 bois, 3 pierres, 1 nourriture | 3, 4, 5, 6 et 7 places par ressource ; 2, 3, 4, 5 et 6 charrettes de chantier ; tirs à 5, 7,5, 10, 12,5 et 15 dégâts |
| Entrepôt | 3 bois, 1 pierre | 4 bois, 2 pierres | 2, 4, 6, 8 et 10 places de plus pour chaque ressource |
| Chantier naval | 3 bois, 2 pierres | 4 bois, 3 pierres | Un navire en 30, 22, 15, 12 et 10 s |
| Tour | 3 pierres, 1 bois | 4 pierres, 2 bois | 1, 2, 3, 4 et 5 canons, tous visibles sur elle |
| Fort, taverne | 3 bois, 2 pierres | 4 bois, 3 pierres | Voir « Fort et taverne » |
| Distillerie, atelier de toile, poudrière | 3 bois, 2 pierres | 4 bois, 3 pierres | Une cargaison en 60, 45, 30, 24 et 20 s |
| Bâtiment unique | 3 bois, 2 pierres | 4 bois, 3 pierres | Voir « Architecture et bâtiments uniques » |
| Comptoir pirate | 3 bois, 2 pierres | 4 bois, 3 pierres | 1, 2, 3, 4 et 5 or par cargaison volée |
| Comptoir commercial | 3 bois, 2 pierres | 4 bois, 3 pierres | 1, 2, 3, 4 et 5 or de plus que la commande |
| Exploitation, scierie et cabane de pêcheur comprises | 3 bois, 1 nourriture | 4 bois, 2 nourriture | Cette exploitation travaille 0, 15, 30, 45 et 60 % plus vite |

| Prix | Niveau 4 | Niveau 5 |
| --- | --- | --- |
| Tout bâtiment, toute exploitation | 5 bois, 4 pierres, 1 rhum | 6 bois, 5 pierres, 1 rhum, 1 toile |
| Port | 4 bois, 4 pierres, 2 nourriture, 1 rhum | 5 bois, 5 pierres, 3 nourriture, 1 toile |

- Les niveaux 2 et 3 ne demandent que du bois, de la pierre et de la nourriture : chaque port de départ en a à portée, et les pirates peuvent les récolter. Les niveaux 4 et 5 demandent en plus du rhum et de la toile, que tous les camps savent fabriquer.
- Un port seul peut toujours contenir le prix du niveau suivant, même sans entrepôt, à condition d'être lui-même au niveau du bâtiment à améliorer.
- Chaque niveau ajoute un détail au modèle, que tous voient. Le niveau 4 bâtit derrière, le niveau 5 devant ou en hauteur : une aile, une tour ou une porte de plus change la silhouette. Seul le propriétaire voit qu'une amélioration est en cours.
- La Tour reste une seule tour qui grandit, au style de son camp : une terrasse à canon d'un côté au niveau 2, de l'autre au niveau 3, derrière au niveau 4, puis une galerie au-dessus de la porte au niveau 5.
- Le niveau 3 du port ajoute une petite tour à canon au coin du quai, au style du camp. Elle a un canon, qui tire même quand le port a un Fort.

### Ressources

| Ressource | D'où elle vient | S'exporte |
| --- | --- | --- |
| Bois | arbres | non |
| Nourriture | champ | non |
| Pierre | carrière | non |
| Or | mine | oui |
| Fourrures | gibier | oui |
| Épices | plantation | oui |
| Rhum | fabriqué dans un port | oui |
| Indigo | indigoterie d'une carrière française | oui |
| Toile | fabriquée dans un port | non |
| Poudre noire | fabriquée dans un port | non |
| Huile de baleine | chasse à la baleine, par un baleinier | oui |

- Une cargaison exportée rapporte autant, quelle que soit la ressource, sauf les fourrures d'un joueur qui a une maison des fourrures.
- Les six premières se récoltent. Le rhum, la toile et la poudre noire se fabriquent : voir « Raffinage ». L'huile vient de la mer : voir « Baleines ». La toile paie des modules de navire, la poudre noire des soldats ; aucun prix ne demande encore de rhum.

### Baleines

| Race | Huile | Nourriture | Augmente avec le niveau |
| --- | --- | --- | --- |
| Baleine à bosse | 2 | 2 | l'huile |
| Baleine bleue | 1 | 4 | la nourriture |
| Cachalot | 4 | 1 | l'huile |

- 5 bancs de 2 à 4 baleines d'une même race vivent au large, à 70 unités au moins des côtes. Les trois races sont toujours présentes au départ. Un banc entièrement pris est remplacé ailleurs après 5 minutes, par la race qui a le moins de bancs.
- Un banc reste autour d'un même endroit et ses baleines nagent de concert, sans se croiser. Un banc de cachalots va vers la tempête la plus proche, à 1,2 unité par seconde, sans s'approcher des côtes.
- Une baleine a un niveau, de 1 à 5. Elle l'atteint en échappant à 1, 3, 6 puis 10 lâchers de baleinières. Chaque niveau ajoute 1 cargaison de sa ressource principale.
- Elles tournent lentement, 25 à 50 secondes en surface puis 8 à 20 secondes sous l'eau, où personne ne les voit.
- Une baleine se voit à portée de vue. Sa race et son niveau se lisent en passant la souris dessus. Jusqu'à 40 unités plus loin, on n'aperçoit que son souffle, dessiné par-dessus le brouillard, le même pour toutes.
- Trois races se distinguent à leur silhouette et à leur souffle. Baleine à bosse : longues nageoires blanches, souffle large et touffu. Baleine bleue : la plus longue, fine et tachetée, souffle haut et droit. Cachalot : tête carrée, peau ridée, souffle court, penché vers l'avant. Le souffle sort de l'évent, jamais sous l'eau : grand quand elle perce la surface, petit ensuite. Une baleine expérimentée porte des cicatrices et de vieux harpons.
- Seul un baleinier la chasse au harpon. Un clic droit sur elle la lui fait traquer : il la suit, même sous l'eau, et s'arrête à 16 unités.
- Les autres navires la canonnent. Un clic droit sur elle les fait approcher, et tirer selon leur attitude de tir. La chance de toucher est divisée par 3 ; elle s'affiche au-dessus de la baleine.
- Elle coule après 30 points de dégâts, qui restent quand elle plonge. Tuée au canon, elle ne donne rien : ni huile, ni nourriture, ni points, ni expérience. Elle ne reparaît pas.
- Sous l'eau, elle ne se vise pas : le navire va jusqu'au dernier endroit où il l'a vue, et son ordre s'arrête.
- Sans ordre, un navire ne tire sur une baleine que s'il n'a aucun navire à viser. Il épargne celles que traque un baleinier de son joueur. Un baleinier, un navire neutre et un navire de joueur absent ne tirent jamais sur elles.
- Le joueur choisit quand lâcher les baleinières, avec le bouton du navire ou la touche H : la baleine doit être en surface, à 36 unités au plus. Elles rament 5 secondes, puis lancent leur harpon.
- Chance de la prendre : 50 %, 8 points de plus par niveau du baleinier et 8 de moins par niveau de la baleine. « Tuer Willy » en ajoute 10 à chaque fois. À niveaux égaux, elle est donc de 50 %. La bonne distance est entre 14 et 24 unités ; en dehors, la chance est divisée par 3. Seul l'instant du lâcher compte.
- Deux cercles autour de la baleine traquée bordent la bonne distance ; ils sont verts quand le baleinier y est. Le bouton montre la chance en pourcentage, ou pourquoi il faut attendre.
- Une baleine prise rapporte 50 points et 10 par niveau de la baleine, et 3 points d'expérience au baleinier. Un lancer manqué rapporte 1 point d'expérience.
- Manquée, la baleine s'échappe. Elle s'échappe aussi, sans rien rapporter, si le baleinier change d'ordre ou coule avant le lancer. Elle disparaît de la carte et reparaît une minute plus tard, à 300 unités au moins, dans un autre banc de sa race qui a de la place, ou seule. Elle garde sa race et son niveau.
- Un baleinier a deux baleinières, qui partent ensemble ; une seule suffit pour chasser, avec la même chance. Un lancer manqué sur quatre en chavire une. Elle est repêchée après 30 secondes, puis réparée aussitôt avec 1 bois pris à bord. Sans bois, elle reste inutilisable, et la fiche du navire le dit.
- Un baleinier prend ce bois dans un de ses ports, par l'échange. S'il l'attend à quai, il s'arrête à 2.
- Un seul baleinier chasse une baleine à la fois.
- Une baleine prise est amarrée le long du baleinier, qui la dépèce : 12 secondes au niveau 1, 2 de plus par niveau. Pendant ce temps, il ne bouge pas et ne chasse pas. Un ordre reçu entre-temps s'exécute ensuite.
- Les cargaisons montent une par une, l'huile d'abord, puis la nourriture. Ce qui ne tient pas dans la cale est perdu.
- Le joueur peut couper les amarres, avec le bouton du navire : il garde ce qui est à bord et perd le reste. Un baleinier coulé ou pris perd la carcasse. Les points de la prise restent acquis.
- Tous ceux qui voient le navire voient la carcasse, qui diminue.
- L'huile s'exporte comme l'or. L'Europe n'achète pas la nourriture : elle reste à bord et ne rapporte rien.
- Un baleinier dépose les deux dans un port de son joueur, par l'échange. Un autre navire peut alors emmener l'huile en Europe.
- Un port pirate garde la nourriture, mais pas l'huile : il la revend aussitôt en contrebande, 25 points et 1 point d'expérience par cargaison.
- Une baleine de niveau 4 ou 5 est dangereuse. En surface, elle heurte le navire le plus proche à moins de 8 unités : 15 points de dégâts au niveau 4, 25 au niveau 5, une fois toutes les 20 secondes. Elle ne poursuit personne. Un radeau et un navire de secours ne craignent rien, et une baleine que des baleinières approchent ne heurte plus. Un navire coulé ainsi ne rapporte rien à personne.
- On la reconnaît dès qu'on la voit : un cercle rouge montre sa portée, et la souris passée dessus dit « Dangereuse ». Un message dit à son propriétaire ce qui a heurté son navire.
- Une baleine ne réagit pas à l'approche d'un navire. Dès que des baleinières rament vers elle, elle disparaît comme si elle plongeait pour tous ceux qui ne voient pas le baleinier : elle ne révèle jamais un navire caché.

### Pêche au filet

- Une cabane de pêcheur de niveau 3 arme aussitôt une **barque de pêche**, une seule, sans rien demander. Elle se commande comme un navire et ne compte pas dans la limite de flotte.
- La barque n'a ni canon, ni cale, ni module, ni expérience. Elle a 30 points de coque et la vue d'un navire. Elle n'aborde pas, ne se fait pas aborder et ne porte pas de soldats. Coulée, elle se refait à la cabane pour 1 bois. Elle disparaît avec sa cabane, ou si la colonie change de mains : le nouveau propriétaire reçoit la sienne.
- Celle des Français et des Espagnols a une voile latine ; celle des Pirates est une pirogue à balancier, sous une voile noire en lambeaux. Seul l'aspect change.
- Des bancs de poissons nagent près des côtes, et chaque port en a un à 120 unités au plus. Leurs places ne dépendent que de la carte. Ils ne se voient qu'à portée de vue, et dérivent lentement autour de leur place : 30 à 55 secondes en surface, puis 45 à 90 secondes au fond.
- Un clic droit sur un banc le fait suivre par la barque. Le joueur choisit quand lancer le filet, avec le bouton du navire ou la touche H : le banc doit être en surface, à 24 unités au plus.
- Chance de prise : 80 % entre 7 et 15 unités, divisée par trois ailleurs. Comme pour la baleine, deux cercles bordent la bonne distance, et le bouton montre la chance ou pourquoi il faut attendre.
- Le filet reste 5 secondes à l'eau. Réussi, il ajoute 1 nourriture au stock de la colonie de la barque, sans trajet de retour. Un ordre reçu entre-temps le ramène vide. Réussi ou manqué, le banc plonge ensuite. Si le stock de nourriture est plein, le filet ne part pas.
- La cabane continue de pêcher seule, au même rythme, que la barque sorte ou non.

### Gisements

- Les gisements sont fixes et inépuisables, sauf le gibier, qui met du temps à revenir. Ils se découvrent en explorant la carte.
- Un port exploite les gisements à moins de 90 unités, environ 11 longueurs de navire. Chaque emplacement en a 2 ou 3, de types différents, dont une ressource qui s'exporte, et au moins 200 arbres.
- Chaque port de départ a du bois, de la nourriture, de la pierre et une ressource qui s'exporte.
- Au départ, tout est sauvage : terre fertile, roche nue, filon, gibier, buissons d'épices. Il faut d'abord bâtir l'exploitation : champ, carrière, mine, camp de trappeurs ou plantation. Chez les Français, le champ s'appelle une **ferme** : mêmes règles, autre nom et autre aspect. Le bois vient des arbres, qu'une scierie abat.
- **Deux exploitations ne se ressemblent pas.** Le champ, la plantation et le camp de trappeurs ont trois dispositions, la mine, la carrière et la scierie deux : grange ou séchoir au milieu des rangs, parcelles croisées autour d'un grenier, huttes et boucan, cabane de rondins et sa barque, galeries avec la loge des tailleurs à droite ou à gauche, rampe de lavage, sciage à bras. La carte seule décide, et l'endroit pour une scierie : tous les joueurs voient la même. C'est un décor, qui ne change ni la place prise ni la cadence.
- Une exploitation se choisit dans le menu du port, groupe « Exploiter ». Le gisement qui convient s'allume en vert et montre ce qu'il deviendra ; un clic dessus lance le chantier : 2 bois, pris dans ce port, puis 45 secondes de travail sur place. S'il est hors de l'écran, la caméra y va. La molette y tourne la maison d'un quart de tour par cran, et l'aperçu la montre ; l'angle choisi vaut pour tous ses niveaux, et tous les joueurs voient le même. Un bouton grisé dit pourquoi : aucun gisement à portée, déjà bâti, en chantier, ou ce qui manque pour payer.
- **Une exploitation bâtie travaille seule**, sans que le joueur y envoie personne. Ses ouvriers préparent les cargaisons et les mettent en réserve ; sa charrette les prend une à une et les porte au dépôt par la route. La ressource n'entre dans le stock qu'à l'arrivée.
- **Extensions** : une exploitation bâtie démarre simple. Dès son niveau 1, le joueur lui ajoute une réserve et, au champ de nourriture, un moulin et, chez les Français, une boulangerie, à la scierie, une scie à eau et une pépinière (pas chez les Français), à la cabane de pêcheur des Français, une école des mousses, à leur scierie, une charpenterie fine, à leur camp de trappeurs, des coureurs des bois ou, à leur carrière, une indigoterie, depuis son menu en cercle. Chacune monte jusqu'au niveau 5, sans dépendre du niveau de la maison. La bâtir coûte 2 bois et 45 secondes de travail ; chaque niveau suivant, le prix et la durée d'une amélioration de la maison. Une exploitation n'a que des travaux à la fois. Tous voient ces niveaux aux modèles.
- **Placer une extension** : elle se commande depuis le menu en cercle de son exploitation, puis le joueur la pose où il veut autour, comme un bâtiment : l'aperçu suit la souris, cerclé de vert ou de rouge avec la raison, et la molette la tourne. La zone permise longe le domaine : l'extension se pose à 5 unités au plus de l'ouvrage, de sa maison ou du blé. La clôture en place s'agrandit en direct sous la souris, et reprend sa taille si l'on renonce ou si l'on s'éloigne. Il faut un sol libre et assez plat, laisser passer la charrette, et que la clôture n'enferme rien d'autre ; aucun bâtiment ne se pose ensuite dans cette clôture. Les arbres tombent sous l'extension et le long de la clôture, et n'y repoussent pas. Une fois posée, elle ne bouge plus, même quand on l'améliore.
- **Clôture d'un domaine** : dès la première extension, une seule clôture fait le tour de l'ouvrage, de sa maison et de tout ce que le joueur a posé autour. Elle suit le sol, s'ouvre où passe une route et s'arrête à l'eau et aux parois. La cabane de pêcheur n'en a pas.
- **Chemins de terre** : dès qu'une extension est posée, un chemin de terre relie sa porte à celle de la maison, de la scierie ou de la cabane de pêcheur, et il se dessine déjà pendant que le joueur choisit sa place. Il suit le sol, contourne les cultures, les murs et les autres extensions ; les chemins qui vont du même côté se rejoignent. Quand le moulin apporte son blé, un chemin passe entre les deux champs. C'est du décor : personne n'y va plus vite.
- **Réserve** : elle garde 1 cargaison par niveau, donc 5 au niveau 5. Les ouvriers préparent la cargaison suivante pendant que la charrette est en route ou attend devant un stock plein ; réserve pleine, l'exploitation s'arrête. Sans réserve, ils attendent le retour de la charrette. Le menu de l'exploitation dit combien de cargaisons attendent ; un adversaire n'en sait rien. Une exploitation prise garde sa réserve bâtie mais perd ce qu'elle contient ; une scierie ou une cabane détruite perd tout.
- **Moulin** : les Français seuls le bâtissent et l'améliorent, au champ de nourriture ; pris avec sa colonie, il sert à son nouveau maître, à son niveau. Il ajoute 10 % de production par niveau à son champ, donc 50 % au niveau 5, en plus de ce que donne la maison. La cabane de pêcheur n'en profite pas.
- **Boulangerie** : les Français seuls la bâtissent, au champ de nourriture, et il faut d'abord un moulin dans ce champ. Chaque niveau rend les chantiers de la colonie 5 % plus rapides (constructions, améliorations et extensions), donc 25 % au niveau 5, en plus des compétences ; un chantier garde l'allure qu'il avait à son début, et les réparations n'en profitent pas. Chaque niveau rend aussi les soldats recrutés dans la colonie 2 % moins chers, donc 10 % au niveau 5 : ces centièmes s'épargnent d'une recrue à l'autre et, dès qu'ils font une cargaison, la recrue en coûte une de moins, jamais zéro. Les renforts gardent leur prix et leur vitesse. Prise avec sa colonie, elle sert à son nouveau maître, à son niveau, mais seul un Français peut l'améliorer.
- **Scie à eau** : les Espagnols et les Pirates seuls la bâtissent et l'améliorent ; les Français n'en ont pas, leur scierie a la charpenterie fine. Prise avec sa colonie, elle sert à son nouveau maître, à son niveau. Elle ajoute 10 % de production par niveau à sa scierie, donc 50 % au niveau 5, comme le moulin à son champ.
- **Pépinière** : les Espagnols et les Pirates seuls la bâtissent et l'améliorent, comme la scie à eau ; prise avec sa colonie, elle sert à son nouveau maître. À moins de 20 unités de sa scierie, les arbres coupés repoussent 20 % plus vite par niveau, donc deux fois plus vite au niveau 5. Entre deux pépinières, la meilleure compte. Un arbre qui attend déjà finit d'abord son stade à l'ancienne vitesse.
- Le domaine de la scierie est clos, comme celui du champ : la pépinière et la scie à eau sont aux couleurs du camp, un modèle par niveau. Une place est gardée de chaque côté de la halle dès que la scierie est posée : aucun bâtiment, aucun arbre, aucune route. La scierie demande donc un terrain libre à 4,4 unités de chaque côté, un peu plus en pente que sous elle s'il le faut, et sa route arrive par la façade.
- **École des mousses** : extension de la cabane de pêcheur, que seuls les Français savent bâtir et améliorer, avec la compétence du même nom. Un navire construit à la cale d'une colonie qui a une école est lancé avec de l'expérience : 1 point aux niveaux 1 et 2, 2 aux niveaux 3 et 4, 3 au niveau 5 (`Balance.school_experience`). Avec plusieurs cabanes, la meilleure école de la colonie compte. Le bonus ne touche ni la barque de pêche, ni un navire de secours, ni un navire pris à l'ennemi. Prise avec sa colonie, elle sert à son nouveau maître, à son niveau, mais seul un Français peut l'améliorer. Elle se pose à côté de la cabane, de l'autre côté que la réserve si le joueur ne choisit pas ; son modèle, un par niveau, grandit d'une petite école de pierre et d'ardoise grise (clocheton, mât d'exercice) à une maison à étage, un hangar aux chaloupes, une aile-dortoir, une tour de guet, puis un portail et deux canons d'exercice. La cabane n'a toujours pas de clôture.
- **Charpenterie fine** : extension de la scierie, que seuls les Français savent bâtir et améliorer. Chaque niveau ajoute une part de solidité à tous les bâtiments de la colonie, en plus des niveaux et des compétences : 5 % au niveau 1, jusqu'à 25 % au niveau 5 (`Balance.carpentry_bonus`, un repère). Avec plusieurs scieries, la meilleure charpenterie de la colonie compte, et la solidité déjà perdue d'un bâtiment ne change pas. Prise avec sa colonie, elle sert à son nouveau maître, à son niveau, mais seul un Français peut l'améliorer. Elle se pose derrière la scierie, à côté de la réserve, si le joueur ne choisit pas ; son modèle est dessiné dans `tools/models/carpentries.js`, avec ses quatre stades de chantier.
- **Coureurs des bois** : extension du camp de trappeurs, que seuls les Français savent bâtir et améliorer. Le camp travaille aussi du crépuscule à l'aurore, à une part de sa vitesse de jour : 20 % au niveau 1, puis 20 % de plus par niveau, donc sans ralentir au niveau 5 (`Balance.runners_night_share`, un repère). Sa charrette roule et livre la nuit, et ses trappeurs restent dehors. Le jour ne change pas, et le gibier non plus : chaque cargaison prend un animal, et le camp attend s'il n'en reste pas. Pris avec sa colonie, il garde ses coureurs des bois, à leur niveau, mais seul un Français peut les améliorer. Leur poste gagne sa guérite au niveau 4 (`Balance.watchtower_level`) : un guetteur y tire comme un seul mousquetaire, 0,2 soldat toutes les 4 secondes à 22 unités, de jour comme de nuit, sur les soldats ennemis à terre que son camp voit. Il ne tire ni sur les navires ni sur les charrettes. Ils s'installent à côté de la maison, à l'opposé de la réserve, si le joueur ne choisit pas. Aspect : une cabane de rondins sous l'ardoise et son feu, puis un canot d'écorce et des ballots, une palissade, la guérite, et enfin une halle aux peaux et le pavillon (`runners.js`).
- **Indigoterie** : extension de la carrière, que seuls les Français savent bâtir et améliorer, avec la compétence du même nom. Elle donne 1 indigo toutes les 6 minutes au niveau 1, et gagne à chaque niveau autant de vitesse qu'une exploitation. Elle travaille à part de la carrière, avec sa propre charrette et sans réserve, et s'arrête la nuit. La carte garde de la place à côté de la cour dès le début, à toutes les carrières.
- **Indigo** : la teinture bleue que les autres convoitent. Exporté, il rapporte 50 points, comme l'or. Pris à l'abordage, il en rapporte 100 au lieu de 50. Qui prend une colonie garde son indigoterie, et elle travaille pour lui au niveau où elle est.
- Le champ, la maison et le moulin forment un seul domaine agricole. La carte garde de la place à côté de la maison dès le début : ni arbre, ni bâtiment, ni route. Le moulin, tour de moellons des Antilles, tour à la chaux ou moulin de planches sur pivot selon le camp, est bâti 60 % plus grand que l'échelle des maisons, pour dominer la ferme et se voir de loin. Il a un modèle par niveau : plus grand, puis des sacs, un balcon, un appentis et un pavillon. Ses ailes tournent le jour et s'arrêtent la nuit.
- Avec le moulin vient un champ de blé aussi grand que le premier, contre lui et dans la même clôture ; sa place à lui ne se choisit pas, et rien d'autre ne s'y pose. C'est un décor : il ne rapporte pas de nourriture. Il pousse et se moissonne en même temps que le maïs, avec sa propre équipe. La boulangerie est un four rond en pierre sous son toit d'ardoise, avec un abri pour le pain, puis une maison de pierre s'y adosse et grandit, un modèle par niveau. La carte garde la place des deux dès le début, à tous les champs de nourriture, jamais devant leur ouverture.
- On voit la réserve de l'exploitation, aux couleurs du camp, plus grande à chaque niveau : un grenier sur pilotis au champ, un abri ouvert ailleurs, garni d'épices, de pierres taillées, de coffres, de peaux, de bois ou de poisson. Elle ne dit pas combien de cargaisons attendent.
- Une exploitation donne une cargaison toutes les 4 minutes, quelle que soit la longueur de sa route : la réserve ne change pas cette cadence. La préparation dure au moins 10 secondes de plus que le trajet, donc une route de plus de 230 unités ralentit la récolte. « Bonnes routes » raccourcit le trajet.
- Le champ de nourriture montre où en est la cargaison de son joueur : terre nue quand elle commence, plants qui sortent de terre, grandissent et mûrissent, puis deux ouvriers récoltent, chacun sa moitié, et portent leur charge à la maison. Ils cueillent le maïs plant par plant, en s'arrêtant à chacun, et rapportent un panier ; ils fauchent le blé. Le champ est vide quand la charrette part, et tout recommence. Les autres ouvriers vivent dans la ferme : ils sèment, désherbent, portent, fendent du bois et surveillent. La pousse prend un peu plus des deux tiers de l'attente pour le blé, et la moitié pour le maïs, plus long à cueillir. C'est un décor : il suit la règle, il ne la change pas. Le champ d'un autre joueur suit sa propre horloge et ne dit rien de sa cargaison. Tout s'arrête la nuit. Chaque niveau de la maison ajoute un ouvrier : huit au niveau 5. Il en va de même au champ de blé, vert puis doré, où une petite brise balance les épis.
- Dans une plantation, quatre ouvriers avancent ensemble le long des rangs, au milieu des plantes. Celles qu'ils passent sont coupées, puis repoussent : quand ils ont fait le tour du champ, elles sont de nouveau mûres. C'est un décor, qui dure 2 minutes et demie : il ne dit pas où en est la cargaison. Chaque niveau de la maison ajoute un ouvrier, qui cueille à la main plus loin dans les rangs : huit au niveau 5.
- Stock plein : la charrette attend chargée devant le dépôt, pendant que la réserve, s'il y en a une, se remplit. Tout repart dès qu'une place se libère.
- Les ouvriers d'une exploitation travaillent de l'aurore au crépuscule, même quand la charrette est en route, quand le stock est plein ou quand le gibier manque. C'est un décor : le menu dit ce qui retient la cargaison.
- Quand une cargaison de fourrures prend un animal, deux trappeurs du camp vont le chercher : ils sortent par l'ouverture, l'approchent, le premier tire, les autres animaux fuient puis reviennent. Ils le dépècent sur place et rapportent la bête et sa peau roulée. Une pintade ne se dépèce pas. Les autres montent la garde ou raclent une peau, et les deux paires alternent. Leur fusil est court : en travers du corps, à l'épaule pour tirer, puis en bandoulière. La nuit, la chasse s'arrête et ils rentrent, sauf avec des coureurs des bois. C'est un décor : l'animal est déjà compté, la cadence ne change pas, et un adversaire n'en voit pas plus que le nombre d'animaux qui restent. Les Indigènes ne chassent pas.
- Sans chemin à pied jusqu'au dépôt, l'exploitation produit quand même, sans charrette sur la carte.
- Les pirates exploitent la nourriture et la pierre. Ce qui s'exporte, les pirates le volent.
- Pendant les travaux, un chantier remplace la ressource sauvage : le même pour toutes, avec un échafaudage.
- Une exploitation bâtie est visible de tous et le reste pour toujours. Elle sert au port qui l'a bâtie : chaque gisement n'est à portée que d'un seul port.
- **Scierie** : l'exploitation du bois, dans le même groupe « Exploiter ». Le joueur la pose où il veut dans la zone de son port, comme un bâtiment, là où il reste au moins 4 arbres à moins de 20 unités. Pendant qu'il choisit, les arbres qu'elle pourra couper s'allument et leur nombre s'affiche. Elle coûte 2 bois et 45 secondes de travail. Deux par port au maximum.
- Une scierie abat les arbres qui l'entourent, les plus proches d'abord, un à un pendant qu'elle prépare une cargaison. 4 arbres font 1 bois, toutes les 2 minutes trajet compris. S'il reste moins de 4 arbres, elle attend qu'ils repoussent : son propriétaire l'apprend une fois, puis le lit dans le menu du port. Elle a une solidité, se répare et se prend comme un bâtiment.
- **Cabane de pêcheur** : l'exploitation du rivage, dans le même groupe « Exploiter », pour tous les camps. Une par port, au bord de l'eau, jusqu'à 80 unités du port. Elle regarde le large et ne se tourne pas : l'avant de sa cour et son ponton sont au-dessus de l'eau. Elle coûte 2 bois et 45 secondes de travail.
- Elle rapporte de la nourriture sans dépendre d'un gisement, au rythme d'un champ, et sa charrette la porte au stock de sa colonie. Le champ et la cabane travaillent chacun de leur côté. Elle s'arrête la nuit, a une solidité, s'améliore, se répare et se prend comme une scierie ; détruite, elle perd son niveau.
- Aspect : les Français ont un étal à toile rayée et un réverbère sur le ponton, les Espagnols un ponton en T, une voile qui sèche et des jarres, les Pirates un ponton de planches de naufrage et un requin pendu. Les niveaux ajoutent des claies de séchage, un abri à bateau et un second ponton, un fumoir, puis une vigie. Un pêcheur se tient au bout du ponton le jour et rentre le soir : c'est un décor.
- Les quatre bûcherons d'une scierie prennent chacun un arbre de la cargaison en cours : ils y marchent, le frappent à la hache jusqu'à ce qu'il bascule et tombe. Ils l'ébranchent ensuite sans se presser, un paquet de branches après l'autre, posé à côté du tronc, coupent ce tronc en deux et rapportent une bille sur l'épaule. Ce qui reste au sol disparaît après leur départ. Ils passent la nuit à la scierie. C'est un décor : personne ne les commande et ils ne changent pas la cadence. Un adversaire ne les voit, et n'apprend quels arbres sont entamés, qu'à portée de vue.
- **Maison** : chaque exploitation, scierie comprise, a la sienne, bâtie avec elle et sans rien payer de plus. C'est une petite cabane au niveau 1, puis une chaumière, une ferme, une grande ferme et un manoir agricole au niveau 5. Son niveau est celui de l'exploitation : il raccourcit la durée d'une cargaison de cette exploitation seulement. Seules la mission, pour l'or, et les compétences comptent pour toutes celles d'un port ou d'un joueur.
- Un clic sur une exploitation, ou sur sa maison, ouvre son menu en cercle : sa cadence, l'amélioration et son prix. Tous voient le niveau à la maison ; seul le propriétaire voit une amélioration en cours. Une exploitation prise garde son niveau ; une scierie détruite le perd.
- **La maison et l'ouvrage font une seule ferme.** Au champ, à la plantation et au camp de trappeurs, la cour de la maison touche les rangs ou les tentes, sur l'un des trois côtés sans ouverture, et une seule clôture entoure les deux. Elle est un peu de travers, avec des poteaux penchés, une traverse tombée ou une réparation, mais elle reste fermée partout ailleurs qu'à son ouverture. À la carrière et à la mine, la cour est clôturée elle aussi et s'ouvre sur l'ouvrage, à côté de la roche. La carte garde la place de la cour dès le début : ni arbre, ni bâtiment, ni route.
- La cour est derrière l'ouvrage, vue du joueur, chaque fois que le sol le permet : la maison ne cache pas les rangs. Si le joueur n'y touche pas, sa façade regarde l'exploitation, ou un côté de la cour quand on la verrait de dos, jamais la clôture du fond.
- La ferme des Français a ses propres modèles, de pierre claire et d'ardoise : une petite maison, puis des murs, un puits, une étable et un pigeonnier ferment peu à peu sa cour, avec un porche au niveau 5. Leurs autres exploitations gardent la maison de leur camp.
- La maison a cinq modèles par camp, dans son architecture, et ce que fait l'exploitation se voit à côté d'elle : charrue puis grange au champ, enclume puis forge à la mine et à la carrière, cadre puis séchoir à peaux chez les trappeurs. À la scierie, le logis du scieur grandit derrière la halle, avec ses hangars.
- Chaque colonie a son propre stock : tout prix se paie avec celui de la colonie concernée, jamais avec celui d'une autre. Un navire ravitaille une colonie par l'échange. Ce qui se fait près d'un port se paie dans ce port.
- Le premier port de chaque joueur commence avec 2 bois : de quoi bâtir sa première scierie, et rien d'autre. **Ce bois est gardé** : tant qu'un joueur n'a ni scierie ni chantier de scierie, dans aucune de ses colonies, toute autre dépense qui laisserait moins de 2 bois à sa plus ancienne colonie est refusée, avec la raison. Cela vaut aussi pour les recettes, les commandes de la métropole et le bois des baleiniers. Personne ne reste donc bloqué sans bois.
- La pierre et l'or se trouvent contre une montagne : la carrière et la mine sont creusées dans sa paroi.
- Sélectionner un port entoure d'un cercle fin les gisements à sa portée, sans texte sur la carte : chaque ressource se reconnaît à son modèle. Le prix d'une exploitation à bâtir se lit sur son bouton.
- Des cerfs, des moutons, des blaireaux, des agoutis ou des pintades vivent autour des gisements de gibier. Mouettes et dauphins sont du décor. Les dauphins et les poissons sautent, et ne se voient qu'à portée de vue. Leurs mouvements ne dépendent que de la carte et du temps : ils ne révèlent jamais un navire caché.
- Trois espèces d'aras, rouge, bleue et jaune, ou verte au front rouge, vivent par volées de deux à six dans les palmiers et la jungle de chaque île, et près de chaque port. Ils changent de cime de temps en temps et traversent parfois leur île. Un arbre abattu fait partir ceux qui y étaient posés, et des soldats à moins de 7 unités les effraient, mais seulement ce que le joueur voit : un envol ne trahit jamais une unité cachée. Aucun ne se pose derrière une montagne. Un ara apprivoisé se perche au grand mât du navire amiral des pirates et sur leur taverne. C'est du décor.
- Un port anglais, français ou espagnol est un fort de pierre : rempart, porte et tourelles du côté des terres. Celui des pirates garde sa palissade de bois, percée elle aussi d'une porte. La tour des Français porte un toit d'ardoise en cône, celle des Espagnols est carrée, blanche, avec quatre échauguettes. Ce décor ne change rien au combat.
- Vus de près, les ports et leurs bâtiments ont des habitants et des cheminées qui fument. C'est aussi du décor : on ne peut pas les sélectionner, et ils ne comptent pas dans la population.
- Dans chaque cour, au moins un habitant se déplace : jardiniers, marchands et gardes travaillent à un poste puis marchent au suivant, et les porteurs posent leur charge avant d'en reprendre une. Les poules marchent, picorent et s'écartent des passants. Au-delà du zoom où on ne les voit plus, rien ne bouge.
- Un port s'anime à chaque niveau. Niveau 2 : des porteurs et un commis au second appontement. Niveau 3 : un premier chaland à décharger, un arrimeur et une balayeuse. Niveau 4 : un troisième appontement, son tonnelier et un second pêcheur. Niveau 5 : un second chaland, un marchand et un garde. Personne ne traverse un mur, une caisse ou un autre habitant. Le soir ils rentrent comme les autres ; les gardes restent.
- Chaque type de bâtiment a sa propre scène, avec au moins deux figurants : scieur et porteurs au chantier naval, commis et manutentionnaires à l'entrepôt, distillateur à sa cuve, tisserande à son métier, poudrier à son mortier, peaussier à la maison des fourrures, moine et balayeuse à la mission, tonnelier et commis au comptoir commercial, recrues à l'exercice et patrouille devant le Fort et la taverne, violoniste, danseuse et buveurs à la taverne. La taverne se remplit la nuit. Un atelier arrêté par son propriétaire se vide, mais seulement pour lui : un adversaire n'en apprend rien.

### Îles et échelles

- L'équipage vit sur le pont : une dizaine à une quinzaine de marins par navire, plus quatre gabiers sur les vergues. Chacun marche jusqu'à un poste, y travaille quelques secondes, puis en change. En mer : cordages, vigie, balai et seau. À l'arrêt : sacs, balai et bavardages. Dans une tempête : tous aux cordages. Pendant 14 secondes après un tir : aux canons du côté qui tire. Cela ne change aucune règle.
- Chaque navire a son capitaine à la barre, aux couleurs du camp qui le mène : une roue sur un gros navire, une barre franche sur un petit. La barre et ses mains suivent les virages. Il montre du doigt celui sur qui son navire tire, s'accroche dans une tempête, et à l'arrêt il scrute l'horizon et donne ses ordres. Celui du navire amiral porte la cape, la plume et la longue-vue. Un navire pris change de capitaine ; un radeau n'en a pas. Cela ne change aucune règle.
- Le modèle du navire contient le tracé de son pont (`deck`) et ses postes (`post_…`) : aucun marin ne traverse un mât, un canon ou le bord.
- Une unité de carte vaut environ 4 mètres pour un navire. L'équipage a la taille des ouvriers ; les soldats sont un peu plus grands, pour se lire de loin.
- Au zoom de départ, un navire se reconnaît sans zoomer.
- La carte mesure 2 700 × 2 340 unités, soit 321 longueurs de navire d'ouest en est. La grande île du centre en fait 85 de long.
- Chaque île a ses hauteurs. Les grandes ont de vraies montagnes, jusqu'à 125 unités, soit 15 longueurs de navire. Elles s'élèvent loin des ports et des plaines, et ne les cachent jamais à la caméra, pas plus que les gisements. Une paroi plus petite domine chaque gisement de pierre ou d'or.
- Chaque île a au moins une plaine : un terrain plat, couvert d'arbres, où deux groupes de 50 soldats tiendraient face à face une fois les arbres abattus. Les unités terrestres : voir « Soldats ».
- Au départ, un joueur a un port, deux charrettes de chantier et un navire. Aucune maison, aucun bâtiment ni aucune exploitation n'est offert : tout se bâtit.
- La caméra va de quelques ouvriers à une île entière. La molette zoome en douceur vers le pointeur. Glisser avec le clic molette fait tourner la vue autour du centre de l'écran, sans changer ni l'inclinaison ni le zoom ; la touche N la remet au nord. La minimap tourne avec elle, comme une boussole. Les bâtiments et les parois sont placés pour être vus depuis le nord de départ : sous un autre angle, une montagne peut les cacher. Les textes et les icônes gardent leur taille à l'écran.

| Modèle | Mesure | Unités |
| --- | --- | --- |
| Blaireau | hauteur | 0,29 (0,55 sur ses quatre pattes en style cartoon) |
| Agouti | hauteur | 0,37 |
| Mouton | hauteur | 0,4 |
| Pintade | hauteur | 0,41 |
| Buisson à épices | hauteur | 0,55 |
| Maïs mûr d'un champ | hauteur | 0,95 |
| Ouvrier | hauteur | 0,8 |
| Mule et sa charrette | longueur | 2,2 |
| Soldat | hauteur, sans l'arme ni la plume | 1,0 |
| Cerf, bois compris | hauteur | 1,05 |
| Cabane d'une exploitation | hauteur | 2,0 |
| Latanier | hauteur moyenne | 2,2 |
| Palmier | hauteur moyenne | 2,9 |
| Manoir agricole | hauteur | 3,5 |
| Arbre de la forêt vierge | hauteur moyenne | 3,6 |
| Palmier royal | hauteur moyenne | 4,3 |
| Fromager, le plus grand arbre | hauteur moyenne | 5,6 |
| Poisson | longueur | 2,1 |
| Ara, ailes ouvertes | envergure | 1,5 |
| Dauphin | longueur | 2,5 |
| Baleine à bosse | longueur | 8,9 |
| Baleine bleue | longueur | 11,2 |
| Cachalot | longueur | 9,2 |
| Baleinière | longueur de la coque | 2,8 |
| Barque de pêche | longueur | 2,7 |
| Navire amiral | longueur | 8,4 |
| Petit navire | longueur | 5,4 |
| Frégate | longueur | 8,0 |
| Baleinier | longueur | 7,4 |
| Galion | longueur | 9,1 |
| Vaisseau de ligne | longueur | 10,5 |
| Port, quai et ponton compris | longueur | 11,5 |
| Plus petite île | largeur | 189 |
| Plus haute montagne | hauteur | 125 |

### Paysages

Purement visuels, ils ne dépendent que de la carte : tous les joueurs voient les mêmes.

| Paysage | Où | Ce qui y pousse |
| --- | --- | --- |
| Palmeraie | terres basses et côtes, le plus courant | cocotiers droits, penchés ou en touffe, palmiers royaux, lataniers aux feuilles en éventail, bananiers, fougères |
| Forêt vierge | hauteurs et intérieur des îles | grands arbres à lianes, fromagers, palmiers royaux, bananiers, pachiras, fougères, anthuriums, calathéas |
| Prairie | quelques endroits plus secs | palmiers et lataniers épars, bosquets, fleurs |
| Savane | rares terres sèches | acacias, lataniers, herbes hautes, agaves |
| Mangrove | rivages humides | palétuviers, jusque dans l'eau |
| Falaise | côtes à pic, pentes raides et sommets | une seule paroi de roche, qui suit la côte, plonge dans la mer et rejoint l'herbe en douceur ; blocs tombés à son pied, buissons ; elle s'ouvre devant une route ou un bâtiment |
| Plage | le reste du rivage | sable clair, mouillé au bord de l'eau, dont le bord est une courbe ; cocotiers, blocs de roche, bois flotté |

- Les montagnes attrapent la pluie : leurs pentes sont plus vertes que la plaine, et leurs sommets sont de roche nue.
- Les arbres couvrent tout, plaines comprises. Seules restent libres la place d'un port et celle d'un gisement.
- Les arbres ne tombent que sous la hache d'une scierie, à la place d'un bâtiment, ou sous les boulets.

### Navires

- Chaque faction a son type de navire. Il donne au navire amiral toutes ses valeurs, et à tous les autres leur temps d'abordage. Les Anglais, hors du prototype, ont la frégate.

| | Frégate (Français) | Galion (Espagnols) | Brigantin (Pirates) |
| --- | --- | --- | --- |
| Coque | 150 | 180 | 120 |
| Vitesse, sans canon | 16 | 12,8 | 18,4 |
| Manœuvre | 35 % de mieux | 25 % de moins | 10 % de mieux |
| Canons, au plus | 15 | 15 | 15 |
| Recharge d'un flanc | 5 s | 5,75 s | 5 s |
| Contact pour aborder | | | 1,75 s |
| Cargaisons | 1 | 2 | 1 |

- Un navire capturé garde son type : le pirate gagne un galion lent et solide, ou une frégate, à ses couleurs. Il aborde alors avec le temps de contact de ce type, 5 secondes.
- Dans des combats simulés à un contre un, la frégate bat souvent le brigantin, le brigantin bat plus souvent le galion et le galion bat plus souvent la frégate, sans qu'aucun ne gagne à chaque fois.
- Un navire amiral mesure 9,4 unités de long et 3 de large, voiles et beaupré compris. Les autres suivent la taille de leur modèle : 32 % pour une barque de pêche, 64 % pour un petit navire, 88 % pour un baleinier, 95 % pour une frégate, 108 % pour un galion, 125 % pour un vaisseau de ligne. Il garde 11 unités avec les côtes : il ne touche ni la terre ni les pontons.
- **Ancre** : à moins de 60 unités d'une côte, un bouton de la barre, absent au large, jette l'ancre, en 3 secondes. Le navire s'arrête, ne tangue presque plus et replie ses voiles, et son ancre de bâbord descend au bout de sa chaîne : tous ceux qui le voient le savent. Une fois l'ancre au fond, ses canons ont 10 points de chance de toucher de plus. Il tire et se défend normalement.
- Pour repartir, il lève l'ancre en 6 secondes, sans bouger et sans cet avantage. Tout ordre qui le fait partir la lève, et il part ensuite sans autre ordre. Rien ne la jette à la place du joueur. Un radeau et une barque de pêche n'en ont pas.
- **Évitement** : un navire en route change un peu de cap avant d'en toucher un autre, puis reprend sa route. Il prévoit 6 secondes à l'avance et contourne aussi les navires à l'arrêt. Face à face, chacun s'écarte sur tribord ; quand deux routes se coupent, celui qui voit l'autre à tribord passe derrière.
- Il ne s'écarte jamais vers une côte, ni de sa cible, ni de celui qui le poursuit. Il ignore un navire que son joueur ne voit pas : son détour ne peut pas le trahir.
- Deux navires ne se traversent pas. Si leurs coques se touchent quand même, elles se repoussent et glissent l'une contre l'autre, sans dégâts. Un groupe se range avec 18 unités entre deux navires.
- Ordres de RTS : clic pour se déplacer ou attaquer.
- Un rectangle ou Maj + clic choisit plusieurs unités : navires et soldats ensemble.
- Un clic droit s'adresse à tout le groupe. À terre, les soldats marchent et les navires restent où ils sont, sauf ceux qui ont des soldats à débarquer. En mer, seuls les navires partent. Sur un navire du joueur, l'unité la plus proche embarque et les autres restent à terre.
- Plusieurs unités de soldats envoyées au même endroit s'y rangent côte à côte, avec 5 unités d'écart.
- Un navire a une place de cale, deux pour un galion, quatre pour un baleinier, et peut porter un explorateur. Une place contient 1 cargaison, ou 4 de bois, de pierre ou de nourriture. Elle ne mélange pas deux ressources. Chaque cargaison vendue compte ; à l'abordage, c'est chaque place occupée.
- **Échange** : avec un navire sélectionné, le curseur devient deux flèches au-dessus d'un port du joueur. Un clic droit y envoie le navire, qui reste à quai jusqu'à son prochain ordre. À son arrivée, une interface montre le stock du port et la cale. Un clic sur une ressource la fait changer de côté, Maj + clic en déplace tout ce qui tient, et un bouton dépose tout.
- Les onze ressources voyagent, dans tous les camps : c'est ainsi qu'on ravitaille une autre colonie. Le port garde le bois de sa première scierie et refuse ce qui dépasse la limite de son stock.
- Un clic sur une ressource épuisée que le port produit fait attendre le navire : il charge les prochaines jusqu'à être plein, ou repart avant sur ordre.
- L'interface se ferme quand le navire part ou coule, ou avec sa croix. S'il y a plusieurs navires à quai, un bouton par navire choisit la cale montrée.
- Tout le monde voit ce que porte un navire en vue.
- Une cale qui n'est pas vide réduit la vitesse de 25 %.
- Chaque navire neuf reçoit un nom propre à sa civilisation. Son propriétaire peut le changer, en 20 caractères au plus, sauf pendant un voyage. Tous ceux qui voient le navire peuvent lire son nom. Rien n'est écrit au-dessus d'un navire : son nom, sa classe, son niveau et ce qu'il a de particulier se lisent en passant la souris dessus, à soi comme à l'ennemi, et sa barre de coque, le nombre de ses cargaisons et la couronne d'un navire amiral ne se montrent qu'à ce moment. Un navire capturé garde le sien.
- Un navire gagne 1 point d'expérience par cargaison exportée, par navire coulé et par navire abordé. La chasse en rapporte aussi : voir « Baleines ». Niveau 2 à 2 points, niveau 3 à 5 points : 10 % de vitesse en plus à chaque niveau. Le niveau 3 est le dernier, sauf pour un baleinier.
- Le tir fatal d'un navire lui donne le point ; celui d'un port n'en donne à personne.
- Tous voient le niveau d'un navire, son propriétaire voit aussi son expérience. Il les garde en Europe et s'il est capturé.

### Petits navires et classes

- Un port ne construit que le petit navire de son camp : **goélette** pour les Français, **chébec** pour les Pirates, **patache** pour les Espagnols. Les Anglais auront l'aviso. Un navire de secours est aussi un petit navire.
- À 3 points d'expérience, il choisit une des quatre classes à moins de 55 unités d'un de ses ports, contre 3 bois, 2 pierres et 1 toile. Le choix est définitif. Il garde son nom, son expérience, son niveau et ses modules ; la coque en plus arrive aussitôt.
- La barre du navire dit combien de points il manque, puis montre les quatre classes avec leur prix et leur effet.
- Un baleinier monte jusqu'au niveau 7 : 2, 5, 9, 14, 20 et 27 points d'expérience. Au-delà du niveau 3, son niveau ne le rend plus plus rapide, mais il augmente toujours sa chance de harponner.
- À chaque niveau gagné, y compris avant de devenir baleinier, il choisit une amélioration : **Grande cale**, 1 cargaison de plus ; **À contre-vent**, 10 % de vitesse de plus ; **Tuer Willy**, 10 points de chance de harponner de plus. Le choix est gratuit, se fait en mer et reste acquis, même capturé. On peut reprendre la même : elles s'additionnent. Les modules restent à part.

| | Petit navire | Frégate | Galion | Vaisseau de ligne | Baleinier |
| --- | --- | --- | --- | --- | --- |
| Coque | 90 | 150 | 202 | 240 | 142 |
| Vitesse, sans canon | 20 | 18,4 | 12,8 | 10,4 | 16 |
| Manœuvre | 20 % de mieux | 35 % de mieux | 20 % de moins | 40 % de moins | normale |
| Canons, au plus | 5 | 15 | 15 | 30 | 0 |
| Recharge d'un flanc | 5 s | 4 s | 5 s | 8 s | 5 s |
| Cargaisons | 1 | 1 | 2 | 1 | 4 |

- Les quatre classes sont ouvertes à tous les camps.
- Un navire abordé garde son type et sa classe. Au-dessus d'un gros navire, tous lisent sa classe.
- Dans des combats simulés à un contre un, le galion bat plus souvent la frégate, le vaisseau de ligne bat le galion, et la frégate bat le baleinier. Ces combats se jouent avec tous les canons d'office, à courte portée : aucune classe ne bat alors le vaisseau de ligne, mais les autres, bien plus rapides, peuvent le fuir.
- Le navire amiral n'a pas de classe : il garde son type et ses règles.
- Chaque petit navire et chaque classe a son modèle, reconnaissable à sa silhouette : deux voiles en pointe pour l'aviso, deux mâts pour la goélette, trois voiles latines pour le chébec, un grand mât carré et un artimon pour la patache ; coque noire à trois bandes ocre, une par rangée de canons, haute poupe à galeries dorées et voiles d'étai pour le vaisseau de ligne ; des chaloupes, des fourneaux qui fument et un canon à harpon pour le baleinier. Les voiles des pirates sont noires et trouées, avec un crâne sur deux sabres gris clair sur celles du milieu, navires capturés compris.
- La frégate a des voiles de lin brut très gonflées, deux voiles carrées au bout du beaupré, un foc, une large bande claire le long des canons, un liseré à la couleur du camp et une figure de proue dorée.
- Un modèle sert à tous les camps : `ShipModels` lui donne au vol la coque, les voiles et le pavillon du sien. Un navire abordé garde donc sa forme et change de couleurs.

### Améliorations de combat

- À chaque niveau gagné, un navire qui n'est pas un baleinier choisit une amélioration, comme le baleinier choisit les siennes. Le choix est gratuit, se fait en mer et reste acquis, même capturé. On peut reprendre la même. Les modules restent à part ; la barre les propose une fois les améliorations choisies.

| Amélioration | Effet |
| --- | --- |
| Tir rapide | recharge des canons 15 % plus courte |
| Poudre généreuse | 10 points de chance de toucher de plus, à 24 unités ou moins |
| Balistique | 10 points de chance de toucher de plus, au-delà de 24 unités |

- Les points s'ajoutent à la chance finale, même hors de la bonne distance d'un canon. La portée ne change pas.
- Un petit navire devenu baleinier garde les améliorations déjà choisies, et prend celles du baleinier ensuite.

### Modules

- Un navire a deux emplacements : un dès le premier niveau, un au niveau 2. Pour chacun, le joueur choisit entre deux modules. Le choix est définitif, sauf dans un arsenal royal ; un module en retard se choisit avant le suivant.
- Le choix se fait à moins de 55 unités d'un de ses ports, dans la barre du navire, avec le prix et l'effet affichés. Le module est posé aussitôt, payé avec le stock du port le plus proche.

| Niveau | Module | Effet | Prix |
| --- | --- | --- | --- |
| 1, marchands | Grande cale | 1 cargaison de plus, 10 % moins rapide | 3 bois, 1 pierre |
| 1, pirates | Grappins | 10 points de chance de plus à l'abordage | 2 bois, 1 pierre |
| 1 | Voiles renforcées | 15 % plus rapide | 1 bois, 1 toile |
| 2 | Coque doublée | 25 % de coque en plus, ajoutée aussitôt | 4 bois, 2 pierres |
| 2 | Grand gouvernail | vire 40 % plus vite | 2 bois, 1 toile |

- Les effets s'ajoutent à ceux du type et du niveau. Les voiles renforcées se voient : un grand foc à la proue.
- Un navire capturé garde ses modules. S'il lui reste un emplacement, le pirate choisit parmi les siens.

### Canons

- Chaque camp fabrique deux sortes de canons, une bonne de près, une bonne de loin.

| Camp | Courte portée | Longue portée |
| --- | --- | --- |
| Pirates | Pierrier | Sacre |
| Espagnols | Pedrero | Culebrina |
| Français | Canon de 24 livres | Grande couleuvrine |

- **Fabriquer** : dans le menu du chantier naval, par lots de 5, en 15 secondes. Un lot coûte 1 bois et 1 pierre à courte portée, 1 bois et 2 pierres à longue portée. Six lots au plus attendent leur tour. Les canons finis restent dans ce port, sans prendre de place dans son stock.
- **Équiper** : un navire à moins de 55 unités d'un port qui a un chantier naval embarque ou débarque ses canons aussitôt, gratuitement, depuis la barre du navire. Maj + clic déplace tout ce qui tient. Un canon débarqué rejoint la réserve de ce port. Un navire peut mélanger les deux sortes.
- Sans chantier naval, on ne fabrique ni n'équipe. S'il est détruit, les lots en cours attendent qu'il soit rebâti.
- Chaque canon à bord ralentit le navire de 0,4 % : 2 % pour un petit navire plein, 6 % pour une frégate, 12 % pour un vaisseau de ligne.
- Un navire construit sort **sans canon ni munition**. Le navire amiral, les navires de secours, marchands, d'escorte et sans joueur arrivent avec tous les leurs, à courte portée, et une soute pleine de poudre et de boulets pleins. Le navire amiral garde ses canons quand il est reconstruit.
- Un baleinier ne porte aucun canon : ceux d'un petit navire qui le devient restent au port, avec ses boulets. Sa poudre est perdue.
- Un navire capturé garde ses canons et sa soute, même s'ils viennent d'un autre camp. Un port pris garde sa réserve, mais perd les lots en fabrication.
- **Pierrier** : il vise l'équipage. Son boulet fait 20 % de dégâts en moins, mais trouble l'équipage touché, qui tire et aborde moins bien : 8 % par boulet, 50 % au plus. Il s'en remet en 6 secondes environ.
- Qui voit un navire connaît ses canons. Seul le propriétaire d'un port sait ceux qu'il garde ou fabrique, et si son équipage est troublé.

### Munitions

- Chaque boulet tiré coûte un boulet et une charge de poudre. Les deux sont dans la **soute à armement**, qui ne prend pas de place dans la cale : 20 boulets et 20 charges pour chaque canon que le navire peut porter, donc 100 pour un petit navire, 300 pour une frégate, 600 pour un vaisseau de ligne.

| Boulet | Dégâts de près | Au bout de la portée | Un lot de 100 |
| --- | --- | --- | --- |
| Plein | normaux | normaux | 1 pierre |
| Chaîné | 60 % de plus | 60 % de moins | 1 bois, 1 pierre |

- Les deux se valent à la moitié de la portée du canon : 18 unités pour un canon court, 40 pour un long.
- **Fabriquer** : les boulets se font au chantier naval, dans la même file que les canons, et restent dans la réserve du port.
- **Embarquer** : à moins de 55 unités d'un port qui a un chantier naval, 50 boulets par clic, ou tout ce qui tient avec Maj. Ils se débarquent de même.
- **Poudre** : 1 poudre noire donne 100 charges, prise dans le stock de ce port. S'il n'en a plus, le joueur paie la même charge 2 bois et 2 pierres : sans poudrière, il n'est jamais bloqué, mais ce port paie deux fois plus.
- Le joueur choisit le boulet que tirent ses navires, dans leur barre. Quand il n'y en a plus, ils passent à l'autre.
- S'il manque des munitions pour tous les canons, seuls les premiers tirent. Un navire qui a un ennemi à portée mais plus de quoi tirer prévient son propriétaire, une fois. Ce qui manque est en rouge dans sa barre.
- Seul le propriétaire connaît la soute d'un navire et la réserve d'un port.

### Europe

- Le navire chargé d'un joueur marchand qui franchit le bord Europe marque ses points à la sortie de la carte.
- Il disparaît 60 secondes, intouchable, et compte toujours dans la flotte.
- Le joueur choisit son point de retour sur le bord Europe, trop long pour être surveillé par un seul navire.
- Il revient avec un explorateur, sauf s'il en avait déjà un.

### Réparation

- Près d'un de ses ports (55 unités), un navire se répare tout seul et gratuitement, mais très lentement : environ 12 minutes pour la coque d'une frégate.
- Sur ordre, il rejoint le port allié le plus proche et s'y répare en 5 points par seconde. 1 bois répare 50 points de coque, pris dans le stock de ce port. Le prix ne demande pas encore de toile.
- Le prix de la remise à neuf est affiché avant l'ordre. Le bois se paie au fur et à mesure : une réparation interrompue ne coûte que ce qui a été réparé. Le reste d'un bois entamé sert à la réparation suivante.
- Plus de bois : la réparation payante s'arrête, la gratuite continue.

### Explorateurs

- Fonder un port prend 10 secondes sur un emplacement libre. Le premier qui commence le réserve.
- Tout le chargement du navire fondateur entre dans le stock du nouveau port, même au-delà de sa limite. Ensuite, la colonie vit de ses exploitations et de ce que d'autres navires lui apportent.
- Fonder avec une cale vide est permis. Le joueur en est prévenu dès l'ordre, avant que le navire n'arrive.
- Limite de ports atteinte : l'explorateur reste à bord.
- Navire coulé : l'explorateur et la cargaison sont perdus.

### Combat

Coque de base : 150, puis selon le type de navire. Le joueur choisit la cible et la place de ses navires ; **leurs canons rechargent seuls et tirent selon leur attitude de tir**.

- **Attitude de tir** : chaque navire a la sienne, réglée dans la barre du bas pour un navire ou un groupe.
  - **Feu à volonté**, celle d'un navire neuf ou capturé : il tire dès qu'il peut sur tout navire hostile ou neutre à portée, ou à défaut sur une baleine en surface. Il épargne celui que son joueur aborde et le galion que son joueur protège.
  - **À mon commandement** : il ne tire que sur ordre : bouton « Feu ! » ou touche F. Chaque ordre fait partir une fois les flancs chargés qui ont une cible.
  - **Cessez le feu** : il ne tire jamais, même attaqué ou envoyé sur une cible.
  - Seul son propriétaire connaît ce réglage. Il reste pendant un voyage. Les navires d'un joueur absent tirent à volonté, et retrouvent leur réglage à son retour.
- **Bordée** : chaque flanc tire à son tour, dès qu'il est chargé et que l'attitude de tir le permet, sur la cible désignée par le joueur ou, à défaut, sur la plus proche de ce côté. Recharge : 5 secondes par flanc, puis selon le type de navire. Un navire en route tire aussi.
- **Angles morts** : un flanc ne tire que dans un arc de 110° autour de son travers, comme les canons des ports. Rien ne part devant la proue ni derrière la poupe : 70° devant, 70° derrière. Un navire arrivé à sa place de combat tourne sur lui-même jusqu'à présenter un flanc à sa cible ; à l'ancre, il ne tourne pas.
- La moitié des canons, arrondie au-dessus, tire de chaque côté.
- Un navire sans canon, sans boulet ou sans poudre ne tire pas et ne peut pas recevoir l'ordre d'attaquer.
- **Chance de toucher** : chaque canon tire un boulet, et l'hôte tire au sort pour chacun. À bonne distance, 50 % au niveau 1, et 8 points de plus par niveau du navire. Hors de la bonne distance, trois fois moins.
- **Dégâts d'un boulet** : 3 au plus près. Ils baissent avec la distance, selon le canon et la munition.
- Un boulet manqué tombe à l'eau, tout autour de la cible, et n'abîme personne.

| Canon | Bonne distance | Portée | Dégâts de près | Au bout de la portée |
| --- | --- | --- | --- | --- |
| Courte portée | de 0 à 24 | 36 | 3 | 1,8 |
| Longue portée | de 36 à 64 | 80 | 2,4 | 1,8 |

- La chance se lit avant de tirer : au-dessus de l'ennemi que vise le pointeur, ou de celui qu'attaquent les navires sélectionnés. Verte à bonne distance, orange au-delà, « Hors de portée » sinon, « Angle mort » si aucun flanc ne la couvre. Pour un groupe, c'est celle du navire le mieux placé. Un navire armé et choisi montre ses deux arcs sur l'eau, jusqu'à la bonne distance.
- Un navire qui attaque se tient bord à bord avec sa cible, d'un seul côté, à la bonne distance de sa sorte de canon la plus nombreuse : environ 19 unités avec des canons courts, 58 avec des longs. Avec des boulets chaînés, il s'approche à 12 et à 50.
- Convois, corsaires, navires marchands et flotte au trésor suivent les mêmes règles.
- **À l'écran** : les canons embarqués se voient à leur place, aux sabords puis sur le pont ; un sabord sans canon reste vide, sans mantelet. Chaque bord montre ceux qu'il tire, et ceux à longue portée ont un tube plus long. Un boulet part de la bouche de chaque canon qui tire, en trois salves rapprochées ; le canon recule et fume quelques secondes, et l'équipage sert ce bord. Touché : des éclats de bois volent de la coque. Manqué : une gerbe d'eau à côté. Un boulet chaîné vole en deux boulets reliés, qui tournent.
- Seul le propriétaire voit la recharge. Qui voit le tireur voit la fumée sur son flanc ; qui voit la cible voit les boulets toucher ou tomber à l'eau. Il faut voir les deux navires pour voir d'où viennent les boulets : un tireur caché le reste.
- Avec des boulets pleins, une bordée entière n'emporte jamais plus de la moitié de la coque d'un petit navire, sauf avec une compétence : un pirate a le temps d'aborder.

### Abordage

- Réservé aux pirates, aux corsaires français qui ont une lettre de marque et aux baleiniers de tous les camps : cible sous 50 % de coque, puis 5 secondes de contact, 1,75 seconde pour un brigantin. Une séparation remet le compte à zéro.
- **Chance de réussir** : au bout du contact, l'hôte tire au sort. 50 % à niveau égal, 10 points de plus ou de moins par niveau d'écart entre les deux navires, 15 de plus pour un pirate, 15 de moins pour un baleinier. Les Grappins, les Crochets d'abordage et un équipage reposé en ajoutent. Jamais moins de 5 % ni plus de 95 %.
- Elle se lit avant l'ordre, sous la chance de toucher, au-dessus de l'ennemi que vise le pointeur.
- **Raté**, l'équipage est repoussé : le navire garde son ordre, se tient à distance de tir et recommence après 15 secondes. La cible ne perd rien, les baleinières rentrent sans perte. Les deux joueurs l'apprennent, et seul celui qui aborde lit sa chance.
- Un baleinier aborde avec ses baleinières, sans s'approcher. Il les envoie à 30 unités, s'arrête à 20, et elles rament 5 secondes avant le temps de contact. Il lui en faut au moins une en état ; il ne peut pas aborder pendant qu'il dépèce une baleine.
- Cet abordage échoue si la cible s'éloigne à plus de 40 unités, ou si une de ses bordées touche les baleinières : 15 % de chance pour chaque bordée tirée de leur côté. L'une d'elles chavire alors : elle se repêche et se répare comme à la chasse. Changer d'ordre les rappelle sans perte.
- Un clic droit d'un baleinier sur un ennemi l'aborde ; avec Ctrl, il l'attaque pour le couler. Dans un groupe, ceux qui ne peuvent pas aborder attaquent. Tous ceux qui voient les deux navires voient les baleinières.
- Le navire capturé rejoint la flotte de celui qui l'a pris avec sa coque actuelle et son explorateur. Chaque cargaison est convertie en points.
- Flotte pleine : les points sont marqués et le navire est sabordé. Les points comptent d'abord : s'ils ouvrent un palier, le navire est gardé.

### Navire amiral et radeau

- Le premier navire d'un joueur est son **navire amiral** : frégate, galion ou brigantin selon son camp. Tous le reconnaissent à sa grande flamme, et à sa couronne en passant la souris dessus.
- Il ne quitte jamais la partie. Coulé ou abordé, il devient un **radeau** au même endroit et garde sa place dans la flotte.
- Il perd sa cargaison et les soldats à bord. Ses modules restent dans son épave. Il garde son nom, son expérience, son niveau et son explorateur.
- Abordé, il rapporte les mêmes points qu'un autre navire, mais ne change pas de camp.
- Le radeau avance de 5 unités par seconde, sans effet du niveau. Navires, ports et soldats ne peuvent pas l'attaquer. Il ne tire pas, n'aborde pas et ne porte ni cargaison ni soldats. Avec un explorateur, il peut fonder un port.
- À moins de 55 unités d'un de ses ports, il se reconstruit : 60 secondes pour 3 bois et 1 pierre, payés à l'ordre. Sans payer, il se reconstruit aussi, en 240 secondes : un joueur ruiné n'est jamais bloqué. Loin d'un port, le travail attend sans rien perdre. Ces durées sont divisées par 3 dans une partie d'essai.

- **Épave** (celle du navire amiral, à ne pas confondre avec les « Épaves à explorer ») : elle marque l'endroit de la destruction, tant qu'il reste des modules à y reprendre. Une seule par joueur : détruit de nouveau, le navire amiral perd ce que gardait l'ancienne.
- Son propriétaire la voit toujours, sur la carte et par une croix sur la minimap. Les autres la voient à portée de vue ; ils ne peuvent ni la piller, ni savoir ce qu'elle garde.
- Reconstruit, le navire amiral reprend ses modules en s'arrêtant 5 secondes à moins de 15 unités d'elle. Chacun retrouve son emplacement. Un module posé entre-temps au même emplacement est remplacé, sans remboursement.

### Épaves à explorer

- De vieux navires échoués attendent en mer dès le début, trois par joueur, à 210, 290 et 370 unités de son port de départ. Chacun en a donc autant, aux mêmes distances, et jamais plus près d'un adversaire. Leur place est tirée au sort à chaque partie.
- On les découvre en explorant : le joueur retient celles qu'il a vues, sur la carte et par un losange sur la minimap.
- Un navire arrêté à moins de 15 unités, avec de la place dans sa cale, l'explore en 10 secondes. L'avancement s'affiche au-dessus d'elle. S'il part avant la fin, tout est à refaire. Le premier arrêté garde la main tant qu'il reste.
- Elle garde de 1 à 3 cargaisons tirées au sort : bois, pierre, nourriture, or ou épices. Elles vont dans la cale. Ce qui n'y tient pas reste dans l'épave, pour un autre voyage ou pour un autre joueur.
- Vidée, elle disparaît et ne rapporte plus rien à personne. Un adversaire ne l'apprend qu'en revenant la voir. Les navires neutres n'y touchent pas.

### Navire de secours

- Un joueur sans aucun navire en reçoit un d'Europe, avec un explorateur.
- Un joueur qui n'a plus aucun port, ni explorateur sur un navire, ni navire en Europe, en reçoit un aussi, même au-delà de sa limite de navires : il peut toujours fonder un port et revenir. Sans aucun port, ce navire apporte aussi les 2 bois d'une scierie.
- Jusqu'à son arrivée dans un port allié, il est invulnérable et ne peut pas attaquer.
- Il ne rapporte jamais de point s'il est capturé.

### Brouillard de guerre

- La minimap est une montre à gousset propre à la faction jouée, avec ses armoiries : trois fleurs de lys, croix de Bourgogne ou blaireau pirate. Celle des Indigènes est un anneau de bois et de corde, surmonté de leur soleil. C'est aussi une boussole : son haut est toujours celui de l'écran, la carte et les quatre points cardinaux tournent avec la vue, et les lettres restent droites. Le N est rouge. Les quatre coins de la carte passent sous la lunette : un navire qui s'y trouve se montre au bord du cercle.
- La carte se découvre en explorant. Elle est une carte au trésor, sur la mer comme sur la minimap, avec trois états :
  - **jamais vu** : du parchemin vierge, avec des vagues dessinées, le blaireau, « Terre inconnue » ou un serpent de mer. Les îles, les gisements, les ports et leurs emplacements y sont cachés ;
  - **déjà vu** : dessiné à l'encre sur le parchemin ;
  - **à portée de vue** : en couleurs, avec un bord à l'encre.
- Un endroit se découvre dès qu'il est à portée de vue d'un navire, d'un port ou de soldats à terre du joueur, et le reste pour toute la partie. Un joueur qui se reconnecte redécouvre la carte.
- La découverte ne change aucun ordre : un navire peut partir vers l'inconnu.
- Les navires, soldats et charrettes ennemis ne sont visibles qu'à portée de vue d'un navire, d'un port ou de soldats à terre du joueur.

### Sillage

- Un navire en route laisse une **trace** qu'on peut remonter pour le traquer. Vide, elle dure 20 secondes ; chargé, 60 secondes, et elle est deux fois plus large.
- Des rides en V montrent le sens de la marche, et la trace pâlit en vieillissant.
- Un joueur ne reçoit que les morceaux à portée de vue de ses navires et de ses ports. Ils ne disent ni quel navire les a laissés, ni à qui il est, ni où il se trouve maintenant.
- Une tempête efface les traces qu'elle recouvre.

### Vent

- Un seul vent souffle sur toute la carte, le même pour tous. L'hôte le calcule.
- Il change de cap toutes les 90 secondes, en tournant peu à peu pendant 15 secondes, de 45 à 144 degrés d'un côté ou de l'autre. Ces durées sont divisées par 3 dans une partie d'essai.
- Un navire va 25 % plus vite vent arrière et 25 % moins vite vent de face. Entre les deux, l'effet suit l'angle ; vent de travers, il est nul.
- L'effet se multiplie avec tout le reste : tempête, cale pleine, niveau et modules. Même dans une tempête, c'est le vent de la mer qui compte pour cet effet.
- **Dérive** : un petit navire sans canon, sans cargaison et sans soldats dérive avec le vent quand il est à l'arrêt en mer, à 0,6 unité par seconde. Un seul canon ou une seule cargaison le retient. Il ne tourne pas, et un ordre le remet en route.
- À moins de 55 unités d'un de ses ports ou de 30 unités d'une côte, il est au mouillage et ne dérive pas : le vent ne le pousse jamais à terre. Un navire qui se répare, aborde ou se fait aborder ne dérive pas non plus.
- L'aiguille rouge de la minimap, fine, traverse toute la carte et montre où il pousse, dans le sens de l'écran. La souris sur le boîtier dit l'effet du vent et les secondes avant qu'il tourne. Personne ne connaît d'avance son prochain cap.
- Chaque camp a un seul drapeau, sur ses navires, ses ports, son fort et ses bâtiments : croix de Saint-Georges pour les Anglais, trois lys d'or sur bleu pour les Français, croix de Bourgogne rouge sur or pour les Espagnols, crâne et deux sabres sur noir pour les pirates.
- Voiles, drapeaux, fumées et arbres suivent le vent. Dans une tempête, ils suivent celui de la tempête.

### Tempêtes

- Le temps alterne entre calme et gros temps. Un calme sans aucune tempête dure de 20 à 45 secondes. Un gros temps amène 1 ou 2 tempêtes, la seconde jusqu'à 40 secondes après la première.
- Une tempête vit 120 secondes : elle se **forme** pendant 30 secondes, garde sa **force** pendant 54, puis se **dissipe** en 36. Sa taille et le ralentissement suivent sa force, de 0 à 1. À pleine force, son contour va jusqu'à 135 unités de son centre et tout navire pris dedans va deux fois moins vite. À la naissance, elle a 30 % de cette taille et ne ralentit pas encore. Sous deux tempêtes, seule la plus forte compte.
- Son contour n'est pas un cercle : il change sans cesse, et son creux le plus profond arrive à la moitié du rayon. L'hôte envoie ce contour : la zone dessinée est celle qui ralentit.
- Elle avance de 4 unités par seconde et sa route s'infléchit. L'hôte calcule tout : elle est la même pour tous.
- Elle naît en mer, jamais sur un port, mais peut ensuite passer dessus. Au bord de la carte, elle se dissipe au lieu de disparaître d'un coup.
- Une tempête ne se voit qu'à portée de vue, minimap comprise : le brouillard de guerre cache ce qui en dépasse, et l'hôte n'envoie pas celles dont le joueur ne voit rien. Un navire pris dedans la voit toujours. Hors de vue, elle ralentit quand même. La mer démontée marque la zone, et devient plus visible avec la force. Les nuages s'effacent quand on zoome et s'écartent devant les navires que le joueur voit. Ils ne trahissent jamais un navire caché. Les éclairs sont du décor.
- Tout ce qu'elle croise réagit, sans rien changer aux règles, et reprend son allure normale quand elle s'éloigne. Le vent souffle dans le sens où elle avance et faiblit près du bord.
  - Navires : les voiles se gonflent, puis se replient sur leurs vergues ; les drapeaux se couchent et la coque tangue plus fort.
  - Ports et bâtiments : les volets se ferment, les lanternes s'allument, le linge et les drapeaux claquent, les palmiers plient.
  - Ouvriers, soldats et habitants : ils se courbent et se protègent la tête. Un soldat qui tire et un ouvrier qui travaille gardent leur geste.

### Jour et nuit

- Le jour et la nuit alternent, au même moment pour tous : 300 secondes de jour, 60 de crépuscule, 240 de nuit et 60 d'aurore. La partie commence en plein jour. Ces durées sont divisées par 3 dans une partie d'essai.
- La lune change de phase chaque nuit, la même pour tous : croissant, demi-lune, pleine lune, demi-lune, puis on recommence. Plus elle est pleine, plus la nuit est claire et plus la colonie est éclairée. La lune se reflète dans la mer avec sa phase, déchirée par les vagues, et un chemin de lumière descend vers le joueur. Ce reflet a sa place sur la mer, une tous les 130 unités environ : la vue passe dessus sans l'emmener, et il s'efface vu de très haut. Elle ne change que la lumière : la portée de vue est la même toutes les nuits.
- La nuit, la lune éclaire la mer, l'écume luit, et les lanternes et les fenêtres éclairent les ports et les navires. Un navire porte des lanternes sur ses deux bords : on en voit au moins deux, quel que soit son cap. Chaque groupe d'ouvriers ou de soldats porte une lanterne. Le parchemin du brouillard s'assombrit, sauf près de ce qu'on voit.
- En pleine nuit, chacun voit deux fois moins loin : 65 unités pour un navire, 85 pour un port, 30 pour des soldats. La vue baisse peu à peu pendant tout le crépuscule et revient pendant toute l'aurore. Un phare garde sa portée tant qu'il est allumé et a de l'huile : voir « Phares ». Les bâtiments n'ont pas de vue à eux : c'est celle de leur port.
- Personne ne vise ce que son joueur ne voit pas : des canonniers, qui portent à 35, ne tirent alors pas à plus de 30, et une poursuite s'arrête là où la cible a disparu.
- Le crépuscule est orangé, puis violet. L'aurore est rose, puis dorée, et le soleil revient de l'autre côté. Environ deux jours sur cinq, l'or près du plein jour est plus vif.
- **Ambiance** : un décor, qui ne change ni la vue, ni la vitesse, ni les combats. L'hôte tire un nombre au début de la partie ; les heures et les lieux s'en déduisent, les mêmes pour tous.
  - **Brume** : environ un matin sur trois, dans quelques coins de la carte. Elle reste au ras du sol et de l'eau, et disparaît avant le plein jour.
  - **Averse** : environ un jour sur trois, une seule fois, dans une partie de la carte. Ce n'est pas une tempête, et elle s'efface là où il y en a une.
  - **Lucioles** : environ une nuit sur deux, près des arbres encore debout.
- Une annonce prévient à la tombée de la nuit et à l'aurore. Un petit cadran peint à l'huile, accroché à la montre de la minimap, montre le soleil le jour et, la nuit, la lune dans sa phase : l'un se couche derrière la mer quand l'autre se lève. La souris dessus dit le temps avant la nuit ou le plein jour.
- La vitesse et la force des tirs ne changent pas.

### Déconnexion

- Joueur invité : la partie continue, ses navires s'arrêtent et tirent à volonté. Il peut revenir et reprendre sa civilisation.
- Hôte : la partie s'arrête pour tous, avec un message clair.

### Rendu peint

- Les îles sont peintes à l'huile : couleurs en touches couchées le long des formes, relief du pinceau, lumière chaude. La mer garde ses couleurs et ses vagues, sous de longues touches ondulées.
- L'herbe fait exception : de grandes masses de verts francs, où le pinceau se voit à peine. Les routes sont claires et chaudes, pour s'en détacher.
- Les arbres et les plantes restent nets. Chaque arbre a sa nuance, une cime au soleil et un trait d'encre qui le détache de ses voisins.
- Quand on zoome, le pinceau s'efface : le sol montre ses brins et ses grains, avec des herbes, des fleurs, des cailloux et du bois mort. La mer ne montre plus que ses vraies vagues, sans touches. Ces détails du sol sont du décor : rien n'y pousse sous un bâtiment.
- L'écume et la trace d'un navire laissent voir les vagues au travers.
- Navires, bâtiments et animaux restent nets, cernés d'un trait d'encre fin. Ouvriers et soldats restent nets, sans trait : à leur taille, il les noircirait.
- Les touches gardent la même taille à l'écran à tous les zooms, et restent collées au décor quand la caméra se déplace, et tournent avec elle.
- L'écran de lancement a le même rendu.

### Style cartoon

- Une case du salon, décochée par défaut et réservée à qui joue les Indigènes, donne un décor dessiné : aplats aux bords nets et trait d'encre, comme les bâtiments indigènes. Chaque joueur choisit pour lui seul, avant la partie ; les règles et l'écran des autres ne changent pas. Les autres camps n'ont pas encore leurs dessins : pour eux, la case est grisée et tout reste réaliste. Le jeu retient ce choix. L'écran de lancement, qui montre leurs navires, est toujours réaliste.
- Chaque arbre, plante ou rocher est un dessin toujours tourné vers la caméra. Il pousse, tombe, repousse et plie dans la tempête aux mêmes places que dans l'autre style, et ne projette pas d'ombre.
- Le sol garde les mêmes terrains, en aplats. Les montagnes et les falaises montrent une roche dessinée : des blocs à facettes en trois tons, fissurés et cernés d'encre. Les repeints de l'image s'arrêtent ; seul reste le trait d'encre des navires et des bâtiments.
- Les gisements sauvages sont dessinés aussi : pieds de maïs aux épis dorés, blocs de pierre claire, touffes à baies rouges pour les épices, roche sombre veinée d'or, terriers et pistes du gibier.
- Baleines, dauphins et poissons sont dessinés aussi, avec les tailles, les nages et les souffles de l'autre style. Les cicatrices et les vieux harpons d'une baleine expérimentée se voient pareil, et une baleine amarrée garde son dessin pendant le dépeçage. Un banc de poissons est d'une seule espèce parmi trois : verte, orange ou bleue.
- Le blaireau dessiné est presque deux fois plus grand. Il trotte ; à chaque arrêt, il creuse ou se dresse en montrant les dents.
- Cerfs, moutons, mouettes et aras, exploitations, navires, bâtiments, ouvriers et soldats des autres camps gardent leur modèle réaliste pour l'instant.

### Écran de lancement

- Pendant le chargement, l'emblème et le titre du jeu, à la place du logo de Godot.
- Puis un décor animé, fait avec les modèles du jeu : un navire pirate fait le tour d'une île habitée, suivi au ras de l'eau, avec d'autres navires, des mouettes, des dauphins et des nuages. Il tourne sans fin et ne lance aucune partie.
- Par-dessus : le titre, **Héberger une partie**, **Rejoindre** avec l'adresse de l'hôte, et **Quitter**. Les boutons répondent dès la première seconde.
- Le décor s'arrête en entrant dans le salon.

## Technique

- **Godot 4**, version stable fixée par le socle, code en GDScript typé.
- **L'hôte fait autorité.** Il calcule la partie ; les clients envoient des `Order` et affichent leur `PlayerView`. Une partie seul passe par le même chemin.
- **Simulation séparée de l'affichage.** Elle tourne sans écran, à pas fixe, et ne dépend ni des scènes ni du réseau.
- **Un seul point d'entrée**, qui sert aussi de point de test : soumettre un `Order`, avancer le temps, lire la `PlayerView` et les événements.
- **Le brouillard se calcule chez l'hôte** : un client ne reçoit jamais la position d'un navire caché.
- **Un seul fichier de réglages**, `Balance`, pour toutes les valeurs de ce document.
- **Connexion** par adresse IP, avec Tailscale.
- **Distribution** : un `.exe` Windows.

## Tests

- GdUnit4, sans écran, lancés par GitHub Actions sur chaque PR, en six lots simultanés (`scripts/test.sh --lot 2/6`).
- Un bon test joue une situation par le point d'entrée de la simulation et vérifie ce qu'un joueur verrait, pas les détails internes.
- Les tests lisent les valeurs dans `Balance`, pour qu'un réglage changé ne casse rien.

## Hors périmètre

Anglais, parties à plus de 3 joueurs, plusieurs cartes, attaque des ports, alliances, adversaires contrôlés par l'ordinateur, relais internet, modèles 3D finaux, musique et sons définitifs.

## Précisions ajoutées à la rédaction

Ces points n'ont pas été discutés. Ce sont des choix par défaut, faciles à changer :

- Échanger demande un ordre explicite vers le port, pour qu'une escorte ne charge pas par erreur.
- Le navire vide d'un joueur marchand ne peut pas partir en Europe.
- Un navire en construction se voit sur sa cale, pour son propriétaire seulement. Il passe par quatre stades, un par quart de la durée : quille, membrures, coque, mâts et voiles.
- **Mise à l'eau** : une fois fini, le navire ne surgit pas en mer. En 8 secondes, il quitte sa cale, glisse, entre dans l'eau dans une gerbe d'écume, tangue et s'arrête au large de la cale. Jusque-là, il n'obéit pas et rien ne peut le viser ni le toucher. Tous ceux qui voient l'endroit voient la mise à l'eau ; les autres n'en savent rien.
- La cale est sur la rampe du chantier naval, dès que ses travaux commencent. Sans chantier naval, elle est à côté du port, loin des bâtiments.
- Un navire en construction ne compte pas comme un navire pour l'arrivée du secours, mais il réserve une place dans la limite de flotte.
- Un port construit un navire à la fois.
- Un joueur dont le navire de fondation s'éloigne ou coule libère l'emplacement réservé.
- Vitesse, portées, vision, réparation et tir des ports n'ont pas de valeur décidée. Repères : 90 à 120 secondes d'un port de départ au bord Europe, vision plus longue que la portée des canons.
- Deux joueurs qui atteignent le score au même instant : le score le plus élevé gagne, sinon égalité.
