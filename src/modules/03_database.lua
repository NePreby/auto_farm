------------------------------------------------------------
-- PHẦN 3: DATABASE — QUEST, ĐẢO, BOSS (3 SEA)
------------------------------------------------------------

-- ==================== VŨ KHÍ (CẬP NHẬT UPDATE 31) ====================
local MeleeNames = {
    "Combat", "Advanced Combat", "Black Leg", "Dark Step", "Electro", "Electric",
    "Fishman Karate", "Water Kung Fu", "Dragon Claw", "Dragon Breath",
    "Superhuman", "Death Step", "Sharkman Karate", "Electric Claw",
    "Dragon Talon", "Godhuman", "Sanguine Art"
}
local SwordNames = {
    "Katana", "Cutlass", "Dual Katana", "Iron Mace", "Pipe",
    "Shark Saw", "Bisento", "Trident", "Spikey Trident", "Soul Cane", "Saddi",
    "Shisui", "Yama", "Tushita", "Dark Blade", "Triple Dark Blade", "Buddy Sword",
    "Saber", "Gravity Cane", "Gravity Blade", "Pole (1st form)", "Pole (2nd form)",
    "Pole (1st Form)", "Pole (2nd Form)", "Midnight Blade", "Rengoku",
    "True Triple Katana", "Cursed Dual Katana", "Dragon Trident", "Dragonheart",
    "Shark Anchor", "Fox Lamp", "Flail", "Hallow Scythe", "Dark Dagger",
    "Canvander", "Twin Hooks", "Koko", "Wando", "Jitte", "Longsword",
    "Warden's Sword", "Wardens Sword"
}
local GunNames = {
    "Slingshot", "Refined Slingshot", "Musket", "Refined Musket",
    "Flintlock", "Dual Flintlock", "Refined Flintlock",
    "Cannon", "Bazooka", "Kabucha", "Bizarre Rifle", "Acidum Rifle",
    "Soul Guitar", "Skull Guitar", "Serpent Bow", "Venom Bow", "Dragonstorm"
}

-- ==================== ĐẢO - SEA 1 (FIRST SEA REWORK UPDATE 30) ====================
local IslandsSea1 = {
    ["Starter Island"]    = Vector3.new(1059, 24, 1549),
    ["Marine Starter"]    = Vector3.new(-2573, 24, 2046),
    ["Middle Town"]       = Vector3.new(-655, 30, 1550),
    ["Jungle"]            = Vector3.new(-1598, 40, 153),
    ["Pirate Village"]    = Vector3.new(-1182, 24, 3851),
    ["Desert"]            = Vector3.new(944, 24, 4373),
    ["Frozen Village"]    = Vector3.new(1389, 92, -1298),
    ["Marine Fortress"]   = Vector3.new(-5036, 30, 4317),
    ["Skylands"]                    = Vector3.new(-4839, 720, -2620),
    ["Upper Skylands (Tầng 1)"]     = Vector3.new(-4721, 848, -1950),
    ["Upper Skylands (Đảo Trời 2)"] = Vector3.new(-7894, 5552, -380),
    ["Upper Skylands (Đền Royal)"]  = Vector3.new(-7906, 5638, -1412),
    ["Prison"]                      = Vector3.new(4875, 24, 735),
    ["Colosseum"]                   = Vector3.new(-1516, 24, -2994),
    ["Magma Village"]               = Vector3.new(-5241, 24, 8504),
    ["Underwater City"]             = Vector3.new(61163, 24, 1819),
    ["Fountain City"]               = Vector3.new(5121, 35, 4110),
    ["Mob Island"]                  = Vector3.new(-2852, 24, 5367),
}

-- ==================== ĐẢO - SEA 2 ====================
local IslandsSea2 = {
    ["Kingdom of Rose"]    = Vector3.new(-360, 75, 390),
    ["Café"]               = Vector3.new(-379, 75, 254),
    ["Mansion"]            = Vector3.new(-390, 332, 620),
    ["Green Zone"]         = Vector3.new(-2410, 75, -3222),
    ["Graveyard"]          = Vector3.new(-5465, 90, -782),
    ["Snow Mountain"]      = Vector3.new(609, 404, -5372),
    ["Hot and Cold"]       = Vector3.new(-5700, 28, -4900),
    ["Cursed Ship"]        = Vector3.new(916, 128, 33022),
    ["Ice Castle"]         = Vector3.new(6125, 255, -6500),
    ["Forgotten Island"]   = Vector3.new(-3053, 240, -10197),
    ["Dark Arena"]         = Vector3.new(3876, 28, -3820),
    ["Usoap's Island"]     = Vector3.new(4820, 20, 2620),
}

-- ==================== ĐẢO - SEA 3 ====================
local IslandsSea3 = {
    ["Port Town"]          = Vector3.new(-290, 46, 5358),
    ["Hydra Island"]       = Vector3.new(5749, 612, -276),
    ["Great Tree"]         = Vector3.new(2276, 35, -6493),
    ["Floating Turtle"]    = Vector3.new(-12548, 338, -7486),
    ["Castle on the Sea"]  = Vector3.new(-5044, 316, -2812),
    ["Haunted Castle"]     = Vector3.new(-9516, 172, 5765),
    ["Peanut Island"]      = Vector3.new(-2104, 42, -10194),
    ["Ice Cream Island"]   = Vector3.new(-820, 68, -10965),
    ["Cake Land"]          = Vector3.new(-2021, 42, -12028),
    ["Chocolate Land"]     = Vector3.new(233, 35, -12201),
    ["Candy Land"]         = Vector3.new(-1150, 28, -14446),
    ["North Pole (Christmas)"] = Vector3.new(-1150, 28, -14446),
    ["Sea of Treats"]      = Vector3.new(-2364, 75, -10925),
    ["Tiki Outpost"]       = Vector3.new(-16547, 65, -173),
    ["Submerged Island"]   = Vector3.new(10778, -2087, 9265),
    ["Mirage Island"]      = Vector3.new(15367, 262, 3252),
}

-- Hàm lấy đảo theo Sea hiện tại
local function getSeaIslands()
    if WorldSea == 1 then return IslandsSea1
    elseif WorldSea == 2 then return IslandsSea2
    elseif WorldSea == 3 then return IslandsSea3
    end
    return IslandsSea1
end

