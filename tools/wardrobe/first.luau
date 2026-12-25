-- Made by tools/outfits/build.py together with assets/GG_Hair.glb and assets/GG_Sets.glb. Do not change it by hand.
-- The meshes of every hairstyle and set piece. Middle and Size are in studs, measured from the middle of Part, or from the spot
-- of the slot (see OutfitModels) when there is none. Covers means that the body part is not seen, and Top is what goes under hats.
return {
	Head_SugarEars = {
		{ Mesh = "Head_SugarEars", Middle = Vector3.new(-0.0011, 0.625, -0.345), Size = Vector3.new(1.2868, 1.0952, 0.9127) },
	},
	Outfit_SugarPuff = {
		{ Mesh = "Outfit_SugarPuff__UpperTorso", Middle = Vector3.new(0.0013, -0.0514, 0.102), Size = Vector3.new(2.2553, 2.3371, 1.7665), Part = "UpperTorso", Covers = true },
		{ Mesh = "Outfit_SugarPuff__UpperArm", Middle = Vector3.new(-0.0037, 0.01, -0.0068), Size = Vector3.new(1.4006, 1.3, 1.4152), Part = "UpperArm", Covers = true },
		{ Mesh = "Outfit_SugarPuff__LowerArm", Middle = Vector3.new(0.0067, 0.025, 0.0042), Size = Vector3.new(1.5148, 1.11, 1.5101), Part = "LowerArm", Covers = true },
	},
	Legs_SugarPleats = {
		{ Mesh = "Legs_SugarPleats__LowerTorso", Middle = Vector3.new(-0, -0.32, 0), Size = Vector3.new(3.0895, 1.12, 2.3342), Part = "LowerTorso", Covers = true },
		{ Mesh = "Legs_SugarPleats__UpperLeg", Middle = Vector3.new(0, 0.21, 0), Size = Vector3.new(1.06, 0.78, 1.06), Part = "UpperLeg" },
	},
	Feet_SugarStripes = {
		{ Mesh = "Feet_SugarStripes__LowerLeg", Middle = Vector3.new(-0, 0.02, 0), Size = Vector3.new(1.1249, 1.28, 1.1213), Part = "LowerLeg", Covers = true },
		{ Mesh = "Feet_SugarStripes__Foot", Middle = Vector3.new(0, 0.2229, -0.17), Size = Vector3.new(1.0999, 0.7658, 1.5399), Part = "Foot", Covers = true },
	},
	Back_BunnyPack = {
		{ Mesh = "Back_BunnyPack", Middle = Vector3.new(0.0033, -0.5546, -0.0907), Size = Vector3.new(4.1302, 3.0871, 2.4815) },
	},
	Hand_SugarSatchel = {
		{ Mesh = "Hand_SugarSatchel", Middle = Vector3.new(0.0203, -0.293, 0.1166), Size = Vector3.new(0.8413, 1.0539, 0.6264) },
	},
	Head_PawClip = {
		{ Mesh = "Head_PawClip", Middle = Vector3.new(-0.5073, 0.3724, -0.6328), Size = Vector3.new(0.5543, 0.7074, 0.4009) },
	},
	Outfit_PawHoodie = {
		{ Mesh = "Outfit_PawHoodie__UpperTorso", Middle = Vector3.new(0.0024, -0.0614, 0.0944), Size = Vector3.new(2.2762, 2.3571, 1.7512), Part = "UpperTorso", Covers = true },
		{ Mesh = "Outfit_PawHoodie__UpperArm", Middle = Vector3.new(0.0002, 0.01, -0.0016), Size = Vector3.new(1.4243, 1.3, 1.3995), Part = "UpperArm", Covers = true },
		{ Mesh = "Outfit_PawHoodie__LowerArm", Middle = Vector3.new(0.006, 0.025, -0.0073), Size = Vector3.new(1.5353, 1.11, 1.5263), Part = "LowerArm", Covers = true },
	},
	Legs_InkPleats = {
		{ Mesh = "Legs_InkPleats__LowerTorso", Middle = Vector3.new(0, -0.32, 0), Size = Vector3.new(3.0876, 1.12, 2.3322), Part = "LowerTorso", Covers = true },
		{ Mesh = "Legs_InkPleats__UpperLeg", Middle = Vector3.new(0, 0.21, 0), Size = Vector3.new(1.06, 0.78, 1.06), Part = "UpperLeg" },
	},
	Feet_PawRunners = {
		{ Mesh = "Feet_PawRunners__LowerLeg", Middle = Vector3.new(-0, -0.25, 0.0019), Size = Vector3.new(1.3593, 0.78, 1.3714), Part = "LowerLeg" },
		{ Mesh = "Feet_PawRunners__Foot", Middle = Vector3.new(0, 0.2235, -0.1725), Size = Vector3.new(1.0918, 0.767, 1.5973), Part = "Foot", Covers = true },
	},
	Back_CatBag = {
		{ Mesh = "Back_CatBag", Middle = Vector3.new(-0.2828, -0.5402, -0.8658), Size = Vector3.new(2.231, 3.1784, 2.5456) },
	},
	Head_BlossomPin = {
		{ Mesh = "Head_BlossomPin", Middle = Vector3.new(-0.6507, 0.2493, -0.5061), Size = Vector3.new(0.986, 1.7034, 0.8649) },
	},
	Outfit_Blossom = {
		{ Mesh = "Outfit_Blossom__UpperTorso", Middle = Vector3.new(0.0016, -0.3523, -0.0229), Size = Vector3.new(2.265, 2.3446, 1.7478), Part = "UpperTorso", Covers = true },
		{ Mesh = "Outfit_Blossom__UpperArm", Middle = Vector3.new(0.0129, 0.01, 0.0057), Size = Vector3.new(1.291, 1.3, 1.3128), Part = "UpperArm", Covers = true },
		{ Mesh = "Outfit_Blossom__LowerArm", Middle = Vector3.new(0.0161, -0.21, 0.2332), Size = Vector3.new(1.5922, 1.58, 2.2535), Part = "LowerArm", Covers = true },
	},
	Legs_BlossomPleats = {
		{ Mesh = "Legs_BlossomPleats__LowerTorso", Middle = Vector3.new(-0, -0.32, 0), Size = Vector3.new(3.0895, 1.12, 2.3342), Part = "LowerTorso", Covers = true },
		{ Mesh = "Legs_BlossomPleats__UpperLeg", Middle = Vector3.new(0, 0.0028, -0.0507), Size = Vector3.new(1.1162, 1.1944, 1.2176), Part = "UpperLeg" },
	},
	Feet_BlossomBoots = {
		{ Mesh = "Feet_BlossomBoots__LowerLeg", Middle = Vector3.new(0, -0.0268, -0), Size = Vector3.new(1.4137, 1.3736, 1.2768), Part = "LowerLeg", Covers = true },
		{ Mesh = "Feet_BlossomBoots__Foot", Middle = Vector3.new(0, 0.2, -0.17), Size = Vector3.new(1.0599, 0.72, 1.4569), Part = "Foot", Covers = true },
	},
	Back_BlossomTrain = {
		{ Mesh = "Back_BlossomTrain", Middle = Vector3.new(-0.0349, -1.7134, 0.1244), Size = Vector3.new(4.8775, 3.4336, 3.2337) },
	},
	Head_NeonCat = {
		{ Mesh = "Head_NeonCat", Middle = Vector3.new(0, 0.3728, -0.2658), Size = Vector3.new(2.0842, 1.6292, 0.9917) },
	},
	Outfit_NeonBomber = {
		{ Mesh = "Outfit_NeonBomber__UpperTorso", Middle = Vector3.new(0.0041, -0.003, -0.0105), Size = Vector3.new(2.2814, 2.114, 1.448), Part = "UpperTorso", Covers = true },
		{ Mesh = "Outfit_NeonBomber__UpperArm", Middle = Vector3.new(-0.0069, 0.01, 0.0086), Size = Vector3.new(1.3591, 1.3, 1.3565), Part = "UpperArm", Covers = true },
		{ Mesh = "Outfit_NeonBomber__LowerArm", Middle = Vector3.new(-0.0094, 0.025, 0.0056), Size = Vector3.new(1.5279, 1.11, 1.5398), Part = "LowerArm", Covers = true },
	},
	Legs_NeonShorts = {
		{ Mesh = "Legs_NeonShorts__LowerTorso", Middle = Vector3.new(0, -0.3597, -0.0894), Size = Vector3.new(2.2081, 1.2393, 1.4114), Part = "LowerTorso", Covers = true },
		{ Mesh = "Legs_NeonShorts__UpperLeg", Middle = Vector3.new(-0.0048, 0.25, -0.0063), Size = Vector3.new(1.1954, 0.74, 1.2514), Part = "UpperLeg" },
	},
	Feet_NeonBoots = {
		{ Mesh = "Feet_NeonBoots__LowerLeg", Middle = Vector3.new(0, -0.03, -0.0248), Size = Vector3.new(1.3129, 1.38, 1.3128), Part = "LowerLeg", Covers = true },
		{ Mesh = "Feet_NeonBoots__Foot", Middle = Vector3.new(0, 0.23, -0.17), Size = Vector3.new(1.1, 0.78, 1.54), Part = "Foot", Covers = true },
	},
	Back_NeonGuitar = {
		{ Mesh = "Back_NeonGuitar", Middle = Vector3.new(0, 0.1383, -0.1335), Size = Vector3.new(2.4876, 3.9864, 2.3921) },
	},
	Hand_NeonPhone = {
		{ Mesh = "Hand_NeonPhone", Middle = Vector3.new(0.508, 0.371, 0.0152), Size = Vector3.new(1.453, 1.4586, 0.8458) },
	},
	Head_RamHorns = {
		{ Mesh = "Head_RamHorns", Middle = Vector3.new(0, 0.3679, 0.084), Size = Vector3.new(3.1499, 1.2986, 0.8105) },
	},
	Outfit_GothicLace = {
		{ Mesh = "Outfit_GothicLace__UpperTorso", Middle = Vector3.new(-0.0043, -0.0405, -0.0339), Size = Vector3.new(2.2816, 2.0389, 1.4951), Part = "UpperTorso", Covers = true },
		{ Mesh = "Outfit_GothicLace__UpperArm", Middle = Vector3.new(-0.0069, 0.03, 0.0099), Size = Vector3.new(1.3858, 1.34, 1.3959), Part = "UpperArm", Covers = true },
		{ Mesh = "Outfit_GothicLace__LowerArm", Middle = Vector3.new(-0.0057, 0.02, -0.0081), Size = Vector3.new(1.4415, 1.12, 1.5081), Part = "LowerArm", Covers = true },
		{ Mesh = "Outfit_GothicLace__Hand", Middle = Vector3.new(0, -0.015, 0), Size = Vector3.new(1.0299, 0.35, 1.03), Part = "Hand", Covers = true },
	},
	Legs_GothicRuffle = {
		{ Mesh = "Legs_GothicRuffle__LowerTorso", Middle = Vector3.new(0, -0.39, 0), Size = Vector3.new(3.4248, 1.26, 2.6447), Part = "LowerTorso", Covers = true },
		{ Mesh = "Legs_GothicRuffle__UpperLeg", Middle = Vector3.new(0, 0.21, 0), Size = Vector3.new(1.06, 0.78, 1.06), Part = "UpperLeg" },
	},
	Feet_GothicJanes = {
		{ Mesh = "Feet_GothicJanes__UpperLeg", Middle = Vector3.new(0, -0.46, -0), Size = Vector3.new(1.0995, 0.32, 1.0996), Part = "UpperLeg" },
		{ Mesh = "Feet_GothicJanes__LowerLeg", Middle = Vector3.new(0.0008, 0, 0.0039), Size = Vector3.new(1.0868, 1.28, 1.0991), Part = "LowerLeg", Covers = true },
		{ Mesh = "Feet_GothicJanes__Foot", Middle = Vector3.new(0, 0.23, -0.17), Size = Vector3.new(1.0427, 0.78, 1.4264), Part = "Foot", Covers = true },
	},
	Back_LambTail = {
		{ Mesh = "Back_LambTail", Middle = Vector3.new(-0.6638, -2.0469, 0.5709), Size = Vector3.new(2.5335, 2.8692, 1.5732) },
	},
	Neck_PinkPhones = {
		{ Mesh = "Neck_PinkPhones", Middle = Vector3.new(0, 0.1285, -0.0529), Size = Vector3.new(1.7111, 0.6419, 1.4616) },
	},
	Outfit_RoseCardigan = {
		{ Mesh = "Outfit_RoseCardigan__UpperTorso", Middle = Vector3.new(0.0084, -0.0732, 0.004), Size = Vector3.new(2.2397, 1.8536, 1.3901), Part = "UpperTorso", Covers = true },
		{ Mesh = "Outfit_RoseCardigan__UpperArm", Middle = Vector3.new(-0.0029, 0.01, -0.004), Size = Vector3.new(1.3799, 1.3, 1.3918), Part = "UpperArm", Covers = true },
		{ Mesh = "Outfit_RoseCardigan__LowerArm", Middle = Vector3.new(-0.0008, 0.025, -0.001), Size = Vector3.new(1.664, 1.11, 1.6973), Part = "LowerArm", Covers = true },
	},
	Legs_DenimPleats = {
		{ Mesh = "Legs_DenimPleats__LowerTorso", Middle = Vector3.new(0, -0.4385, -0.0024), Size = Vector3.new(3.0905, 1.3814, 2.8602), Part = "LowerTorso", Covers = true },
		{ Mesh = "Legs_DenimPleats__UpperLeg", Middle = Vector3.new(0, 0.21, 0), Size = Vector3.new(1.06, 0.78, 1.06), Part = "UpperLeg" },
	},
	Feet_ButterflyKicks = {
		{ Mesh = "Feet_ButterflyKicks__LowerLeg", Middle = Vector3.new(0, 0.02, 0), Size = Vector3.new(1.1269, 1.28, 1.1179), Part = "LowerLeg", Covers = true },
		{ Mesh = "Feet_ButterflyKicks__Foot", Middle = Vector3.new(0, 0.2533, -0.17), Size = Vector3.new(1.1, 0.8267, 1.62), Part = "Foot", Covers = true },
	},
	Outfit_OatCardigan = {
		{ Mesh = "Outfit_OatCardigan__UpperTorso", Middle = Vector3.new(0, -0.1327, -0.0017), Size = Vector3.new(2.6429, 2.3346, 1.7792), Part = "UpperTorso", Covers = true },
		{ Mesh = "Outfit_OatCardigan__UpperArm", Middle = Vector3.new(0.0009, 0.01, -0.0079), Size = Vector3.new(1.3551, 1.3, 1.3312), Part = "UpperArm", Covers = true },
		{ Mesh = "Outfit_OatCardigan__LowerArm", Middle = Vector3.new(-0.0039, -0.02, 0.0065), Size = Vector3.new(1.5661, 1.2, 1.5529), Part = "LowerArm", Covers = true },
	},
	Legs_PlaidPleats = {
		{ Mesh = "Legs_PlaidPleats__LowerTorso", Middle = Vector3.new(0, -0.32, 0), Size = Vector3.new(3.0905, 1.12, 2.3354), Part = "LowerTorso", Covers = true },
		{ Mesh = "Legs_PlaidPleats__UpperLeg", Middle = Vector3.new(0, 0.21, 0), Size = Vector3.new(1.06, 0.78, 1.06), Part = "UpperLeg" },
	},
	Feet_SlouchSocks = {
		{ Mesh = "Feet_SlouchSocks__LowerLeg", Middle = Vector3.new(0.0007, -0.12, 0.0034), Size = Vector3.new(1.4953, 1.04, 1.4961), Part = "LowerLeg" },
		{ Mesh = "Feet_SlouchSocks__Foot", Middle = Vector3.new(0, 0.2332, -0.1728), Size = Vector3.new(1.1, 0.7864, 1.6257), Part = "Foot", Covers = true },
	},
	Back_NavyPack = {
		{ Mesh = "Back_NavyPack", Middle = Vector3.new(0, 0.0655, -0.0735), Size = Vector3.new(2.5475, 1.8509, 2.5216) },
	},
	Hand_StreetBall = {
		{ Mesh = "Hand_StreetBall", Middle = Vector3.new(-0.0161, -0.42, 0.1789), Size = Vector3.new(1.2645, 1.2252, 1.2322) },
	},
	Head_OniSet = {
		{ Mesh = "Head_OniSet", Middle = Vector3.new(-0.0742, 0.2, -0.1741), Size = Vector3.new(2.5309, 1.8848, 0.8963) },
	},
	Face_InkMask = {
		{ Mesh = "Face_InkMask", Middle = Vector3.new(-0.0017, -0.2512, -0.224), Size = Vector3.new(1.3823, 0.5776, 0.8793) },
	},
	Outfit_OniCloak = {
		{ Mesh = "Outfit_OniCloak__UpperTorso", Middle = Vector3.new(0, -0.0026, -0.0326), Size = Vector3.new(2.2465, 2.3547, 1.6146), Part = "UpperTorso", Covers = true },
		{ Mesh = "Outfit_OniCloak__UpperArm", Middle = Vector3.new(0.0076, 0.01, 0.0235), Size = Vector3.new(1.4251, 1.3, 1.3889), Part = "UpperArm", Covers = true },
		{ Mesh = "Outfit_OniCloak__LowerArm", Middle = Vector3.new(0.0109, 0.01, -0.0007), Size = Vector3.new(1.3784, 1.14, 1.4392), Part = "LowerArm", Covers = true },
		{ Mesh = "Outfit_OniCloak__Hand", Middle = Vector3.new(0, -0.015, 0), Size = Vector3.new(1.12, 0.35, 1.03), Part = "Hand", Covers = true },
	},
	Back_OniCape = {
		{ Mesh = "Back_OniCape", Middle = Vector3.new(-0.3874, -1.3019, -0.3317), Size = Vector3.new(4.0209, 4.6561, 2.8557) },
	},
	Legs_OniWraps = {
		{ Mesh = "Legs_OniWraps__LowerTorso", Middle = Vector3.new(0.0109, -0.57, -0.1308), Size = Vector3.new(2.4378, 1.7, 2.0567), Part = "LowerTorso", Covers = true },
		{ Mesh = "Legs_OniWraps__UpperLeg", Middle = Vector3.new(0.0035, -0.01, -0.0006), Size = Vector3.new(1.0932, 1.22, 1.0956), Part = "UpperLeg" },
	},
	Feet_OniGreaves = {
		{ Mesh = "Feet_OniGreaves__LowerLeg", Middle = Vector3.new(0, 0.0546, -0.0851), Size = Vector3.new(1.2802, 1.3492, 1.353), Part = "LowerLeg", Covers = true },
		{ Mesh = "Feet_OniGreaves__Foot", Middle = Vector3.new(-0, 0.17, -0.1975), Size = Vector3.new(1.2019, 0.66, 1.5524), Part = "Foot", Covers = true },
	},
	Hair_CottonBob = {
		{ Mesh = "Hair_CottonBob", Middle = Vector3.new(0, -0.0636, 0.1032), Size = Vector3.new(2.0431, 1.1948, 1.7758) },
		{ Mesh = "Hair_CottonBob__Top", Middle = Vector3.new(-0.0206, 0.5902, 0.0804), Size = Vector3.new(1.7282, 0.6084, 1.7302), Top = true },
	},
	Hair_CocoaWaves = {
		{ Mesh = "Hair_CocoaWaves", Middle = Vector3.new(-0.0683, -0.9815, 0.1162), Size = Vector3.new(2.9096, 3.1366, 2.516) },
		{ Mesh = "Hair_CocoaWaves__Top", Middle = Vector3.new(0, 0.6935, 0.0858), Size = Vector3.new(1.7452, 0.9843, 1.679), Top = true },
	},
	Hair_VioletCascade = {
		{ Mesh = "Hair_VioletCascade", Middle = Vector3.new(0, -1.2211, 0.2343), Size = Vector3.new(5.0423, 3.7987, 2.7375) },
		{ Mesh = "Hair_VioletCascade__Top", Middle = Vector3.new(-0.0056, 0.5339, 0.0956), Size = Vector3.new(1.7262, 0.6944, 1.6887), Top = true },
	},
	Hair_NeonBob = {
		{ Mesh = "Hair_NeonBob", Middle = Vector3.new(-0.0042, -0.1646, 0.1159), Size = Vector3.new(2.1023, 1.3993, 1.8071) },
		{ Mesh = "Hair_NeonBob__Top", Middle = Vector3.new(-0.0361, 0.5619, 0.0933), Size = Vector3.new(1.7269, 0.6257, 1.7299), Top = true },
	},
	Hair_PlumBlossom = {
		{ Mesh = "Hair_PlumBlossom", Middle = Vector3.new(0.02, -1.1254, 0.0055), Size = Vector3.new(3.0201, 3.307, 2.4787) },
		{ Mesh = "Hair_PlumBlossom__Top", Middle = Vector3.new(-0.008, 0.6453, 0.0502), Size = Vector3.new(1.8875, 0.7105, 1.6186), Top = true },
	},
	Hair_GoldenWaves = {
		{ Mesh = "Hair_GoldenWaves", Middle = Vector3.new(-0.0133, -0.8397, 0.1288), Size = Vector3.new(2.8654, 2.9554, 2.6906) },
		{ Mesh = "Hair_GoldenWaves__Top", Middle = Vector3.new(0, 0.6009, 0.0997), Size = Vector3.new(1.7237, 0.7104, 1.7037), Top = true },
	},
	Hair_LilacTwins = {
		{ Mesh = "Hair_LilacTwins", Middle = Vector3.new(-0.0332, -0.8497, 0.075), Size = Vector3.new(4.1965, 2.8369, 2.4534) },
		{ Mesh = "Hair_LilacTwins__Top", Middle = Vector3.new(0, 0.6479, 0.0198), Size = Vector3.new(4.0155, 0.8063, 1.5511), Top = true },
	},
	Hair_WindPonytail = {
		{ Mesh = "Hair_WindPonytail", Middle = Vector3.new(-0.2948, -0.9081, 0.3757), Size = Vector3.new(3.0717, 3.114, 2.5046) },
		{ Mesh = "Hair_WindPonytail__Top", Middle = Vector3.new(-0.2686, 0.7079, 0.1831), Size = Vector3.new(2.5875, 1.0501, 1.9907), Top = true },
	},
	Hair_ScarletRibbon = {
		{ Mesh = "Hair_ScarletRibbon", Middle = Vector3.new(-0.0185, -1.1614, 0.2701), Size = Vector3.new(4.0334, 3.6327, 2.765) },
		{ Mesh = "Hair_ScarletRibbon__Top", Middle = Vector3.new(-0.0875, 0.5721, 0.1349), Size = Vector3.new(1.9475, 0.7258, 1.7996), Top = true },
	},
	Hair_AshenShag = {
		{ Mesh = "Hair_AshenShag", Middle = Vector3.new(0, -0.3885, 0.144), Size = Vector3.new(2.7618, 1.9308, 1.9879) },
		{ Mesh = "Hair_AshenShag__Top", Middle = Vector3.new(0, 0.7739, 0.1106), Size = Vector3.new(2.8421, 1.0256, 1.9211), Top = true },
	},
	Hair_ValkyrieBraids = {
		{ Mesh = "Hair_ValkyrieBraids", Middle = Vector3.new(-0.0147, -0.907, 0.2531), Size = Vector3.new(2.9182, 2.9811, 2.7258) },
		{ Mesh = "Hair_ValkyrieBraids__Top", Middle = Vector3.new(0, 0.7073, 0.1087), Size = Vector3.new(2.5253, 0.8967, 1.7146), Top = true },
	},
	Hair_SpikedFade = {
		{ Mesh = "Hair_SpikedFade", Middle = Vector3.new(0.0052, 0.1032, 0.0106), Size = Vector3.new(1.4345, 0.764, 1.7278) },
		{ Mesh = "Hair_SpikedFade__Top", Middle = Vector3.new(-0.0088, 0.722, -0.05), Size = Vector3.new(1.6242, 0.7964, 1.759), Top = true },
	},
	Hair_RoseSweep = {
		{ Mesh = "Hair_RoseSweep", Middle = Vector3.new(0.0836, -0.3414, 0.1446), Size = Vector3.new(2.0011, 1.7933, 1.981) },
		{ Mesh = "Hair_RoseSweep__Top", Middle = Vector3.new(0.0345, 0.6371, 0.1158), Size = Vector3.new(1.8867, 0.8321, 1.8035), Top = true },
	},
	Hair_RoseLamb = {
		{ Mesh = "Hair_RoseLamb", Middle = Vector3.new(0.119, -1.0681, 0.1985), Size = Vector3.new(3.9294, 3.274, 2.6594) },
		{ Mesh = "Hair_RoseLamb__Top", Middle = Vector3.new(-0.0088, 0.6359, 0.0934), Size = Vector3.new(1.6682, 0.8218, 1.7544), Top = true },
	},
	Hair_LavenderBob = {
		{ Mesh = "Hair_LavenderBob", Middle = Vector3.new(0, -0.1971, 0.1302), Size = Vector3.new(1.9292, 1.5125, 1.7938) },
		{ Mesh = "Hair_LavenderBob__Top", Middle = Vector3.new(-0.0046, 0.5948, 0.1026), Size = Vector3.new(1.8227, 0.6986, 1.7387), Top = true },
	},
	Hair_HoneyTail = {
		{ Mesh = "Hair_HoneyTail", Middle = Vector3.new(0.3243, -0.716, 0.2945), Size = Vector3.new(2.8911, 2.6487, 2.3393) },
		{ Mesh = "Hair_HoneyTail__Top", Middle = Vector3.new(0.3981, 0.5602, 0.0389), Size = Vector3.new(2.6016, 0.7473, 1.6141), Top = true },
	},
	Hair_SnowVeil = {
		{ Mesh = "Hair_SnowVeil", Middle = Vector3.new(0.3859, -1.3837, 0.3021), Size = Vector3.new(3.9729, 3.96, 2.8879) },
		{ Mesh = "Hair_SnowVeil__Top", Middle = Vector3.new(0, 0.5414, 0.0787), Size = Vector3.new(1.8333, 0.6967, 1.6883), Top = true },
	},
	Hair_FrostWolf = {
		{ Mesh = "Hair_FrostWolf", Middle = Vector3.new(0.0298, -0.9743, 0.2345), Size = Vector3.new(2.8461, 3.0098, 2.7525) },
		{ Mesh = "Hair_FrostWolf__Top", Middle = Vector3.new(0.0004, 0.7112, 0.1473), Size = Vector3.new(1.8556, 0.8957, 1.8076), Top = true },
	},
	Hair_DollCurls = {
		{ Mesh = "Hair_DollCurls", Middle = Vector3.new(0, -0.8748, -0.0634), Size = Vector3.new(3.2432, 2.8095, 2.8163) },
		{ Mesh = "Hair_DollCurls__Top", Middle = Vector3.new(0.0178, 0.6053, 0.0828), Size = Vector3.new(3.0823, 0.656, 1.7375), Top = true },
	},
	Hair_LionMane = {
		{ Mesh = "Hair_LionMane", Middle = Vector3.new(-0.0167, -0.9939, 0.1344), Size = Vector3.new(2.6211, 3.1531, 2.3579) },
		{ Mesh = "Hair_LionMane__Top", Middle = Vector3.new(0, 0.6812, 0.1939), Size = Vector3.new(1.9852, 0.8277, 1.5527), Top = true },
	},
	Hair_SilverSage = {
		{ Mesh = "Hair_SilverSage", Middle = Vector3.new(0, -1.4232, 0.0251), Size = Vector3.new(2.3605, 3.8568, 2.2492) },
		{ Mesh = "Hair_SilverSage__Top", Middle = Vector3.new(0, 0.7792, 0.0596), Size = Vector3.new(1.8026, 1.033, 1.5012), Top = true },
	},
	Hair_TideLocs = {
		{ Mesh = "Hair_TideLocs", Middle = Vector3.new(0.0005, -0.9167, 0.3285), Size = Vector3.new(1.9849, 2.928, 2.4156) },
		{ Mesh = "Hair_TideLocs__Top", Middle = Vector3.new(-0.0086, 0.7353, 0.4423), Size = Vector3.new(1.6011, 0.989, 2.0971), Top = true },
	},
	Hair_HeartTwins = {
		{ Mesh = "Hair_HeartTwins", Middle = Vector3.new(0.0286, -0.415, -0.1364), Size = Vector3.new(3.058, 2.011, 2.3775) },
		{ Mesh = "Hair_HeartTwins__Top", Middle = Vector3.new(0, 0.5505, -0.0118), Size = Vector3.new(3.0009, 0.6902, 1.5696), Top = true },
	},
	Hair_StormShag = {
		{ Mesh = "Hair_StormShag", Middle = Vector3.new(-0.0285, -0.8764, 0.2334), Size = Vector3.new(2.7791, 2.7981, 2.2816) },
		{ Mesh = "Hair_StormShag__Top", Middle = Vector3.new(0.009, 0.6183, 0.1576), Size = Vector3.new(1.9544, 0.7573, 1.9193), Top = true },
	},
}
