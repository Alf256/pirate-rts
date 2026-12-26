class_name SystemRegistry
extends RefCounted


## Les systèmes s'exécutent dans cet ordre à chaque pas.
static func create_all() -> Array[GameSystem]:
	return [
		StartSystem.new(),
		NamingSystem.new(),
		SkillSystem.new(),
		WoodcuttingSystem.new(),
		RegrowthSystem.new(),
		# Avant la récolte : un animal de retour peut se prendre aussitôt.
		HuntingSystem.new(),
		# Avant la récolte : des colons au travail ne repartent pas.
		BuildingSystem.new(),
		UpgradeSystem.new(),
		BuildingRepairSystem.new(),
		OpeningSystem.new(),
		HarvestSystem.new(),
		RoadSystem.new(),
		# Après les routes, que les charrettes suivent.
		ExploitationSystem.new(),
		RefiningSystem.new(),
		ConstructionSystem.new(),
		AbilitySystem.new(),
		ModuleSystem.new(),
		ShipClassSystem.new(),
		WhalerUpgradeSystem.new(),
		# Avant les poursuites et les déplacements, qui suivent son cap.
		ConvoySystem.new(),
		AttackSystem.new(),
		BoardingSystem.new(),
		LoadingSystem.new(),
		WhalingSystem.new(),
		FlensingSystem.new(),
		OilUnloadingSystem.new(),
		# Après l'huile déchargée : elle peut servir aussitôt.
		LightSystem.new(),
		TradingPostSystem.new(),
		# Après ce qui fait avancer une quête : ateliers et chasse à la baleine.
		QuestSystem.new(),
		StormSystem.new(),
		WindSystem.new(),
		MovementSystem.new(),
		LaunchSystem.new(),
		# Après tous les déplacements : écarte les coques qui se touchent.
		CollisionSystem.new(),
		WakeSystem.new(),
		WhaleTrailSystem.new(),
		RepairSystem.new(),
		FlagshipSystem.new(),
		WreckSystem.new(),
		WideShotSystem.new(),
		LongShotSystem.new(),
		PortCannonSystem.new(),
		WeaponSystem.new(),
		LandCombatSystem.new(),
		WhaleRamSystem.new(),
		PowderBarrelSystem.new(),
		SinkingSystem.new(),
		VoyageSystem.new(),
		# Après tout ce qui coule, capture ou emmène un navire en Europe.
		SoldiersSystem.new(),
		# Après la marche et les combats à terre.
		PortCaptureSystem.new(),
		# Après les naufrages et les départs, qui libèrent un emplacement réservé.
		FoundingSystem.new(),
		# Après tout ce qui peut faire perdre un navire ou un port.
		RescueSystem.new(),
		# Toujours en dernier, après tout ce qui rapporte des points.
		VictorySystem.new(),
	]