-- ==================== QUEST DATA — SEA 1 (Lv 1–700 • UPDATE 30 FIRST SEA REWORK) ====================
local QuestsSea1 = {
    {MinLevel=1, MaxLevel=9, QuestName="BanditQuest1", QuestNumber=1, MobName="Bandit", KillCount=5, MinReward=300, Island="Pirate Starter", NpcName="Bandit Quest Giver", QuestNpc=Vector3.new(1059.372,18.0,1550.423), MobPosition=Vector3.new(1045.963,27.003,1560.820)},
    {MinLevel=10, MaxLevel=14, QuestName="JungleQuest", QuestNumber=1, MobName="Monkey", KillCount=6, MinReward=700, Island="Jungle", NpcName="Adventurer", QuestNpc=Vector3.new(-1598.089,37.0,153.378), MobPosition=Vector3.new(-1448.518,67.853,11.466)},
    {MinLevel=15, MaxLevel=29, QuestName="JungleQuest", QuestNumber=2, MobName="Gorilla", KillCount=8, MinReward=1000, Island="Jungle", NpcName="Adventurer", QuestNpc=Vector3.new(-1598.089,37.0,153.378), MobPosition=Vector3.new(-1129.884,40.464,-525.424)},
    {MinLevel=30, MaxLevel=39, QuestName="BuggyQuest1", QuestNumber=1, MobName="Pirate", KillCount=8, MinReward=2500, Island="Pirate Village", NpcName="Pirate Adventurer", QuestNpc=Vector3.new(-1141.075,18.0,3831.550), MobPosition=Vector3.new(-1201.084,40.629,3857.598)},
    {MinLevel=40, MaxLevel=59, QuestName="BuggyQuest1", QuestNumber=2, MobName="Brute", KillCount=8, MinReward=3000, Island="Pirate Village", NpcName="Pirate Adventurer", QuestNpc=Vector3.new(-1141.075,18.0,3831.550), MobPosition=Vector3.new(-1146.497,96.094,4312.138)},
    {MinLevel=60, MaxLevel=74, QuestName="DesertQuest", QuestNumber=1, MobName="Desert Bandit", KillCount=8, MinReward=3500, Island="Desert", NpcName="Desert Adventurer", QuestNpc=Vector3.new(894.489,18.0,4392.434), MobPosition=Vector3.new(924.800,20.0,4481.586)},
    {MinLevel=75, MaxLevel=89, QuestName="DesertQuest", QuestNumber=2, MobName="Desert Officer", KillCount=6, MinReward=4000, Island="Desert", NpcName="Desert Adventurer", QuestNpc=Vector3.new(894.489,18.0,4392.434), MobPosition=Vector3.new(1547.151,20.0,4381.800)},
    {MinLevel=90, MaxLevel=99, QuestName="SnowQuest", QuestNumber=1, MobName="Snow Bandit", KillCount=7, MinReward=4500, Island="Frozen Village", NpcName="Villager", QuestNpc=Vector3.new(1389.745,88.152,-1298.908), MobPosition=Vector3.new(1354.348,87.273,-1393.947)},
    {MinLevel=100, MaxLevel=119, QuestName="SnowQuest", QuestNumber=2, MobName="Snowman", KillCount=8, MinReward=5000, Island="Frozen Village", NpcName="Villager", QuestNpc=Vector3.new(1389.745,88.152,-1298.908), MobPosition=Vector3.new(1201.641,144.580,-1550.067)},
    {MinLevel=120, MaxLevel=149, QuestName="MarineQuest2", QuestNumber=1, MobName="Chief Petty Officer", KillCount=8, MinReward=5500, Island="Marine Fortress", NpcName="Marine", QuestNpc=Vector3.new(-5039.586,28.0,4324.680), MobPosition=Vector3.new(-4881.231,26.0,4273.752)},
    {MinLevel=150, MaxLevel=174, QuestName="SkyQuest", QuestNumber=1, MobName="Sky Bandit", KillCount=7, MinReward=6000, Island="Skylands", NpcName="Sky Adventurer", QuestNpc=Vector3.new(-4839.530,716.369,-2619.442), MobPosition=Vector3.new(-4955.640,365.460,-2908.180)},
    {MinLevel=175, MaxLevel=189, QuestName="SkyQuest", QuestNumber=2, MobName="Dark Master", KillCount=8, MinReward=6500, Island="Skylands", NpcName="Sky Adventurer", QuestNpc=Vector3.new(-4839.530,716.369,-2619.442), MobPosition=Vector3.new(-5148.160,439.040,-2332.960)},
    {MinLevel=190, MaxLevel=209, QuestName="PrisonerQuest", QuestNumber=1, MobName="Prisoner", KillCount=8, MinReward=6500, Island="Prison", NpcName="Jail Keeper", QuestNpc=Vector3.new(5308.931,18.0,475.121), MobPosition=Vector3.new(5098.974,20.0,474.237)},
    {MinLevel=210, MaxLevel=249, QuestName="PrisonerQuest", QuestNumber=2, MobName="Dangerous Prisoner", KillCount=8, MinReward=7000, Island="Prison", NpcName="Jail Keeper", QuestNpc=Vector3.new(5308.931,18.0,475.121), MobPosition=Vector3.new(5654.563,20.0,866.299)},
    {MinLevel=250, MaxLevel=274, QuestName="ColosseumQuest", QuestNumber=1, MobName="Toga Warrior", KillCount=7, MinReward=6500, Island="Colosseum", NpcName="Colosseum Quest Giver", QuestNpc=Vector3.new(-1580.047,18.0,-2986.475), MobPosition=Vector3.new(-1820.215,51.684,-2740.665)},
    {MinLevel=275, MaxLevel=299, QuestName="ColosseumQuest", QuestNumber=2, MobName="Gladiator", KillCount=8, MinReward=7000, Island="Colosseum", NpcName="Colosseum Quest Giver", QuestNpc=Vector3.new(-1580.047,18.0,-2986.475), MobPosition=Vector3.new(-1292.838,56.381,-3339.031)},
    {MinLevel=300, MaxLevel=324, QuestName="MagmaQuest", QuestNumber=1, MobName="Military Soldier", KillCount=7, MinReward=7500, Island="Magma Village", NpcName="The Mayor", QuestNpc=Vector3.new(-5313.370,18.0,8515.294), MobPosition=Vector3.new(-5411.165,20.0,8454.293)},
    {MinLevel=325, MaxLevel=374, QuestName="MagmaQuest", QuestNumber=2, MobName="Military Spy", KillCount=8, MinReward=8000, Island="Magma Village", NpcName="The Mayor", QuestNpc=Vector3.new(-5313.370,18.0,8515.294), MobPosition=Vector3.new(-5802.868,86.262,8828.859)},
    {MinLevel=375, MaxLevel=399, QuestName="FishmanQuest", QuestNumber=1, MobName="Fishman Warrior", KillCount=8, MinReward=7500, Island="Underwater City", NpcName="King Neptune", QuestNpc=Vector3.new(61122.652,18.497,1569.400), MobPosition=Vector3.new(60878.301,18.483,1543.757), Entrance=Vector3.new(61163.852,11.680,1819.785)},
    {MinLevel=400, MaxLevel=449, QuestName="FishmanQuest", QuestNumber=2, MobName="Fishman Commando", KillCount=7, MinReward=8000, Island="Underwater City", NpcName="King Neptune", QuestNpc=Vector3.new(61122.652,18.497,1569.400), MobPosition=Vector3.new(61922.633,18.483,1493.934), Entrance=Vector3.new(61163.852,11.680,1819.785)},
    {MinLevel=450, MaxLevel=474, QuestName="SkyExp1Quest", QuestNumber=1, MobName="God's Guard", KillCount=7, MinReward=8000, Island="Upper Skylands (Tầng 1)", NpcName="Mole", QuestNpc=Vector3.new(-4721.889,843.875,-1949.966), MobPosition=Vector3.new(-4710.043,845.277,-1927.308), Entrance=Vector3.new(-4607.823,872.542,-1667.557)},
    {MinLevel=475, MaxLevel=524, QuestName="SkyExp1Quest", QuestNumber=2, MobName="Shanda", KillCount=9, MinReward=8500, Island="Upper Skylands (Đảo Trời 2)", NpcName="Mole", QuestNpc=Vector3.new(-7859.098,5544.190,-381.476), MobPosition=Vector3.new(-7678.490,5566.404,-497.216), Entrance=Vector3.new(-7894.618,5547.142,-380.291)},
    {MinLevel=525, MaxLevel=549, QuestName="SkyExp2Quest", QuestNumber=1, MobName="Royal Squad", KillCount=8, MinReward=8500, Island="Upper Skylands (Đền Royal)", NpcName="Sky Quest Giver 2", QuestNpc=Vector3.new(-7906.816,5634.663,-1411.992), MobPosition=Vector3.new(-7685.000,5638.000,-1410.000), Entrance=Vector3.new(-7894.618,5547.142,-380.291)},
    {MinLevel=550, MaxLevel=624, QuestName="SkyExp2Quest", QuestNumber=2, MobName="Royal Soldier", KillCount=8, MinReward=9000, Island="Upper Skylands (Đền Royal)", NpcName="Sky Quest Giver 2", QuestNpc=Vector3.new(-7906.816,5634.663,-1411.992), MobPosition=Vector3.new(-7836.753,5645.664,-1790.623), Entrance=Vector3.new(-7894.618,5547.142,-380.291)},
    {MinLevel=625, MaxLevel=649, QuestName="FountainQuest", QuestNumber=1, MobName="Galley Pirate", KillCount=8, MinReward=9000, Island="Fountain City", NpcName="Freezeburg Quest Giver", QuestNpc=Vector3.new(5259.820,37.350,4050.029), MobPosition=Vector3.new(5551.022,78.901,3930.413)},
    {MinLevel=650, MaxLevel=math.huge, QuestName="FountainQuest", QuestNumber=2, MobName="Galley Captain", KillCount=9, MinReward=9500, Island="Fountain City", NpcName="Freezeburg Quest Giver", QuestNpc=Vector3.new(5259.820,37.350,4050.029), MobPosition=Vector3.new(5441.952,42.502,4950.094)},
}

