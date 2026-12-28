# Jouer entre amis

Il faut un PC Windows par joueur. L'un des joueurs est **l'hôte** : la partie tourne sur son PC et s'arrête s'il quitte.

## 1. Tout le monde : récupérer le jeu

1. Télécharge `LesFreresDeLaCote.exe` sur la page [Dernière version](https://github.com/Alf256/pirate-rts/releases/tag/derniere-version). Le dépôt est privé : si la page ne s'ouvre pas, demande le fichier à un membre de l'équipe.
2. Lance-le. Il n'y a rien à installer.
3. Windows peut afficher « Windows a protégé votre ordinateur », car le fichier n'est pas signé. Clique sur **Informations complémentaires**, puis **Exécuter quand même**.

La version s'affiche en bas à droite de l'accueil. **Elle doit être la même pour tous** : le plus simple est que l'hôte envoie son fichier aux autres.

### Sous Linux, ou sans le `.exe`

Avec [Git](https://git-scm.com) et un accès au dépôt, `scripts/play.sh` lance le jeu depuis le code. On peut jouer avec un ami qui utilise le `.exe`, à condition d'avoir la même version. Elle se termine par le commit, par exemple `0.1.0+877fb0c` :

```sh
git fetch
git switch --detach 877fb0c
scripts/play.sh
```

Pour revenir ensuite à la dernière version : `git switch main && git pull`.

## 2. Tout le monde : installer Tailscale

Tailscale relie vos PC comme s'ils étaient sur le même réseau, sans toucher à la box. Si vous êtes tous sur le même Wi-Fi, passez directement à l'étape 4.

1. Télécharge Tailscale sur [tailscale.com/download](https://tailscale.com/download) et installe-le.
2. Connecte-toi : son icône apparaît près de l'horloge.

## 3. L'hôte : inviter ses amis dans Tailscale

À faire une seule fois.

1. Ouvre la page [Machines](https://login.tailscale.com/admin/machines) de Tailscale.
2. À côté de ton PC, ouvre le menu **⋯**, puis **Share**.
3. Copie un lien d'invitation et envoie-le **en privé** : il donne accès à ton PC par le réseau. Un lien simple sert une seule fois, donc fais-en un par ami.
4. Chaque ami ouvre son lien et accepte.

## 4. L'hôte : ouvrir la partie

1. Clique sur **Héberger une partie**.
2. La première fois, le pare-feu Windows demande une autorisation. **Accepte pour les réseaux privés et publics**, car Windows peut classer Tailscale dans l'un ou l'autre.
3. Donne aux autres l'adresse affichée dans le salon. Celle de Tailscale commence par `100.`.
4. Pour essayer les bâtiments sans attendre, coche **Partie d'essai** : les attentes sont divisées par 3 et ton port commence avec 500 de chaque ressource, de quoi tout bâtir et tout améliorer, et de la place déjà dégagée autour. Tu as aussi un navire de chaque sorte, dont un **baleinier**, et des baleines tout près.
5. Pour jouer seul, ou pour remplir une place vide, coche **Avec IA**, puis choisis les camps de l'ordinateur. Décoche pour jouer sans lui.
6. Quand tout le monde a choisi sa civilisation, clique sur **Lancer la partie**.

## 5. Les autres : rejoindre

1. Entre l'adresse de l'hôte et clique sur **Rejoindre**.
2. Choisis ta civilisation et attends le lancement.

## Donner des ordres

Clique sur ton port : un **menu en cercle** s'ouvre autour de lui. C'est là que tu lis son stock, ce que tu peux bâtir, et à côté ses charrettes et ses travaux. Un clic ailleurs ou **Échap** le ferme. Sélectionne un navire ou des soldats : la **barre de commande** apparaît en bas à gauche, avec leur état et ce que tu peux faire. Sans sélection, tout disparaît. La minimap reste en bas à droite. En haut, tu vois les ressources de tous tes ports et les scores. Laisse la souris sur un bouton pour lire son effet et son prix.

- **Molette** : zoomer vers la souris, jusqu'à voir les ouvriers de près. **ZQSD**, **flèches** ou bords de l'écran : déplacer la carte. **Glisser avec le clic molette** : tourner la vue ; **N** la remet au nord.
- **F3** : mettre la partie en **pause**, pour tout le monde, puis la reprendre. N'importe quel joueur peut le faire. Pendant la pause, tu peux regarder la carte et les menus, mais pas donner d'ordre.
- **Explorer** : la carte est un parchemin vierge au départ. Envoie un navire vers l'inconnu : ce que tu as déjà vu reste dessiné à l'encre, ce qui est à portée de vue est en couleurs.
- **Nuit** : elle tombe après 5 minutes et dure 4 minutes, entre un crépuscule et une aurore d'une minute. Tout le monde voit alors deux fois moins loin, toi comme tes adversaires : c'est le moment de passer sans être vu. Les nuits de pleine lune sont plus claires que celles au croissant, mais on n'y voit pas plus loin. Le petit cadran de la minimap montre alors la lune et sa phase : laisse la souris dessus pour lire quand le jour revient.
- **Clic gauche** sur une unité, ou rectangle autour de plusieurs : sélectionner. **Maj** ajoute à la sélection. Navires et soldats se choisissent ensemble. **Clic droit** : chacun fait ce qu'il peut à cet endroit, les soldats à terre, les navires en mer.
- **Clic gauche** sur ton port, puis sur **Navire** : construire un petit navire, ou annuler. Il coûte **2 bois et 1 nourriture**, pris dans tous tes ports. Il se construit sous tes yeux, sur une cale de construction à côté du port : quille, membrures, coque, puis mâts et voiles.
- **Scierie** : bâtissez-la en premier (**2 bois**, 45 secondes). Dans le menu du port, groupe **Exploiter**, choisissez-la puis posez-la près des arbres : ceux qu'elle pourra couper s'allument. Elle les abat seule et envoie **1 bois** toutes les 2 minutes. Vos 2 premiers bois sont gardés pour elle : le jeu refuse de les dépenser autrement. Gardez-en 2 de côté : sans scierie ni bois, il faudrait en prendre aux autres. Un arbre coupé repousse au bout de **8 minutes**, sauf tout près de ce que vous avez bâti.
- **Exploiter** : au départ, tout est sauvage. Dans le menu du port, choisissez un champ (une **ferme** chez les Français), une carrière, une mine, un camp ou une plantation (**2 bois**, 45 secondes de travaux). La **molette** tourne sa maison avant de bâtir. L'exploitation **travaille ensuite seule** : sa charrette apporte une cargaison à l'entrepôt toutes les 4 minutes. Dans les champs, vous voyez vos fermiers couper les rangs, et les plantes repousser. Sa **maison** est dans la même clôture : cliquez dessus pour l'améliorer, de la petite cabane au grand manoir : chaque niveau accélère cette exploitation, jusqu'à **60 %** au niveau 5. Protégez sa route : des soldats ennemis font fuir la charrette.
- **Extensions d'une exploitation** : cliquez sur la ferme, la carrière ou la scierie, choisissez une extension dans son menu (moulin, grenier, scie à eau, école des mousses...), puis **posez-la où vous voulez** autour du domaine, comme un bâtiment. La **molette** la tourne. La clôture s'agrandit sous votre souris et s'ouvre où passe la route. Il faut un moulin avant une boulangerie. Les Français peuvent donner à leur cabane de pêcheur une **école des mousses** : les navires lancés par la colonie commencent avec de l'expérience.
- **Cabane de pêcheur** (**2 bois**, 45 secondes) : posez-la au bord de l'eau, son ponton vers le large. Elle apporte de la **nourriture** au stock de sa colonie, même sans champ, et s'améliore comme les autres exploitations. Au **niveau 3**, elle vous donne une **barque de pêche** : clic droit sur un banc de poissons, puis **H** ou le bouton **Filet** quand les deux cercles sont verts. Chaque bonne prise ajoute 1 nourriture à la colonie. Coulée, la barque se refait depuis le menu de la cabane pour 1 bois.
- **Fourrures** : chaque cargaison prend un des **6 animaux** du gisement. Il revient après **5 minutes** ; s'il n'en reste plus, les trappeurs attendent.
- **Bâtir** : clique sur le bouton du bâtiment, puis sur la carte. Le bâtiment suit la souris, cerclé de **vert** là où il tient et de **rouge** ailleurs, avec la raison. **Clic droit** ou **Échap** : renoncer. Les arbres à cet endroit tombent aussitôt. Des **charrettes** portent ensuite les ressources par la route, une à la fois, et le bâtiment monte à mesure : fondations, charpente, murs, toit. Un port a **2 charrettes de chantier** au départ, une de plus à chaque niveau. À côté du menu, tu vois celles qui sont libres ou occupées, puis une ligne par chantier dit ce qui est arrivé, puis le temps qui reste. Si des soldats attaquent une charrette, elle fuit et le chantier attend.
- **Agrandir** : dans le menu du port, ajoutez-lui un **entrepôt** (stock plus grand), un **chantier naval** (canons, et navires plus rapides à construire) ou un **Fort** (canons, et soldats des Français et des Espagnols). Leur place est toute trouvée. Le Fort transforme le port lui-même : recrutez et armez vos soldats dans son menu, groupe **Soldats**.
- **Tour** : un canon de plus.
- **Fabriquer** : la distillerie fait du rhum, l'atelier de la toile et la poudrière de la poudre noire, avec le stock du port. À côté du cercle, une ligne par ressource dit quand la prochaine est prête, ou ce qui manque. **Clique** dessus pour arrêter ou reprendre, ou fais-le depuis le menu de l'atelier. Le rhum s'exporte ; la toile et la poudre équipent tes navires, et la poudre sert aussi à recruter des soldats.
- **Bâtiments uniques** : ton camp est seul à pouvoir bâtir les siens. Si tu prends le port d'un autre, les siens te servent.
  - **Français** : la **maison des fourrures** les fait payer plus cher en Europe. L'**arsenal royal** vend les modules moins cher et permet d'en **changer un déjà posé** : amène le navire près de son port et sélectionne-le.
  - **Espagnols** : la **mission** accélère la récolte de l'or. Avec l'**hôtel des monnaies**, **1 or remplace 2 ressources qui te manquent** dans un prix ; le bouton montre ce que tu vas vraiment payer.
  - **Pirates** : le **phare des naufrageurs** est leur phare, et il ralentit de 20 % les navires ennemis proches : bâtis-le près d'un passage.
- **Routes et charrettes** : une route relie votre **entrepôt** (ou votre port) à chaque bâtiment et à chaque exploitation, jusqu'à l'ouverture de sa clôture. Une charrette apporte les ressources aux ateliers, au chantier naval et là où l'on recrute, et le travail commence à son arrivée : bâtissez près de l'entrepôt. Des soldats ennemis la font fuir pendant 1 minute.
- **Comptoir commercial** (Français et Espagnols, **3 bois et 2 pierres**) : la métropole y commande 2 à 4 cargaisons. **Accepter** les met de côté ; un navire marchand vient d'Europe les chercher et te laisse **plus d'or** que tu n'as donné de cargaisons. **Refuser** en amène une autre après une minute. Chaque colonie qui a un comptoir a sa propre commande, payée avec son seul stock. Un petit parchemin en haut à droite nomme celle qui attend ta réponse : un clic t'y emmène. Tu ne le commandes pas, mais tu peux l'escorter : coulé ou pris avant ton port, il ne te laisse que tes ressources, rendues. **Pirates** : abordez-le, il porte de l'or à l'aller et des marchandises au retour.
- **Phare** (**3 bois et 4 pierres**, au bord de l'eau) : il voit très loin. Il brûle **1 huile de baleine** par nuit, prise dans le stock de son port ; sans huile, il s'éteint. Attention : la nuit, tout le monde voit sa lumière. Le menu du port, onglet des améliorations, permet de l'éteindre et de le rallumer.
- **Quête de la colonie** : elle nomme une de tes colonies. Le rhum ou les recrues qu'elle demande viennent de cette colonie-là, et la récompense y arrive. Clique sur son nom pour y aller.
- **Quêtes maritimes** : elles arrivent en plus des quêtes de la colonie, une de chaque par tranche de 10 minutes. Les pirates **interceptent un convoi**, les Espagnols **défendent un galion** contre deux corsaires, les Français **exportent 5 fourrures**. La route des navires est dessinée à l'encre sur la mer et sur la petite carte. Les navires sans joueur ne tirent que si tu les attaques, sauf les corsaires.
- **Améliorer** : **clique sur un bâtiment** ou une exploitation pour ouvrir son menu : son niveau, son effet et le niveau suivant, jusqu'au 5. Sur un chantier, tu y lis l'avancement et ce qu'il manque. Pour le port, le bouton **Port** est dans son menu, groupe **Agrandir** : plus de stock, une charrette de chantier de plus et des canons plus forts. Survole le bouton pour lire le prix, la durée et le gain. Tout garde son effet pendant les travaux.
- **Comptoir pirate** (compétence de la **Contrebande**, **3 bois et 2 pierres**) : les épices, fourrures et rhum pris à l'abordage y sont gardés. Toutes les 5 minutes, un contrebandier en achète 2 contre de l'or et des points. Escorte-le : tes adversaires peuvent le couler ou le prendre.
- **Fort** (**3 bois et 3 pierres**, groupe « Agrandir ») : un canon de plus par niveau. Chez les Français et les Espagnols, **clique** dessus pour l'améliorer, recruter, armer et compléter tes soldats : une recrue française a déjà de l'expérience, les renforts espagnols arrivent deux fois plus vite. Les pirates recrutent à la **taverne** (**3 bois et 2 pierres**, à poser en ville) : un abordage y offre une recrue, et un navire réparé dans son port aborde plus vite.
- **Soldats** : ton Fort ou ta taverne recrute l'unité de ton camp (**2 nourriture et 1 poudre noire**, 3 unités au maximum) : mousquetaires, conquistadors ou boucaniers. **Clic gauche** : la choisir. **Clic droit** à terre : y marcher. **Clic droit** sur ton navire arrêté près d'une plage : embarquer. Puis, navire choisi, **clic droit** sur une terre : débarquer. Un navire porte une seule unité ; s'il coule, elle est perdue. À l'arrêt, ils tirent seuls sur l'ennemi à portée ; **clic droit** sur un ennemi (soldats, charrette ou navire près du rivage) : l'attaquer. En marche, ils ne tirent pas. Bouton **Renforts** : 1 nourriture par soldat, là où tu recrutes.
- **Unités spéciales** : un Fort ou une taverne de **niveau 2** recrute aussi des **canonniers** (Français : tirent de loin sur bâtiments et navires), des **piquiers** (Espagnols : arrêtent épées et sabres) ou des **artificiers** (Pirates : posent un baril qui explose contre un bâtiment). Un baril brûle 3 secondes : amène vite des soldats à côté pour l'éteindre.
- **Armes** : près de ton Fort ou de ta taverne, une unité change d'arme gratuitement, autant de fois que tu veux. Français : mousquet ou **grenades**, contre les bâtiments et les navires. Espagnols : arquebuse ou **épée**. Pirates : long fusil ou **sabre**. Une lame gagne au contact : désigne-lui une cible pour charger. Une unité qui abat des soldats gagne des **niveaux** et frappe plus fort.
- **Attaquer un port** : débarque des soldats. **Clic droit** sur un bâtiment : le détruire. Tiens **30 secondes** à côté du port, sans autres soldats autour : il est à toi, avec son stock et ses bâtiments debout. Ses canons et ses tours te tirent dessus.
- **Défendre ton port** : tu es prévenu dès le début. Amène ou recrute des soldats sur place pour arrêter le compte. Un bâtiment abîmé se **répare** en cliquant dessus, pour 1 bois les 30 points.
- **Fonder une colonie** : clic droit sur un emplacement libre avec un navire qui porte un explorateur. Tout son chargement va dans le nouveau port : charge du **bois** avant de partir, il en faut **2** pour une scierie.
- **Plus aucun port** : un explorateur arrive d'Europe pour en fonder un autre.
- **Attaqué hors de l'écran** : une annonce s'affiche. **Espace** : aller voir. Une charrette touchée s'enfuit et revient au bout d'une minute.
- Tu as peu de navires : 1 au départ, 4 au maximum. **Réparer**, dans la barre d'un navire abîmé, l'envoie à ton port le plus proche. Le prix est affiché, 1 bois pour 50 points de coque, et se paie au fur et à mesure. Sans payer, un navire près d'un port se répare aussi, mais très lentement. Le **cercle rouge** autour d'un port ennemi montre la portée de ses canons.
- Ton premier navire, avec la **couronne**, est ton **navire amiral** : il ne disparaît jamais. Coulé ou abordé, il devient un **radeau** lent, que personne ne peut attaquer. Ramène-le près d'un de tes ports et clique sur **Reconstruire** : il revient avec son nom et son niveau, mais sans ses modules. Sans ressources, il se reconstruit aussi, plus lentement.
- Ses améliorations restent dans son **épave**, marquée d'une croix sur la minimap. Une fois reconstruit, arrête-le **5 secondes** à côté pour les reprendre. N'achète pas d'améliorations avant : elles seraient remplacées.
- Un navire gagne de l'expérience en exportant, en coulant ou en abordant. Chaque **niveau** le rend plus rapide ; sélectionne-le pour voir ce qui lui manque. Un **baleinier** monte jusqu'au niveau 7 et choisit à chaque fois une amélioration gratuite, même en mer : plus de cale, plus de vitesse ou plus de chance de harponner.
- À **3 points d'expérience**, un petit navire devient un gros navire : amène-le près d'un de tes ports et choisis, pour toujours, **frégate** (rapide, recharge vite), **galion** (solide, deux cargaisons), **vaisseau de ligne** (le plus fort, très lent) ou **baleinier** (quatre cargaisons, sans canon). Prix : **3 bois, 2 pierres et 1 toile**.
- Un navire laisse une **trace** sur l'eau : remonte-la dans le sens des V pour retrouver une proie cachée. Celle d'un navire chargé est plus large et dure plus longtemps. Une tempête l'efface.
- **Le vent** : l'aiguille rouge de la minimap montre où il pousse. Dans ce sens, tes navires vont plus vite ; en face, plus lentement. Il tourne toutes les 90 secondes : laisse la souris sur le bord de la montre pour lire le temps qui reste. Un petit navire vide et sans canon, laissé à l'arrêt au large, dérive lentement avec lui.
- **Clic droit** sur la mer : y aller. Sur ton port : le navire y va, puis l'**échange** s'ouvre. Un clic sur une ressource la charge ou la dépose, **Maj + clic** en déplace le plus possible. Une place de cale contient 1 cargaison, ou 4 de bois, de pierre ou de nourriture : chaque colonie paie avec son propre stock, et c'est ainsi que tu en ravitailles une autre. Seuls l'or, les épices, les fourrures, le rhum et l'huile de baleine partent en Europe ; le reste sert à construire.
- **Baleines** : elles vivent au large, en bancs, et leur souffle se voit de loin. La **baleine à bosse** donne 2 huiles et 2 nourritures, la **baleine bleue** 1 huile et 4 nourritures, le **cachalot** 4 huiles et 1 nourriture. Les cachalots vont vers les tempêtes. Une baleine qui s'échappe reparaît ailleurs et gagne de l'expérience : plus son niveau est haut, plus elle donne. À partir du **niveau 4**, elle est **dangereuse** : son nom est rouge, et elle abîme tout navire qui entre dans son cercle rouge. Tes autres navires peuvent la canonner d'un **clic droit**, et le font seuls en **Feu à volonté** : ils la touchent mal, et une baleine coulée au canon **ne donne rien**. Avec un **baleinier**, **clic droit** sur l'une d'elles : il la traque. Quand elle est en surface et que les deux cercles autour d'elle sont **verts**, appuie sur **H** (ou le bouton **Baleinières**, qui montre ta chance) : tes baleinières rament vers elle et la harponnent. Une baleine prise rapporte **50 points, et 10 par niveau**. Ton baleinier la dépèce ensuite sans bouger, **12 secondes** ou plus, et sa cale se remplit peu à peu. En danger ? Le bouton **Larguer** coupe les amarres : tu gardes ce qui est déjà à bord. Un lancer manqué la fait fuir et chavire parfois une baleinière : il faut alors **1 bois** à bord pour la réparer. Charge-en dans un de tes ports (clic droit). Emmène l'huile en Europe, ou dépose tout dans un de tes ports (clic droit) : la nourriture te servira, et un autre navire pourra emmener l'huile. **Si tu joues les Pirates**, ton port vend l'huile aussitôt : 25 points par cargaison.
- **Minimap**, en bas à droite : **clic gauche** pour regarder ailleurs, **clic droit** pour y envoyer les navires sélectionnés. Tes navires (ronds) et tes ports (carrés) sont cerclés de blanc, ceux des autres de rouge. Les petits points sont les gisements, une couleur par ressource.
- **Clic droit** sur un ennemi : l'attaquer. **Si tu joues les Pirates**, ou un corsaire français qui a la **lettre de marque**, l'aborder : ton navire l'affaiblit au canon, puis le capture en restant à son contact : moins de 2 secondes pour un brigantin, 5 pour un navire capturé. Ça ne marche pas à coup sûr : pose la souris sur l'ennemi pour lire ta **chance d'aborder**, qui monte avec le niveau de ton navire et baisse avec celui de la cible. Raté, ton équipage recommence tout seul après 15 secondes. **Un baleinier de n'importe quel camp** aborde aussi, à distance, avec ses baleinières ; **Ctrl + clic droit** pour couler. Si on t'aborde ainsi, fuis : les baleinières échouent. Une bordée peut aussi en chavirer une, avec un peu de chance.
- **Canons** : ils rechargent seuls, de chaque côté du navire, et tirent sur ta cible ou sur la plus proche. Trois boutons règlent leur tir, pour un navire ou tout un groupe : **Feu à volonté** (ils tirent seuls sur tout navire à portée, même les convois neutres), **À mon commandement** (ils attendent **F**, ou le bouton **Feu !**) et **Cessez le feu** (ils ne tirent jamais, même si on t'attaque). Chaque boulet touche ou tombe à l'eau : pose la souris sur un ennemi pour lire ta **chance de toucher**. Elle monte avec le niveau du navire et chute hors du cercle de **bonne distance**.
- **Armer un navire** : votre navire amiral a déjà ses canons, mais **un navire neuf sort sans canon**. Bâtissez un **chantier naval**, cliquez dessus et fabriquez un lot de 5 canons, **à courte** ou **à longue portée**. Amenez ensuite le navire près de ce port, sélectionnez-le, ouvrez l'onglet **Armes** de sa barre et embarquez-les avec **+** (**Maj + clic** : tout ce qui tient). Un petit navire en porte 5, une frégate ou un galion 15, un vaisseau de ligne 30, un baleinier aucun. Plus il en porte, plus il est lent. Il lui faut aussi des **boulets** et de la **poudre** : fabriquez les boulets au même endroit, puis embarquez-les avec la poudre. Les **pleins** valent partout, les **chaînés** font plus mal de près et moins de loin : cliquez dessus en bas de la barre du navire pour choisir. 1 poudre noire donne 100 tirs ; sans poudrière, elle se paie 2 bois et 2 pierres. Sans munitions, vos canons se taisent. Le **pierrier** des Pirates trouble l'équipage visé, qui tire et aborde moins bien.
- **Jeter l'ancre** : près d'une côte, le bouton à l'ancre de la barre arrête le navire et replie ses voiles. Son pont stable aide ses canons (**10 points de chance de toucher de plus**), mais il lui faut **6 secondes** pour lever l'ancre avant de repartir.
- **Améliorations** : à chaque niveau gagné, choisis gratuitement, même en mer, **Tir rapide** (les canons rechargent plus vite), **Poudre généreuse** (plus de chance de toucher de près) ou **Balistique** (plus de chance de toucher de loin). Un baleinier a les siennes.
- **Modules** : au niveau 1, puis au niveau 2, un navire peut recevoir **un module au choix parmi deux**. Amène-le près d'un de tes ports, sélectionne-le, et clique sur celui que tu veux ; survole-le pour lire son effet. Le choix est définitif, sauf près d'un **arsenal royal**.
- Chaque camp a son navire amiral : la frégate vire bien, le galion est lent mais solide et porte **deux cargaisons**, le brigantin est rapide mais fragile. Un navire capturé garde ses forces et ses faiblesses.
- **Ctrl + clic droit** sur un ennemi, pour les Pirates : le couler, sans gagner de point.

## Si ça ne marche pas

| Problème | Solution |
| --- | --- |
| « Aucune partie trouvée à cette adresse » | Vérifie que l'hôte est dans le salon et que Tailscale est connecté chez vous deux. Regarde aussi l'adresse du PC de l'hôte dans **ton** Tailscale : elle peut être différente chez toi. |
| Toujours rien | L'hôte a peut-être refusé le pare-feu. Dans Windows, ouvre **Autoriser une application via le pare-feu**, coche `LesFreresDeLaCote.exe` pour les réseaux privés et publics, puis relance le jeu. Le jeu utilise le port UDP 24816. |
| « L'hôte a la version… » | Prenez tous la même version, voir l'étape 1. |
| Tu as été déconnecté, ou ton jeu a planté | Relance le jeu si besoin et rejoins **la même adresse, depuis le même PC** : tu retrouves ta civilisation. En attendant, tes navires s'arrêtent mais continuent de tirer. |
| « La partie a déjà commencé » | Seuls les joueurs présents au départ peuvent revenir dans une partie en cours. |
