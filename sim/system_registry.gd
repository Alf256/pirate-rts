class_name SystemRegistry
extends RefCounted


## Les systèmes s'exécutent dans cet ordre à chaque pas.
static func create_all() -> Array[GameSystem]:
	return [
		StartSystem.new(),
		NamingSystem.new(),
		SkillSystem.new(),
		RegrowthSystem.new(),
		# Avant les exploitations : un animal de retour peut se prendre aussitôt.
		HuntingSystem.new(),
		BuildingSystem.new(),
		UpgradeSystem.new(),
		FarmExtensionSystem.new(),
		BuildingRepairSystem.new(),
		OpeningSystem.new(),
		RoadSystem.new(),
		# Après les routes, que les charrettes suivent.
		WorksiteSystem.new(),
		ExploitationSystem.new(),
		# Après les exploitations : chacune a sa charrette, à laquelle on attribue des ouistitis.
		TroopSystem.new(),
		# Après les chantiers et les exploitations, qui le ralentissent.
		HappinessSystem.new(),
		FeastSystem.new(),
		RefiningSystem.new(),
		ConstructionSystem.new(),
		GunsmithSystem.new(),
		MagazineSystem.new(),
		ModuleSystem.new(),
		ShipClassSystem.new(),
		ShipUpgradeSystem.new(),
		# Avant les poursuites et les déplacements, qui suivent son cap.
		ConvoySystem.new(),
		AttackSystem.new(),
		BoardingSystem.new(),
		LoadingSystem.new(),
		WhalingSystem.new(),
		FlensingSystem.new(),
		FishingSystem.new(),
		ExchangeSystem.new(),
		# Après l'huile déchargée : elle peut servir aussitôt.
		LightSystem.new(),
		TradingPostSystem.new(),
		CompanySystem.new(),
		SmugglerSystem.new(),
		TreasureFleetSystem.new(),
		# Après ce qui fait avancer une quête : ateliers et chasse à la baleine.
		QuestSystem.new(),
		StormSystem.new(),
		WindSystem.new(),
		AnchorSystem.new(),
		MovementSystem.new(),
		DriftSystem.new(),
		LaunchSystem.new(),
		# Après tous les déplacements : écarte les coques qui se touchent.
		CollisionSystem.new(),
		WakeSystem.new(),
		RepairSystem.new(),
		ShipCarpentersSystem.new(),
		FlagshipSystem.new(),
		WreckSystem.new(),
		# Après les déplacements : un navire doit être arrêté.
		DerelictSystem.new(),
		FireStanceSystem.new(),
		# Avant les bordées : le point désigné passe d'abord, et elles effacent l'ordre de tir.
		BombardSystem.new(),
		BroadsideSystem.new(),
		PortCannonSystem.new(),
		WatchtowerSystem.new(),
		WeaponSystem.new(),
		# Avant les tirs : le couvert compte.
		TrenchSystem.new(),
		LandCombatSystem.new(),
		# Après tous les tirs.
		GroundSystem.new(),
		WhaleRamSystem.new(),
		PowderBarrelSystem.new(),
		LastStandSystem.new(),
		SinkingSystem.new(),
		VoyageSystem.new(),
		# Après tout ce qui coule, capture ou emmène un navire en Europe.
		SoldiersSystem.new(),
		MarmosetSystem.new(),
		DesertersSystem.new(),
		RelicSystem.new(),
		# Après la marche et les combats à terre.
		PortCaptureSystem.new(),
		# Après les naufrages et les départs, qui libèrent un emplacement réservé.
		FoundingSystem.new(),
		# Après tout ce qui peut faire perdre un navire ou un port.
		RescueSystem.new(),
		# Toujours en dernier, après tout ce qui rapporte des points.
		VictorySystem.new(),
	]