local QuestsSea2 = {
    {MinLevel=700, MaxLevel=724, QuestName="Area1Quest", QuestNumber=1, MobName="Raider", QuestNpc=Vector3.new(-429.544,71.770,1836.182), MobPosition=Vector3.new(-728.327,52.779,2345.771)},
    {MinLevel=725, MaxLevel=774, QuestName="Area1Quest", QuestNumber=2, MobName="Mercenary", QuestNpc=Vector3.new(-429.544,71.770,1836.182), MobPosition=Vector3.new(-1004.324,80.159,1424.619)},
    {MinLevel=775, MaxLevel=799, QuestName="Area2Quest", QuestNumber=1, MobName="Swan Pirate", QuestNpc=Vector3.new(638.438,71.770,918.283), MobPosition=Vector3.new(1065.367,137.640,1324.380)},
    {MinLevel=800, MaxLevel=874, QuestName="Area2Quest", QuestNumber=2, MobName="Factory Staff", QuestNpc=Vector3.new(638.438,71.770,918.283), MobPosition=Vector3.new(296.793,72.995,-57.149)},
    {MinLevel=875, MaxLevel=899, QuestName="MarineQuest3", QuestNumber=1, MobName="Marine Lieutenant", QuestNpc=Vector3.new(-2440.796,71.714,-3216.068), MobPosition=Vector3.new(-2821.372,75.897,-3070.089)},
    {MinLevel=900, MaxLevel=949, QuestName="MarineQuest3", QuestNumber=2, MobName="Marine Captain", QuestNpc=Vector3.new(-2440.796,71.714,-3216.068), MobPosition=Vector3.new(-1861.235,80.172,-3254.669)},
    {MinLevel=950, MaxLevel=974, QuestName="ZombieQuest", QuestNumber=1, MobName="Zombie", QuestNpc=Vector3.new(-5497.062,47.592,-795.237), MobPosition=Vector3.new(-5657.777,78.970,-928.687)},
    {MinLevel=975, MaxLevel=999, QuestName="ZombieQuest", QuestNumber=2, MobName="Vampire", QuestNpc=Vector3.new(-5497.062,47.592,-795.237), MobPosition=Vector3.new(-6037.668,32.185,-1340.660)},
    {MinLevel=1000, MaxLevel=1049, QuestName="SnowMountainQuest", QuestNumber=1, MobName="Snow Trooper", QuestNpc=Vector3.new(609.859,400.120,-5372.259), MobPosition=Vector3.new(549.147,427.387,-5563.699)},
    {MinLevel=1050, MaxLevel=1099, QuestName="SnowMountainQuest", QuestNumber=2, MobName="Winter Warrior", QuestNpc=Vector3.new(609.859,400.120,-5372.259), MobPosition=Vector3.new(1142.745,475.665,-5199.417)},
    {MinLevel=1100, MaxLevel=1124, QuestName="IceSideQuest", QuestNumber=1, MobName="Lab Subordinate", QuestNpc=Vector3.new(-6064.069,15.242,-4902.979), MobPosition=Vector3.new(-5707.472,56.656,-4517.424)},
    {MinLevel=1125, MaxLevel=1174, QuestName="IceSideQuest", QuestNumber=2, MobName="Horned Warrior", QuestNpc=Vector3.new(-6064.069,15.242,-4902.979), MobPosition=Vector3.new(-6298.242,83.999,-5575.932)},
    {MinLevel=1175, MaxLevel=1199, QuestName="FireSideQuest", QuestNumber=1, MobName="Magma Ninja", QuestNpc=Vector3.new(-5428.032,15.062,-5299.435), MobPosition=Vector3.new(-5466.911,75.151,-5856.288)},
    {MinLevel=1200, MaxLevel=1249, QuestName="FireSideQuest", QuestNumber=2, MobName="Lava Pirate", QuestNpc=Vector3.new(-5428.032,15.062,-5299.435), MobPosition=Vector3.new(-5251.189,51.284,-4774.408)},
    {MinLevel=1250, MaxLevel=1274, QuestName="ShipQuest1", QuestNumber=1, MobName="Ship Deckhand", QuestNpc=Vector3.new(1037.801,125.092,32911.602), MobPosition=Vector3.new(1212.011,150.792,33059.246), Entrance=Vector3.new(923.213,126.976,32852.832)},
    {MinLevel=1275, MaxLevel=1299, QuestName="ShipQuest1", QuestNumber=2, MobName="Ship Engineer", QuestNpc=Vector3.new(1037.801,125.092,32911.602), MobPosition=Vector3.new(919.479,43.544,32779.969), Entrance=Vector3.new(923.213,126.976,32852.832)},
    {MinLevel=1300, MaxLevel=1324, QuestName="ShipQuest2", QuestNumber=1, MobName="Ship Steward", QuestNpc=Vector3.new(968.810,125.092,33244.125), MobPosition=Vector3.new(919.439,129.556,33436.035), Entrance=Vector3.new(923.213,126.976,32852.832)},
    {MinLevel=1325, MaxLevel=1349, QuestName="ShipQuest2", QuestNumber=2, MobName="Ship Officer", QuestNpc=Vector3.new(968.810,125.092,33244.125), MobPosition=Vector3.new(1036.018,181.439,33315.727), Entrance=Vector3.new(923.213,126.976,32852.832)},
    {MinLevel=1350, MaxLevel=1374, QuestName="FrostQuest", QuestNumber=1, MobName="Arctic Warrior", QuestNpc=Vector3.new(5667.658,26.800,-6486.090), MobPosition=Vector3.new(5966.246,62.970,-6179.383)},
    {MinLevel=1375, MaxLevel=1424, QuestName="FrostQuest", QuestNumber=2, MobName="Snow Lurker", QuestNpc=Vector3.new(5667.658,26.800,-6486.090), MobPosition=Vector3.new(5407.074,69.194,-6880.880)},
    {MinLevel=1425, MaxLevel=1449, QuestName="ForgottenQuest", QuestNumber=1, MobName="Sea Soldier", QuestNpc=Vector3.new(-3054.445,235.544,-10142.819), MobPosition=Vector3.new(-3185.510,58.789,-9663.635)},
    {MinLevel=1450, MaxLevel=math.huge, QuestName="ForgottenQuest", QuestNumber=2, MobName="Water Fighter", QuestNpc=Vector3.new(-3054.445,235.544,-10142.819), MobPosition=Vector3.new(-3262.930,298.690,-10551.584)},
}

local QuestsSea3 = {
    {MinLevel=1500, MaxLevel=1524, QuestName="PiratePortQuest", QuestNumber=1, MobName="Pirate Millionaire", QuestNpc=Vector3.new(-290.075,42.903,5581.590), MobPosition=Vector3.new(81.165,43.756,5724.702)},
    {MinLevel=1525, MaxLevel=1574, QuestName="PiratePortQuest", QuestNumber=2, MobName="Pistol Billionaire", QuestNpc=Vector3.new(-290.075,42.903,5581.590), MobPosition=Vector3.new(81.165,43.756,5724.702)},
    {MinLevel=1575, MaxLevel=1599, QuestName="DragonCrewQuest", QuestNumber=1, MobName="Dragon Crew Warrior", Island="Hydra Island", NpcName="Dragon Crew Quest Giver", QuestNpc=Vector3.new(6750.493,127.449,-711.031), MobPosition=Vector3.new(6709.764,52.344,-1139.030), AltQuestNames={"AmazonQuest"}},
    {MinLevel=1600, MaxLevel=1624, QuestName="DragonCrewQuest", QuestNumber=2, MobName="Dragon Crew Archer", Island="Hydra Island", NpcName="Dragon Crew Quest Giver", QuestNpc=Vector3.new(6750.493,127.449,-711.031), MobPosition=Vector3.new(6668.762,481.377,329.122), AltQuestNames={"AmazonQuest"}},
    {MinLevel=1625, MaxLevel=1649, QuestName="VenomCrewQuest", QuestNumber=1, MobName="Hydra Enforcer", Island="Hydra Island", NpcName="Hydra Town Quest Giver", QuestNpc=Vector3.new(5206.402,1004.105,748.350), MobPosition=Vector3.new(4547.115,1003.102,334.195), AltQuestNames={"AmazonQuest2"}},
    {MinLevel=1650, MaxLevel=1699, QuestName="VenomCrewQuest", QuestNumber=2, MobName="Venomous Assailant", Island="Hydra Island", NpcName="Hydra Town Quest Giver", QuestNpc=Vector3.new(5206.402,1004.105,748.350), MobPosition=Vector3.new(4674.927,1134.827,996.309), AltQuestNames={"AmazonQuest2"}},
    {MinLevel=1700, MaxLevel=1724, QuestName="MarineTreeIsland", QuestNumber=1, MobName="Marine Commodore", QuestNpc=Vector3.new(2180.541,27.816,-6741.550), MobPosition=Vector3.new(2490.084,190.423,-7160.050)},
    {MinLevel=1725, MaxLevel=1774, QuestName="MarineTreeIsland", QuestNumber=2, MobName="Marine Rear Admiral", QuestNpc=Vector3.new(2180.541,27.816,-6741.550), MobPosition=Vector3.new(3951.393,227.110,-6912.053)},
    {MinLevel=1775, MaxLevel=1799, QuestName="DeepForestIsland3", QuestNumber=1, MobName="Fishman Raider", QuestNpc=Vector3.new(-10581.656,330.873,-8761.187), MobPosition=Vector3.new(-10407.526,331.763,-8368.604)},
    {MinLevel=1800, MaxLevel=1824, QuestName="DeepForestIsland3", QuestNumber=2, MobName="Fishman Captain", QuestNpc=Vector3.new(-10581.656,330.873,-8761.187), MobPosition=Vector3.new(-10994.701,352.381,-9002.110)},
    {MinLevel=1825, MaxLevel=1849, QuestName="DeepForestIsland", QuestNumber=1, MobName="Forest Pirate", QuestNpc=Vector3.new(-13234.040,331.488,-7625.401), MobPosition=Vector3.new(-13225.021,428.194,-7753.467)},
    {MinLevel=1850, MaxLevel=1899, QuestName="DeepForestIsland", QuestNumber=2, MobName="Mythological Pirate", QuestNpc=Vector3.new(-13234.040,331.488,-7625.401), MobPosition=Vector3.new(-13869.173,564.813,-7086.048)},
    {MinLevel=1900, MaxLevel=1924, QuestName="DeepForestIsland2", QuestNumber=1, MobName="Jungle Pirate", QuestNpc=Vector3.new(-12680.382,389.971,-9902.020), MobPosition=Vector3.new(-12262.889,430.273,-10393.493)},
    {MinLevel=1925, MaxLevel=1974, QuestName="DeepForestIsland2", QuestNumber=2, MobName="Musketeer Pirate", QuestNpc=Vector3.new(-12680.382,389.971,-9902.020), MobPosition=Vector3.new(-13283.894,524.385,-9975.609)},
    {MinLevel=1975, MaxLevel=1999, QuestName="HauntedQuest1", QuestNumber=1, MobName="Reborn Skeleton", QuestNpc=Vector3.new(-9479.217,141.215,5566.093), MobPosition=Vector3.new(-8761.315,164.858,6161.160)},
    {MinLevel=2000, MaxLevel=2024, QuestName="HauntedQuest1", QuestNumber=2, MobName="Living Zombie", QuestNpc=Vector3.new(-9479.217,141.215,5566.093), MobPosition=Vector3.new(-10144.132,138.627,6243.350)},
    {MinLevel=2025, MaxLevel=2049, QuestName="HauntedQuest2", QuestNumber=1, MobName="Demonic Soul", QuestNpc=Vector3.new(-9515.750,174.852,6079.406), MobPosition=Vector3.new(-9506.401,176.094,6172.262)},
    {MinLevel=2050, MaxLevel=2074, QuestName="HauntedQuest2", QuestNumber=2, MobName="Posessed Mummy", QuestNpc=Vector3.new(-9515.750,174.852,6079.406), MobPosition=Vector3.new(-9582.151,142.0,6188.422)},
    {MinLevel=2075, MaxLevel=2099, QuestName="NutsIslandQuest", QuestNumber=1, MobName="Peanut Scout", QuestNpc=Vector3.new(-2104.172,38.130,-10194.418), MobPosition=Vector3.new(-2150.406,120.125,-10353.003)},
    {MinLevel=2100, MaxLevel=2124, QuestName="NutsIslandQuest", QuestNumber=2, MobName="Peanut President", QuestNpc=Vector3.new(-2104.172,38.130,-10194.418), MobPosition=Vector3.new(-2150.406,120.125,-10353.003)},
    {MinLevel=2125, MaxLevel=2149, QuestName="IceCreamIslandQuest", QuestNumber=1, MobName="Ice Cream Chef", QuestNpc=Vector3.new(-820.648,65.820,-10965.796), MobPosition=Vector3.new(-857.365,117.309,-11037.851)},
    {MinLevel=2150, MaxLevel=2199, QuestName="IceCreamIslandQuest", QuestNumber=2, MobName="Ice Cream Commander", QuestNpc=Vector3.new(-820.648,65.820,-10965.796), MobPosition=Vector3.new(-857.365,117.309,-11037.851)},
    {MinLevel=2200, MaxLevel=2224, QuestName="CakeQuest1", QuestNumber=1, MobName="Cookie Crafter", QuestNpc=Vector3.new(-2021.320,37.798,-12028.730), MobPosition=Vector3.new(-2322.064,37.798,-12150.913)},
    {MinLevel=2225, MaxLevel=2249, QuestName="CakeQuest1", QuestNumber=2, MobName="Cake Guard", QuestNpc=Vector3.new(-2021.320,37.798,-12028.730), MobPosition=Vector3.new(-1418.110,37.798,-12255.732)},
    {MinLevel=2250, MaxLevel=2274, QuestName="CakeQuest2", QuestNumber=1, MobName="Baking Staff", QuestNpc=Vector3.new(-1927.916,37.798,-12842.539), MobPosition=Vector3.new(-1837.280,77.606,-12896.552)},
    {MinLevel=2275, MaxLevel=2299, QuestName="CakeQuest2", QuestNumber=2, MobName="Head Baker", QuestNpc=Vector3.new(-1927.916,37.798,-12842.539), MobPosition=Vector3.new(-2203.302,70.915,-12903.390)},
    {MinLevel=2300, MaxLevel=2324, QuestName="ChocQuest1", QuestNumber=1, MobName="Cocoa Warrior", QuestNpc=Vector3.new(233.228,29.876,-12201.233), MobPosition=Vector3.new(137.829,82.420,-12396.800)},
    {MinLevel=2325, MaxLevel=2349, QuestName="ChocQuest1", QuestNumber=2, MobName="Chocolate Bar Battler", QuestNpc=Vector3.new(233.228,29.876,-12201.233), MobPosition=Vector3.new(721.716,82.420,-12596.176)},
    {MinLevel=2350, MaxLevel=2374, QuestName="ChocQuest2", QuestNumber=1, MobName="Sweet Thief", QuestNpc=Vector3.new(150.507,30.694,-12774.503), MobPosition=Vector3.new(128.246,82.420,-12860.881)},
    {MinLevel=2375, MaxLevel=2399, QuestName="ChocQuest2", QuestNumber=2, MobName="Candy Rebel", QuestNpc=Vector3.new(150.507,30.694,-12774.503), MobPosition=Vector3.new(128.246,82.420,-12860.881)},
    {MinLevel=2400, MaxLevel=2424, QuestName="CandyQuest1", QuestNumber=1, MobName="Candy Pirate", QuestNpc=Vector3.new(-1150.040,20.379,-14446.335), MobPosition=Vector3.new(-1310.500,26.017,-14562.404), AltQuestNames={"CandyQuest"}},
    {MinLevel=2425, MaxLevel=2449, QuestName="CandyQuest1", QuestNumber=2, MobName="Snow Demon", QuestNpc=Vector3.new(-1150.040,20.379,-14446.335), MobPosition=Vector3.new(-887.181,82.420,-14525.981), AltQuestNames={"CandyQuest"}},
    {MinLevel=2450, MaxLevel=2474, QuestName="TikiQuest1", QuestNumber=1, MobName="Isle Outlaw", QuestNpc=Vector3.new(-16547.746,61.135,-173.414), MobPosition=Vector3.new(-16448.922,116.139,-277.707)},
    {MinLevel=2475, MaxLevel=2499, QuestName="TikiQuest1", QuestNumber=2, MobName="Island Boy", QuestNpc=Vector3.new(-16547.746,61.135,-173.414), MobPosition=Vector3.new(-16901.262,84.068,-192.889)},
    {MinLevel=2500, MaxLevel=2524, QuestName="TikiQuest2", QuestNumber=1, MobName="Sun-kissed Warrior", QuestNpc=Vector3.new(-16539.078,55.686,1051.574), MobPosition=Vector3.new(-16321.292,92.102,1111.195)},
    {MinLevel=2525, MaxLevel=2549, QuestName="TikiQuest2", QuestNumber=2, MobName="Isle Champion", QuestNpc=Vector3.new(-16539.078,55.686,1051.574), MobPosition=Vector3.new(-16641.688,125.975,1065.094)},
    {MinLevel=2550, MaxLevel=2574, QuestName="TikiQuest3", QuestNumber=1, MobName="Serpent Hunter", QuestNpc=Vector3.new(-16667.146,105.340,1573.600), MobPosition=Vector3.new(-16551.104,116.325,1538.730)},
    {MinLevel=2575, MaxLevel=2599, QuestName="TikiQuest3", QuestNumber=2, MobName="Skull Slayer", QuestNpc=Vector3.new(-16667.146,105.340,1573.600), MobPosition=Vector3.new(-16808.527,120.855,1479.563)},
    {MinLevel=2600, MaxLevel=2624, QuestName="SubmergedQuest1", QuestNumber=1, MobName="Reef Bandit", QuestNpc=Vector3.new(10778.875,-2087.724,9265.184), MobPosition=Vector3.new(11019.132,-2146.068,9342.392), Travel="Submerged"},
    {MinLevel=2625, MaxLevel=2649, QuestName="SubmergedQuest1", QuestNumber=2, MobName="Coral Pirate", QuestNpc=Vector3.new(10778.875,-2087.724,9265.184), MobPosition=Vector3.new(10808.601,-2030.361,9364.233), Travel="Submerged"},
    {MinLevel=2650, MaxLevel=2674, QuestName="SubmergedQuest2", QuestNumber=1, MobName="Sea Chanter", QuestNpc=Vector3.new(10880.686,-2086.200,10032.624), MobPosition=Vector3.new(10671.272,-2057.592,10047.259), Travel="Submerged"},
    {MinLevel=2675, MaxLevel=2699, QuestName="SubmergedQuest2", QuestNumber=2, MobName="Ocean Prophet", QuestNpc=Vector3.new(10880.686,-2086.200,10032.624), MobPosition=Vector3.new(11008.520,-2007.728,10223.079), Travel="Submerged"},
    {MinLevel=2700, MaxLevel=2724, QuestName="SubmergedQuest3", QuestNumber=1, MobName="High Disciple", QuestNpc=Vector3.new(9640.088,-1992.445,9613.652), MobPosition=Vector3.new(9750.416,-1966.939,9753.360), Travel="Submerged"},
    {MinLevel=2725, MaxLevel=math.huge, QuestName="SubmergedQuest3", QuestNumber=2, MobName="Grand Devotee", QuestNpc=Vector3.new(9640.088,-1992.445,9613.652), MobPosition=Vector3.new(9611.705,-1993.471,9882.688), Travel="Submerged"},
}

-- ==================== BOSS QUEST DATA (3 SEA — ĐÃ HIỆU CHỈNH TỌA ĐỘ CHUẨN) ====================
local BossQuestsSea1 = {
    {MinLevel=25, MaxLevel=29, QuestName="JungleQuest", QuestNumber=3, MobName="The Gorilla King", KillCount=1, IsBoss=true, MinReward=6000, QuestNpc=Vector3.new(-1598.089,37.0,153.378), MobPosition=Vector3.new(-1243.000,22.0,-493.000)},
    {MinLevel=55, MaxLevel=59, QuestName="BuggyQuest1", QuestNumber=3, MobName="Bobby", KillCount=1, IsBoss=true, MinReward=8000, QuestNpc=Vector3.new(-1141.075,18.0,3831.550), MobPosition=Vector3.new(-1145.000,22.0,4300.000)},
    {MinLevel=110, MaxLevel=119, QuestName="SnowQuest", QuestNumber=3, MobName="Yeti", KillCount=1, IsBoss=true, MinReward=10000, QuestNpc=Vector3.new(1389.745,88.152,-1298.908), MobPosition=Vector3.new(1340.000,106.0,-1385.000)},
    {MinLevel=130, MaxLevel=149, QuestName="MarineQuest2", QuestNumber=2, MobName="Vice Admiral", KillCount=1, IsBoss=true, MinReward=12000, QuestNpc=Vector3.new(-5039.586,28.0,4324.680), MobPosition=Vector3.new(-5036.000,30.0,4317.000)},
    {MinLevel=175, MaxLevel=199, QuestName="PrisonerQuest", QuestNumber=3, MobName="Warden", KillCount=1, IsBoss=true, MinReward=12000, QuestNpc=Vector3.new(5308.931,18.0,475.121), MobPosition=Vector3.new(5230.000,22.0,740.000)},
    {MinLevel=200, MaxLevel=224, QuestName="ImpelQuest", QuestNumber=1, MobName="Chief Warden", KillCount=1, IsBoss=true, MinReward=13000, QuestNpc=Vector3.new(5308.931,18.0,475.121), MobPosition=Vector3.new(5230.000,22.0,740.000)},
    {MinLevel=225, MaxLevel=249, QuestName="ImpelQuest", QuestNumber=2, MobName="Swan", KillCount=1, IsBoss=true, MinReward=14000, QuestNpc=Vector3.new(5308.931,18.0,475.121), MobPosition=Vector3.new(5230.000,22.0,740.000)},
    {MinLevel=350, MaxLevel=374, QuestName="MagmaQuest", QuestNumber=3, MobName="Magma Admiral", KillCount=1, IsBoss=true, MinReward=15000, QuestNpc=Vector3.new(-5313.370,18.0,8515.294), MobPosition=Vector3.new(-5530.000,25.0,8468.000)},
    {MinLevel=425, MaxLevel=449, QuestName="FishmanQuest", QuestNumber=3, MobName="Fishman Lord", KillCount=1, IsBoss=true, MinReward=15000, QuestNpc=Vector3.new(61122.652,18.497,1569.400), MobPosition=Vector3.new(61350.000,31.0,1113.000), Entrance=Vector3.new(61163.852,11.680,1819.785)},
    {MinLevel=500, MaxLevel=524, QuestName="SkyExp1Quest", QuestNumber=3, MobName="Wysper", KillCount=1, IsBoss=true, MinReward=15000, QuestNpc=Vector3.new(-7859.098,5544.190,-381.476), MobPosition=Vector3.new(-7925.000,5550.0,-636.000), Entrance=Vector3.new(-7894.618,5547.142,-380.291)},
    {MinLevel=575, MaxLevel=624, QuestName="SkyExp2Quest", QuestNumber=3, MobName="Thunder God", KillCount=1, IsBoss=true, MinReward=18000, QuestNpc=Vector3.new(-7906.816,5634.663,-1411.992), MobPosition=Vector3.new(-7800.000,5620.0,-1600.000), Entrance=Vector3.new(-7894.618,5547.142,-380.291)},
    {MinLevel=675, MaxLevel=699, QuestName="FountainQuest", QuestNumber=3, MobName="Cyborg", KillCount=1, IsBoss=true, MinReward=20000, QuestNpc=Vector3.new(5259.820,37.350,4050.029), MobPosition=Vector3.new(6041.000,72.0,3875.000)},
}

local BossQuestsSea2 = {
    {MinLevel=750, MaxLevel=774, QuestName="Area1Quest", QuestNumber=3, MobName="Diamond", KillCount=1, IsBoss=true, MinReward=20000, QuestNpc=Vector3.new(-429.544,71.770,1836.182), MobPosition=Vector3.new(-1736.000,198.0,-236.000)},
    {MinLevel=850, MaxLevel=874, QuestName="Area2Quest", QuestNumber=3, MobName="Jeremy", KillCount=1, IsBoss=true, MinReward=20000, QuestNpc=Vector3.new(638.438,71.770,918.283), MobPosition=Vector3.new(2173.000,448.0,853.000)},
    {MinLevel=925, MaxLevel=949, QuestName="MarineQuest3", QuestNumber=3, MobName="Orbitus", KillCount=1, IsBoss=true, MinReward=22000, QuestNpc=Vector3.new(-2440.796,71.714,-3216.068), MobPosition=Vector3.new(-2085.000,75.0,-4208.000)},
    {MinLevel=1000, MaxLevel=1049, QuestName="SnowMountainQuest", QuestNumber=3, MobName="Don Swan", KillCount=1, IsBoss=true, MinReward=25000, RequiresFlamingo=true, QuestNpc=Vector3.new(609.859,400.120,-5372.259), MobPosition=Vector3.new(2288.000,20.0,863.000), MobEntrance=Vector3.new(2284.912,15.152,905.483)},
    {MinLevel=1150, MaxLevel=1174, QuestName="IceSideQuest", QuestNumber=3, MobName="Smoke Admiral", KillCount=1, IsBoss=true, MinReward=25000, QuestNpc=Vector3.new(-6064.069,18.0,-4902.979), MobPosition=Vector3.new(-5078.000,25.0,-5352.000)},
    {MinLevel=1400, MaxLevel=1424, QuestName="FrostQuest", QuestNumber=3, MobName="Awakened Ice Admiral", KillCount=1, IsBoss=true, MinReward=25000, QuestNpc=Vector3.new(5667.658,28.0,-6486.090), MobPosition=Vector3.new(6400.000,340.0,-6890.000)},
    {MinLevel=1475, MaxLevel=1499, QuestName="ForgottenQuest", QuestNumber=3, MobName="Tide Keeper", KillCount=1, IsBoss=true, MinReward=25000, QuestNpc=Vector3.new(-3054.445,235.544,-10142.819), MobPosition=Vector3.new(-3570.000,123.0,-11556.000)},
}

local BossQuestsSea3 = {
    {MinLevel=1550, MaxLevel=1574, QuestName="PiratePortQuest", QuestNumber=3, MobName="Stone", KillCount=1, IsBoss=true, MinReward=25000, QuestNpc=Vector3.new(-290.075,42.903,5581.590), MobPosition=Vector3.new(-1085.000,40.000,6779.000)},
    {MinLevel=1675, MaxLevel=1699, QuestName="VenomCrewQuest", AltQuestNames={"AmazonQuest2"}, QuestNumber=3, MobName="Hydra Leader", KillCount=1, IsBoss=true, MinReward=25000, QuestNpc=Vector3.new(5206.402,1004.105,748.350), MobPosition=Vector3.new(5821.898,1019.095,-73.719)},
    {MinLevel=1750, MaxLevel=1774, QuestName="MarineTreeIsland", QuestNumber=3, MobName="Kilo Admiral", KillCount=1, IsBoss=true, MinReward=25000, QuestNpc=Vector3.new(2180.541,27.816,-6741.550), MobPosition=Vector3.new(2846.000,433.000,-7100.000)},
    {MinLevel=1875, MaxLevel=1899, QuestName="DeepForestIsland", QuestNumber=3, MobName="Captain Elephant", KillCount=1, IsBoss=true, MinReward=25000, QuestNpc=Vector3.new(-13234.040,331.488,-7625.401), MobPosition=Vector3.new(-13221.000,325.000,-8405.000)},
    {MinLevel=1950, MaxLevel=1974, QuestName="DeepForestIsland2", QuestNumber=3, MobName="Beautiful Pirate", KillCount=1, IsBoss=true, MinReward=25000, QuestNpc=Vector3.new(-12680.382,389.971,-9902.020), MobPosition=Vector3.new(5182.000,25.000,-20.000), MobEntrance=Vector3.new(5314.547,22.536,-125.942)},
    {MinLevel=2175, MaxLevel=2199, QuestName="IceCreamIslandQuest", QuestNumber=3, MobName="Cake Queen", KillCount=1, IsBoss=true, MinReward=25000, QuestNpc=Vector3.new(-820.648,65.820,-10965.796), MobPosition=Vector3.new(-821.000,66.000,-10965.000)},
}

local findBoss
local function getAvailableBossQuest(level, includeReplicated, skipMap, canEnterFn)
    local bossTable
    if WorldSea == 1 then bossTable = BossQuestsSea1
    elseif WorldSea == 2 then bossTable = BossQuestsSea2
    elseif WorldSea == 3 then bossTable = BossQuestsSea3
    else bossTable = BossQuestsSea1
    end

    local now = os.clock()
    for _, bossQuest in ipairs(bossTable) do
        if level >= bossQuest.MinLevel and level <= bossQuest.MaxLevel then
            local cooldownUntil = skipMap and skipMap[bossQuest.MobName]
            if (not cooldownUntil or now >= cooldownUntil)
                and (not canEnterFn or canEnterFn(bossQuest)) then
                local bossMob = findBoss(bossQuest.MobName, includeReplicated)
                if bossMob then
                    return bossQuest, bossMob
                end
            end
        end
    end
    return nil, nil
end
-- ==================== BOSS DATA (3 SEA — ĐÃ SỬA TỌA ĐỘ & TÊN MỚI NHẤT) ====================
local BossesSea1 = {
    {Name="The Gorilla King", Level=25,   Position=Vector3.new(-1243,22,-493)},
    {Name="Bobby",            Level=55,   Position=Vector3.new(-1145,22,4300)},
    {Name="Yeti",             Level=110,  Position=Vector3.new(1340,106,-1385)},
    {Name="Vice Admiral",     Level=130,  Position=Vector3.new(-5036,30,4317)},
    {Name="Warden",           Level=175,  Position=Vector3.new(5230,22,740)},
    {Name="Chief Warden",     Level=200,  Position=Vector3.new(5230,22,740)},
    {Name="Swan",             Level=225,  Position=Vector3.new(5230,22,740)},
    {Name="Magma Admiral",    Level=350,  Position=Vector3.new(-5530,25,8468)},
    {Name="Fishman Lord",     Level=425,  Position=Vector3.new(61350,31,1113)},
    {Name="Wysper",           Level=500,  Position=Vector3.new(-7925,5550,-636)},
    {Name="Thunder God",      Level=575,  Position=Vector3.new(-7800,5620,-1600)},
    {Name="Cyborg",           Level=675,  Position=Vector3.new(6041,72,3875)},
}
local BossesSea2 = {
    {Name="Diamond",          Level=750,  Position=Vector3.new(-1736,198,-236)},
    {Name="Jeremy",           Level=850,  Position=Vector3.new(2173,448,853)},
    {Name="Orbitus",          Level=925,  Position=Vector3.new(-2085,75,-4208)},
    {Name="Don Swan",         Level=1000, Position=Vector3.new(2288,20,863)},
    {Name="Smoke Admiral",    Level=1150, Position=Vector3.new(-5078,25,-5352)},
    {Name="Tide Keeper",      Level=1475, Position=Vector3.new(-3570,123,-11556)},
    {Name="Darkbeard",        Level=1000, Position=Vector3.new(3876,28,-3820)},
    {Name="Order",            Level=1250, Position=Vector3.new(-6221,20,-5045)},
    {Name="Cursed Captain",   Level=1325, Position=Vector3.new(917,181,33422)},
    {Name="Awakened Ice Admiral", Level=1400, Position=Vector3.new(6400,340,-6890)},
}
local BossesSea3 = {
    {Name="Stone",            Level=1550, Position=Vector3.new(-1085,40,6779)},
    {Name="Hydra Leader",     Level=1675, Position=Vector3.new(5822,1019,-74)},
    {Name="Kilo Admiral",     Level=1750, Position=Vector3.new(2846,433,-7100)},
    {Name="Captain Elephant", Level=1875, Position=Vector3.new(-13221,325,-8405)},
    {Name="Beautiful Pirate", Level=1950, Position=Vector3.new(5182,25,-20)},
    {Name="Longma",           Level=2000, Position=Vector3.new(-10248,354,-9306)},
    {Name="Soul Reaper",      Level=2100, Position=Vector3.new(-9516,316,6691)},
    {Name="Cake Queen",       Level=2175, Position=Vector3.new(-821,66,-10965)},
    {Name="Cake Prince",      Level=2300, Position=Vector3.new(-2021,45,-12028)},
    {Name="Dough King",       Level=2300, Position=Vector3.new(-2021,45,-12028)},
    {Name="rip_indra True Form", Level=5000, Position=Vector3.new(-5359,424,-2735)},
    {Name="Krampus (Sự kiện Giáng Sinh 2026)", Level=2800, Position=Vector3.new(-1150,35,-14446)},
    {Name="Ancient Beast (Sea Dungeon U31)", Level=3200, Position=Vector3.new(-42000,80,500)},
    {Name="Kitsune Lord (Sea Dungeon U31)", Level=3500, Position=Vector3.new(-42000,80,500)},
    {Name="Gas Knight (Sea Dungeon U31)", Level=4000, Position=Vector3.new(-42000,80,500)},
    {Name="Lucien (Dungeon Hub cũ / Lair U31)", Level=4500, Position=Vector3.new(-42000,80,500)},
    {Name="Zero (Sea Dungeon U31)", Level=5000, Position=Vector3.new(-42000,80,500)},
}

-- ==================== RAID CHIPS ====================
local RaidChips = {
    "Flame", "Ice", "Sand", "Dark", "Light", "Magma",
    "Quake", "Buddha", "Spider", "Rumble", "Phoenix", "Dough"
}

-- ==================== NPC QUAN TRỌNG (ĐẦY ĐỦ 3 SEA — CẬP NHẬT UPDATE 30) ====================
local ImportantNPCs = {}
if WorldSea == 1 then
    ImportantNPCs = {
        {Name="Blox Fruit Gacha (Shady Zioles — Middle Town)", Island="Middle Town", Position=Vector3.new(-655, 30, 1550), SearchNames={"Shady Zioles", "Blox Fruit Gacha", "Zioles"}},
        {Name="Secrets Master (Middle Town — U30)",            Island="Middle Town", Position=Vector3.new(-655, 42, 1550), SearchNames={"Secrets Master", "Secret Master"}},
        {Name="Experienced Captain (Qua Biển 2 — Middle Town)",Island="Middle Town", Position=Vector3.new(-578, 12, 1655), SearchNames={"Experienced Captain"}},
        {Name="Blox Fruit Dealer (Middle Town)",               Island="Middle Town", Position=Vector3.new(-655, 24, 1550), SearchNames={"Blox Fruit Dealer"}},
        {Name="Aura Editor (Màu Haki — Middle Town)",          Island="Middle Town", Position=Vector3.new(-655, 24, 1550), SearchNames={"Aura Editor", "Barista Cousin"}},
        {Name="Military Detective (Quest Sea 2 — Prison)",     Island="Prison",      Position=Vector3.new(4849, 20, 720),  SearchNames={"Military Detective"}},
        {Name="Remove Blox Fruit (Xóa Trái — Prison)",         Island="Prison",      Position=Vector3.new(4875, 20, 735),  SearchNames={"Remove Blox Fruit", "Blox Fruit Remover"}},
        {Name="Ability Teacher (Haki/Geppo/Soru — Frozen)",    Island="Frozen Village", Position=Vector3.new(1347, 40, -1325), SearchNames={"Ability Teacher"}},
        {Name="Instinct Teacher (Haki Quan Sát — Upper Sky)",  Island="Upper Skylands (Đảo Trời 2)", Position=Vector3.new(-7894, 5552, -380), SearchNames={"Instinct Teacher", "Observation"}, Portal=Vector3.new(-7894.618, 5547.142, -380.291)},
        {Name="Mad Scientist (Skylands — Secret U30)",         Island="Skylands",    Position=Vector3.new(-4839, 720, -2620), SearchNames={"Mad Scientist"}},
        {Name="Hasan (Secret Dealer — Desert)",                Island="Desert",      Position=Vector3.new(944, 24, 4373), SearchNames={"Hasan"}},
        {Name="Dark Step Teacher (Pirate Village)",            Island="Pirate Village", Position=Vector3.new(-1182, 24, 3851), SearchNames={"Dark Step Teacher", "Sanji", "Parlus"}},
        {Name="Water Kung Fu Teacher (Underwater City)",       Island="Underwater City", Position=Vector3.new(61163, 24, 1819), SearchNames={"Water Kung-fu Teacher", "Water Kung Fu Teacher", "Daigrock"}, Portal=Vector3.new(61163.852, 11.680, 1819.785)},
        {Name="Sword Dealer (Middle Town / Starter)",          Island="Middle Town", Position=Vector3.new(-655, 24, 1550), SearchNames={"Sword Dealer", "Sword Dealer of the West"}},
        {Name="Boat Dealer (Starter Island)",                  Island="Starter Island", Position=Vector3.new(1071, 20, 1518), SearchNames={"Boat Dealer"}},
        {Name="Luxury Boat Dealer (Jungle)",                   Island="Jungle",      Position=Vector3.new(-1542, 32, 144), SearchNames={"Luxury Boat Dealer"}},
        {Name="Santa Claws (Shop: Elf 250 · Santa 500 · Sleigh 1000)", Island="North Pole", Position=Vector3.new(1080, 45, -1620), SearchNames={"Santa Claws"}},
        {Name="Magic Elf (Shop: 2xEXP 50 · Refund 75 · Race 100)",     Island="North Pole", Position=Vector3.new(1080, 45, -1620), SearchNames={"Magic Elf"}},
        {Name="Greedy Elf (Shop: 200 Frags 50 · 500 Frags 100)",       Island="North Pole", Position=Vector3.new(1080, 45, -1620), SearchNames={"Greedy Elf"}},
    }
elseif WorldSea == 2 then
    ImportantNPCs = {
        {Name="Blox Fruit Gacha (Zioles — Café)",              Island="Café",        Position=Vector3.new(-379, 75, 254), SearchNames={"Blox Fruit Gacha", "Zioles", "Shady Zioles"}},
        {Name="Blox Fruit Dealer (Café)",                      Island="Café",        Position=Vector3.new(-438, 75, 286), SearchNames={"Blox Fruit Dealer"}},
        {Name="Alchemist (Nâng Tộc V2 — Green Zone)",          Island="Green Zone",  Position=Vector3.new(-2779, 75, -3570), SearchNames={"Alchemist"}},
        {Name="Arowe (Nâng Tộc V3 — Kingdom of Rose)",         Island="Kingdom of Rose", Position=Vector3.new(-1981, 125, -75), SearchNames={"Arowe"}},
        {Name="Bartilo (Nhiệm vụ Sea 3 — Café)",               Island="Café",        Position=Vector3.new(-460, 75, 300), SearchNames={"Bartilo"}},
        {Name="Trevor (Mở cửa Don Swan — Mansion)",            Island="Mansion",     Position=Vector3.new(-390, 332, 620), SearchNames={"Trevor"}},
        {Name="King Red Head (Qua Biển 3)",                    Island="Kingdom of Rose", Position=Vector3.new(-360, 75, 390), SearchNames={"King Red Head", "Mr. Captain"}},
        {Name="Mysterious Man (Law Raid / Raid Chip)",         Island="Hot and Cold", Position=Vector3.new(-5700, 28, -4900), SearchNames={"Mysterious Scientist", "Mysterious Man", "Arlthfae"}},
        {Name="Awakening Expert (Thức tỉnh — Hot & Cold)",     Island="Hot and Cold", Position=Vector3.new(-5700, 28, -4900), SearchNames={"Awakening Expert"}},
        {Name="Plokster (Đổi Chỉ Số — Kingdom of Rose)",       Island="Kingdom of Rose", Position=Vector3.new(-360, 75, 390), SearchNames={"Plokster"}},
        {Name="Nerd (Kiểm tra phụ kiện — Café)",               Island="Café",        Position=Vector3.new(-379, 75, 254), SearchNames={"Nerd"}},
        {Name="Sword Dealer (Kingdom of Rose)",                Island="Kingdom of Rose", Position=Vector3.new(-400, 75, 300), SearchNames={"Sword Dealer"}},
        {Name="Ability Teacher (Kingdom of Rose)",             Island="Kingdom of Rose", Position=Vector3.new(-380, 75, 310), SearchNames={"Ability Teacher"}},
        {Name="Mad Scientist (Electric V1 — Hot & Cold)",      Island="Hot and Cold", Position=Vector3.new(-5700, 28, -4900), SearchNames={"Mad Scientist"}},
        {Name="Santa Claws (Shop: Elf 250 · Santa 500 · Sleigh 1000)", Island="North Pole", Position=Vector3.new(-4950, 45, -1650), SearchNames={"Santa Claws"}},
        {Name="Magic Elf (Shop: 2xEXP 50 · Refund 75 · Race 100)",     Island="North Pole", Position=Vector3.new(-4950, 45, -1650), SearchNames={"Magic Elf"}},
        {Name="Greedy Elf (Shop: 200 Frags 50 · 500 Frags 100)",       Island="North Pole", Position=Vector3.new(-4950, 45, -1650), SearchNames={"Greedy Elf"}},
    }
elseif WorldSea == 3 then
    ImportantNPCs = {
        {Name="Blox Fruit Gacha / Festive Gacha (Zioles — Mansion)", Island="Floating Turtle", Position=Vector3.new(-12548, 338, -7486), SearchNames={"Blox Fruit Gacha", "Zioles", "Shady Zioles"}},
        {Name="Mysterious Scientist (Skill Tree · Fruit Shards U31)", Island="Castle on the Sea", Position=Vector3.new(-5044, 316, -2812), SearchNames={"Mysterious Scientist", "Awakenings Expert", "Scientist"}},
        {Name="Santa Claus / Tree Elf (North Pole · Candy Land)",   Island="Candy Land", Position=Vector3.new(-1150, 28, -14446), SearchNames={"Santa Claus", "Santa", "Tree Elf"}},
        {Name="Santa Claws (Shop: Elf 250 · Santa 500 · Sleigh 1000)", Island="Candy Land", Position=Vector3.new(-1150, 28, -14446), SearchNames={"Santa Claws"}},
        {Name="Magic Elf (Shop: 2xEXP 50 · Refund 75 · Race 100)",     Island="Candy Land", Position=Vector3.new(-1150, 28, -14446), SearchNames={"Magic Elf"}},
        {Name="Greedy Elf (Shop: 200 Frags 50 · 500 Frags 100)",       Island="Candy Land", Position=Vector3.new(-1150, 28, -14446), SearchNames={"Greedy Elf"}},
        {Name="Chef Trainer (Subclass U31 — Shipwright+10SB+3kF)",     Island="Tiki Outpost", Position=Vector3.new(-16269, 65, 1373), SearchNames={"Chef Trainer", "Chef"}},
        {Name="Blox Fruit Dealer (Port Town / Mansion)",       Island="Port Town",   Position=Vector3.new(-290, 46, 5370), SearchNames={"Blox Fruit Dealer"}},
        {Name="Elite Hunter (Castle on the Sea)",              Island="Castle on the Sea", Position=Vector3.new(-5418, 316, -2822), SearchNames={"Elite Hunter"}},
        {Name="Remove Blox Fruit (Castle on the Sea)",         Island="Castle on the Sea", Position=Vector3.new(-5044, 316, -2812), SearchNames={"Remove Blox Fruit", "Blox Fruit Remover"}},
        {Name="Submarine Worker (Đi Submerged — Tiki)",        Island="Tiki Outpost", Position=Vector3.new(-16269, 30, 1373), SearchNames={"Submarine Worker"}},
        {Name="Death King (Đổi Xương — Haunted Castle)",       Island="Haunted Castle", Position=Vector3.new(-9516, 172, 6078), SearchNames={"Death King"}},
        {Name="Dragon Hunter (Dojo — Hydra Island)",           Island="Hydra Island", Position=Vector3.new(5749, 612, -276), SearchNames={"Dragon Hunter", "Dojo Trainer"}},
        {Name="Ancient One / Temple of Time (Great Tree)",     Island="Great Tree",  Position=Vector3.new(28286, 14896, 105), SearchNames={"Ancient One", "Mysterious Force"}},
        {Name="Plokster (Đổi Chỉ Số — Castle on the Sea)",     Island="Castle on the Sea", Position=Vector3.new(-5044, 316, -2812), SearchNames={"Plokster"}},
        {Name="Barista Cousin (Màu Haki)",                     Island="Castle on the Sea", Position=Vector3.new(-5044, 316, -2812), SearchNames={"Barista Cousin", "Aura Editor"}},
        {Name="Advanced Weapon Dealer (Port Town)",            Island="Port Town",   Position=Vector3.new(-310, 46, 5380), SearchNames={"Advanced Weapon Dealer"}},
        {Name="Mad Scientist (Electric V1 — Castle on the Sea)", Island="Castle on the Sea", Position=Vector3.new(-5044, 316, -2812), SearchNames={"Mad Scientist"}},
    }
end
