import SwiftUI

/// Explore's pictures, drawn for the map: flat, front on, two shades to a material and no outlines, in a 96-point box.
/// The foot, at (48, 88), stands on the place's coordinates.
enum ExploreArt: String, CaseIterable {
    // Places, by their id in explore-places.json.
    case greatWall, forbiddenCity, templeOfHeaven, terracottaArmy, potala, leshanBuddha, mogao, tulou, yellowCrane, suzhouGarden
    case orientalPearl, cantonTower, sophia
    case zhangjiajie, jiuzhaigou, huangshan, liRiver, westLake, huangguoshu
    case pekingDuck, hotpot, dimSum, beefNoodles, porcelain, yurt
    case panda, goldenMonkey, redCrownedCrane
    case longmen, shaolin, anjiBridge, nanshanGuanyin, mukdenPalace, westernXia, confuciusTemple, yingxianPagoda, hangingTemple, tianjinEye, lijiang, victoriaHarbour, saintPaul, goosePagoda, fenghuang, iceFestival, hongcun
    case heavenLake, taishan, everest, danxia, stoneForest, riceTerraces, threeGorges, tiger, antelope, camel, elephant, grapes, puerTea, pekingOpera, sanxingdui
    case xiaolongbao, roujiamo, mapoTofu, crossingNoodles, mahua, lambSkewers, butterTea, longjingTea, hairyCrab, coconut, eggTart, pineappleBun, hamiMelon, tanghulu, zongzi, buddhaJumps
    case lionDance, dragonBoat, shadowPuppet, kite, silk, lanterns, scholar, yixingTeapot, taiji, horseFiddle, miaoSilver, thangka, paperCut
    case pingyao, summerPalace, birdNest, hukou, crescentLake, gulangyu, wudang, jiayuguan, chengyangBridge, daliPagodas, kaiping, hongyadong, chakaLake, fanjingshan, fast, putuoTemple
    case yak, snowLeopard, alligator, porpoise, ibis, peacock, milu, redPanda
    case dandanNoodles, riceRoll, charSiu, wenchangChicken, stinkyTofu, hotDryNoodles, luosifen, bigPlateChicken, naan, mooncake, yangzhouRice, dongpoPork, maotai, tsingtao, jianbing, jiaozi, lychee, jinhuaHam, tieguanyin, vinegar, knifeNoodles, paomo, goji
    case kunqu, faceChanging, yingge, batik, newYearPrint, suEmbroidery, cloisonne, celadon, sancai, waterFestival, muqam, acrobatics, mazu, peony, umbrella, fireworks
    case kumbum, yinxu, chimeBells, flyingHorse, dujiangyan, dazu, guge, zhouzhuang, sunMausoleum, yungang, shanhaiPass, genghis, idKah, xianWall, ironPagoda, dinosaur, pingAn
    case bund, shanghaiTower, wukang, cctv, eggTheatre, drumTower, daxing, waterCube, binhaiLibrary, rafflesCity, liziba, stoneHouse, clockTower, macauTower, gateEast, erqi, qingdaoCathedral, harbinTheatre, bellTower, climbingPanda, moonHotel, ordosMuseum
    case maglev, tsingMa, pearlBridge, nanjingBridge, wuhanBridge, zhanqiao, ironBridge, anshun, huajiang, glassBridge, gorgesDam, skyRail, sunMoon, bigBuddha, lingshan, tengwang, yueyang, penglai, leifeng
    case yamdrok, namtso, kailash, kawagarbo, emei, lushan, wuyi, sanqing, huashan, wudalianchi, mohe, hulunbuir, poplars, kanas, tianshanLake, flamingMountains, huanglong, tidalBore
    case salamander, gibbon, wildHorse, blackCrane, goldenPheasant, takin, barGoose, pallasCat, reindeer, swan, tibetanFox, sturgeon, spottedSeal
    case wuzhen, xitang, tongli, disneyland, universal, chimelong, shangriLa, jokhang, labrang, wuhou, lingyin, fuzimiao, mingXiaoling, slenderLake, tigerHill, lionGrove, yuGarden, yonghe, mingTombs, yuanmingyuan, tiananmen, beihai, chenHall, victoriaPeak, whiteHorse, huaqing, maijishan, wuyuan, gubei, cityGod, nanjingRoad, xintiandi, zhujiajiao, hefang, nanxun, wangxian, jingzhou, shuhe, baisha, daliTown, xijiang, datang, threeLanes, jinli, kuanzhai, nanluogu, qianmen, art798, yuelu, langzhong, taierzhuang, huangyao, qingyan, southPutuo, danba
    case qinTomb, jadeDragon, tigerGorge, luguLake, erhai, qinghaiLake, sayram, yading, siguniang, wutai, putuoshan, jiuhua, qiandao, qingcheng, wulong, tianya, tianmen, baotu, yuntai, shapotou, yardang, redBeach, snowTown, hengshan, danxiaMount, weizhou, qingshanLake, nalati, karakul, gongga, yalong, wuzhizhou, orangeIsle, enshi, shennongjia, laoshan, yandang, daming, potatso
    case kungPao, twiceCooked, laziji, doubanjiang, zhajiangmian, shengjian, youtiao, vinegarFish, saltedDuck, beggarChicken, tangyuan, oysterOmelette, tsampa, milkTea, daHongPao, shaoxingWine, dongba, guzheng, qipao, yangge, huangmei, cantoneseOpera, naadam, clayZhang, torch, weiqi, yunjin
    case banpo, mawangdui, jinsha, qianling, famen, jiaohe, kizil, yumen, shangdu, nanjingWall, mutianyu, pekingMan, chengdeResort, marcoPolo, grandLisboa, cableway, suzhouMuseum, guangzhouOpera, hkTram, mayFourth, harbinStreet, zifeng, windowWorld, blackBear, pangolin, whiteDolphin, cloudedLeopard, kiang, argali, reeves, bharal, marmot, sikaDeer, whiteLangur, spoonbill, lynx, beardedVulture
    case liangzhu, easternQing, bingling, gaochang, kaiyuan, guangji, nineDragon, jinci, tashilhunpo, loulan, yuanyang, badain, jingpo, songshan, kongtong, yarlung, manasarovar, hohxil, zhijin, wugong, chinaZun, wangfujing, swfc, jiefangbei, globalCenter, shamian, venetian, xinghai, grandBazaar, templeStreet
    case guobaorou, squirrelFish, guilinNoodles, biangbiang, fuqi, claypotRice, doubleSkin, donkeyBurger, instantMutton, suancaiyu, pipa, erhu, hulusi, lacquer, seal, dragonDance, tibetanOpera, wingChun, mahjong, dehua, siberianCrane, mandarinDuck, wolf, monal, stork, goldenEagle, sable, eldsDeer, birdwing, yunnanMonkey
    case qiaoCompound, shibaozhai, baidicheng, liuhePagoda, huashanArt, generalTomb, xiaoqikong, firstBend, bayanbulak, koktokay, zandaForest, redLand, luoping, xiapu, jilinRime, chaganLake
    case bankOfChina, springBamboo, zhuhaiTheatre, xiamenTowers, jianghanguan, goldenHorse, goubuli, liangpi, hulatang, pepperFishHead, maoPork, wontonNoodles, chaoshanBeef, mangoSago, steamPotChicken, yanbianNoodles
    case calligraphy, xiangqi, hanfu, gongfuTea, siheyuan, yaodong, waistDrum, moltenIron, zanhua, sugarPainting, rabbitGod, lusheng, peacockDance, brownPheasant, whiteLippedDeer, chineseMerganser
    // Scenery.
    case mountains, forest, desert

    static let marble: UInt32 = 0xf3ead8, marbleShade: UInt32 = 0xd6c8ac, gold: UInt32 = 0xffc83d, goldShade: UInt32 = 0xe09b1c
    static let red: UInt32 = 0xd9483b, redShade: UInt32 = 0xad3228, tile: UInt32 = 0x2f7fd6, tileShade: UInt32 = 0x1f5dab
    static let leaf: UInt32 = 0x5fb548, leafShade: UInt32 = 0x3f8f3c, pine: UInt32 = 0x2f9468, pineShade: UInt32 = 0x1f7352
    static let bark: UInt32 = 0x8a5a35

    func draw(_ c: GraphicsContext) {
        switch self {
        case .greatWall, .forbiddenCity, .terracottaArmy, .potala, .leshanBuddha, .mogao, .tulou, .yellowCrane, .suzhouGarden, .cantonTower, .sophia: drawBuilding(c)
        case .jiuzhaigou, .huangshan, .liRiver, .westLake, .huangguoshu, .desert: drawNature(c)
        case .pekingDuck, .hotpot, .dimSum, .beefNoodles, .porcelain, .yurt, .goldenMonkey, .redCrownedCrane: drawLife(c)
        case .longmen, .shaolin, .anjiBridge, .nanshanGuanyin, .mukdenPalace, .westernXia, .confuciusTemple, .yingxianPagoda, .hangingTemple, .tianjinEye, .lijiang, .victoriaHarbour, .saintPaul, .goosePagoda, .fenghuang, .iceFestival, .hongcun: drawHeritage(c)
        case .heavenLake, .taishan, .everest, .danxia, .stoneForest, .riceTerraces, .threeGorges, .tiger, .antelope, .camel, .elephant, .grapes, .puerTea, .pekingOpera, .sanxingdui: drawWonders(c)
        case .xiaolongbao, .roujiamo, .mapoTofu, .crossingNoodles, .mahua, .lambSkewers, .butterTea, .longjingTea, .hairyCrab, .coconut, .eggTart, .pineappleBun, .hamiMelon, .tanghulu, .zongzi, .buddhaJumps: drawTastes(c)
        case .lionDance, .dragonBoat, .shadowPuppet, .kite, .silk, .lanterns, .scholar, .yixingTeapot, .taiji, .horseFiddle, .miaoSilver, .thangka, .paperCut: drawCrafts(c)
        case .pingyao, .summerPalace, .birdNest, .hukou, .crescentLake, .gulangyu, .wudang, .jiayuguan, .chengyangBridge, .daliPagodas, .kaiping, .hongyadong, .chakaLake, .fanjingshan, .fast, .putuoTemple: drawSights(c)
        case .yak, .snowLeopard, .alligator, .porpoise, .ibis, .peacock, .milu, .redPanda: drawWildlife(c)
        case .dandanNoodles, .riceRoll, .charSiu, .wenchangChicken, .stinkyTofu, .hotDryNoodles, .luosifen, .bigPlateChicken, .naan, .mooncake, .yangzhouRice, .dongpoPork, .maotai, .tsingtao, .jianbing, .jiaozi, .lychee, .jinhuaHam, .tieguanyin, .vinegar, .knifeNoodles, .paomo, .goji: drawTable(c)
        case .kunqu, .faceChanging, .yingge, .batik, .newYearPrint, .suEmbroidery, .cloisonne, .celadon, .sancai, .waterFestival, .muqam, .acrobatics, .mazu, .peony, .umbrella, .fireworks: drawTraditions(c)
        case .kumbum, .yinxu, .chimeBells, .flyingHorse, .dujiangyan, .dazu, .guge, .zhouzhuang, .sunMausoleum, .yungang, .shanhaiPass, .genghis, .idKah, .xianWall, .ironPagoda, .dinosaur, .pingAn: drawRelics(c)
        case .yamdrok, .namtso, .kailash, .kawagarbo, .emei, .lushan, .wuyi, .sanqing, .huashan, .wudalianchi, .mohe, .hulunbuir, .poplars, .kanas, .tianshanLake, .flamingMountains, .huanglong, .tidalBore: drawLandscapes(c)
        case .salamander, .gibbon, .wildHorse, .blackCrane, .goldenPheasant, .takin, .barGoose, .pallasCat, .reindeer, .swan, .tibetanFox, .sturgeon, .spottedSeal: drawCreatures(c)
        case .bund, .shanghaiTower, .wukang, .cctv, .eggTheatre, .drumTower, .daxing, .waterCube, .binhaiLibrary, .rafflesCity, .liziba, .stoneHouse, .clockTower, .macauTower, .gateEast, .erqi, .qingdaoCathedral, .harbinTheatre, .bellTower, .climbingPanda, .moonHotel, .ordosMuseum: drawSkyline(c)
        case .maglev, .tsingMa, .pearlBridge, .nanjingBridge, .wuhanBridge, .zhanqiao, .ironBridge, .anshun, .huajiang, .glassBridge, .gorgesDam, .skyRail, .sunMoon, .bigBuddha, .lingshan, .tengwang, .yueyang, .penglai, .leifeng: drawSpans(c)
        case .wuzhen, .xitang, .tongli, .disneyland, .universal, .chimelong, .shangriLa, .jokhang, .labrang, .wuhou, .lingyin, .fuzimiao, .mingXiaoling, .slenderLake, .tigerHill, .lionGrove, .yuGarden, .yonghe, .mingTombs, .yuanmingyuan, .tiananmen, .beihai, .chenHall, .victoriaPeak, .whiteHorse, .huaqing, .maijishan, .wuyuan, .gubei, .cityGod, .nanjingRoad, .xintiandi, .zhujiajiao, .hefang, .nanxun, .wangxian, .jingzhou, .shuhe, .baisha, .daliTown, .xijiang, .datang, .threeLanes, .jinli, .kuanzhai, .nanluogu, .qianmen, .art798, .yuelu, .langzhong, .taierzhuang, .huangyao, .qingyan, .southPutuo, .danba: drawTowns(c)
        case .qinTomb, .jadeDragon, .tigerGorge, .luguLake, .erhai, .qinghaiLake, .sayram, .yading, .siguniang, .wutai, .putuoshan, .jiuhua, .qiandao, .qingcheng, .wulong, .tianya, .tianmen, .baotu, .yuntai, .shapotou, .yardang, .redBeach, .snowTown, .hengshan, .danxiaMount, .weizhou, .qingshanLake, .nalati, .karakul, .gongga, .yalong, .wuzhizhou, .orangeIsle, .enshi, .shennongjia, .laoshan, .yandang, .daming, .potatso: drawScenes(c)
        case .kungPao, .twiceCooked, .laziji, .doubanjiang, .zhajiangmian, .shengjian, .youtiao, .vinegarFish, .saltedDuck, .beggarChicken, .tangyuan, .oysterOmelette, .tsampa, .milkTea, .daHongPao, .shaoxingWine, .dongba, .guzheng, .qipao, .yangge, .huangmei, .cantoneseOpera, .naadam, .clayZhang, .torch, .weiqi, .yunjin: drawFlavors(c)
        case .banpo, .mawangdui, .jinsha, .qianling, .famen, .jiaohe, .kizil, .yumen, .shangdu, .nanjingWall, .mutianyu, .pekingMan, .chengdeResort, .marcoPolo, .grandLisboa, .cableway, .suzhouMuseum, .guangzhouOpera, .hkTram, .mayFourth, .harbinStreet, .zifeng, .windowWorld, .blackBear, .pangolin, .whiteDolphin, .cloudedLeopard, .kiang, .argali, .reeves, .bharal, .marmot, .sikaDeer, .whiteLangur, .spoonbill, .lynx, .beardedVulture: drawFinds(c)
        case .liangzhu, .easternQing, .bingling, .gaochang, .kaiyuan, .guangji, .nineDragon, .jinci, .tashilhunpo, .loulan, .yuanyang, .badain, .jingpo, .songshan, .kongtong, .yarlung, .manasarovar, .hohxil, .zhijin, .wugong, .chinaZun, .wangfujing, .swfc, .jiefangbei, .globalCenter, .shamian, .venetian, .xinghai, .grandBazaar, .templeStreet: drawMarvels(c)
        case .guobaorou, .squirrelFish, .guilinNoodles, .biangbiang, .fuqi, .claypotRice, .doubleSkin, .donkeyBurger, .instantMutton, .suancaiyu, .pipa, .erhu, .hulusi, .lacquer, .seal, .dragonDance, .tibetanOpera, .wingChun, .mahjong, .dehua, .siberianCrane, .mandarinDuck, .wolf, .monal, .stork, .goldenEagle, .sable, .eldsDeer, .birdwing, .yunnanMonkey: drawTreats(c)
        case .qiaoCompound, .shibaozhai, .baidicheng, .liuhePagoda, .huashanArt, .generalTomb, .xiaoqikong, .firstBend, .bayanbulak, .koktokay, .zandaForest, .redLand, .luoping, .xiapu, .jilinRime, .chaganLake: drawJourneys(c)
        case .bankOfChina, .springBamboo, .zhuhaiTheatre, .xiamenTowers, .jianghanguan, .goldenHorse, .goubuli, .liangpi, .hulatang, .pepperFishHead, .maoPork, .wontonNoodles, .chaoshanBeef, .mangoSago, .steamPotChicken, .yanbianNoodles: drawFeasts(c)
        case .calligraphy, .xiangqi, .hanfu, .gongfuTea, .siheyuan, .yaodong, .waistDrum, .moltenIron, .zanhua, .sugarPainting, .rabbitGod, .lusheng, .peacockDance, .brownPheasant, .whiteLippedDeer, .chineseMerganser: drawFolkways(c)
        default: drawFirst(c)
        }
    }

    /// The first pictures, which set the style.
    private func drawFirst(_ c: GraphicsContext) {
        func solid(_ d: String, _ lit: UInt32, _ shade: UInt32, dx: CGFloat = 5, dy: CGFloat = 1.5) { c.solid(d, lit, shade, dx: dx, dy: dy) }
        func ball(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ lit: UInt32, _ shade: UInt32) { Flat.ball(c, x, y, r, lit, shade) }

        switch self {
        case .templeOfHeaven:
            let drum: UInt32 = 0x39b8a6, drumShade: UInt32 = 0x26907f
            // Three marble terraces, then up: each roof covers the top of the drum under it.
            for (x, y) in [(4, 83.5), (11, 79.5), (18, 75.5)] as [(CGFloat, CGFloat)] {
                c.box(x, y, 96 - 2 * x, 4.5, 1.5, Self.marbleShade); c.box(x, y, 96 - 2 * x, 2.8, 1.4, Self.marble)
            }
            c.shape("M42 75.5H54L57 88H39Z", Self.marbleShade); c.line("M42.5 79H53.5M41.5 83H54.5", Self.marble, 1.6)
            solid("M23 60H73V75.5H23Z", Self.red, Self.redShade, dx: 10, dy: 0)
            c.line("M31 64V75M39 64V75M57 64V75M65 64V75", Self.gold, 2)
            c.box(43.5, 68, 9, 7.5, 1, 0x6e1f1a)
            solid("M29 53H67Q72 57 87 60.5Q48 71 9 60.5Q24 57 29 53Z", Self.tile, Self.tileShade, dx: 10)
            c.line("M10.5 60.8Q48 71 85.5 60.8", Self.gold, 2.2)
            solid("M30 42H66V53H30Z", drum, drumShade, dx: 8, dy: 0); c.line("M31 52H65", Self.gold, 1.6)
            c.line("M39 47V50M48 48V50M57 47V50", Self.gold, 2)
            solid("M36 35H60Q65 39 77 42Q48 50 19 42Q31 39 36 35Z", Self.tile, Self.tileShade, dx: 8)
            c.line("M20.5 42.3Q48 50 75.5 42.3", Self.gold, 2)
            solid("M37 25H59V35H37Z", drum, drumShade, dx: 6, dy: 0); c.line("M38 34H58", Self.gold, 1.5)
            solid("M48 11Q44 19 27 25Q48 32 69 25Q52 19 48 11Z", Self.tile, Self.tileShade, dx: 6)
            c.line("M28.5 25.3Q48 32 67.5 25.3", Self.gold, 1.8)
            ball(48, 9, 4, Self.gold, Self.goldShade)

        case .orientalPearl:
            let pearl: UInt32 = 0xe8649a, pearlShade: UInt32 = 0xbd3f76, band: UInt32 = 0xffb3d1
            c.oval(48, 85, 30, 3.5, 0x9db3bf)
            c.line("M42 68L26 85M54 68L70 85", 0x8fa5b3, 4.5)
            c.line("M42 28V84M54 28V84", 0x9db3bf, 4); c.line("M48 28V84", 0xd3dfe6, 5)
            solid("M34 86Q34 76 48 76Q62 76 62 86Z", pearl, pearlShade)
            ball(48, 63, 12.5, pearl, pearlShade)
            c.line("M36 63Q48 68 60 63", band, 2)
            for y in [40.5, 46.5] as [CGFloat] { ball(48, y, 2.6, pearl, pearlShade) }
            c.line("M48 2V22", 0xb8c7d1, 2); c.line("M48 13V22", 0xb8c7d1, 4)
            ball(48, 28, 8, pearl, pearlShade); c.line("M40.5 28Q48 31.5 55.5 28", band, 1.8)
            ball(48, 14.5, 3.4, pearl, pearlShade)

        case .zhangjiajie:
            let rock: UInt32 = 0xd49a6a, rockShade: UInt32 = 0xa86d48, far: UInt32 = 0xb99a92, farShade: UInt32 = 0x9a7d79
            solid("M27 84L29 30Q33 26 38 30L40 84Z", far, farShade); solid("M61 84L62 24Q66 20 71 25L73 84Z", far, farShade)
            solid("M8 86L10 48L13 43H22L25 50L27 86Z", rock, rockShade); solid("M70 86L72 46L76 41H84L87 47L90 86Z", rock, rockShade)
            solid("M37 88L40 52L38 34L41 16L46 11H54L58 18L57 38L60 54L62 88Z", rock, rockShade, dx: 7)
            c.line("M42 30H50M41 46H48M44 62H53M12 58H18M75 56H81M77 70H83", rockShade, 1.8)
            // Pines hold on to the tops and a ledge or two.
            for (x, y, r) in [(33.5, 28, 4), (66.5, 23, 4), (14, 43, 4), (20, 42, 4.5), (77, 41, 4), (83, 41, 4), (44, 12, 5), (52, 10, 6), (58, 51, 3.5), (39, 48, 3)] as [(CGFloat, CGFloat, CGFloat)] {
                ball(x, y, r, Self.leaf, Self.leafShade)
            }
            for (x, y, rx, ry) in [(20, 84, 18, 5), (74, 85, 19, 5), (46, 88, 26, 5)] as [(CGFloat, CGFloat, CGFloat, CGFloat)] { c.oval(x, y, rx, ry, 0xe3eef2) }

        case .panda:
            let coat: UInt32 = 0xf7f3ea, coatShade: UInt32 = 0xd9d2c4, black: UInt32 = 0x4b525d, blackShade: UInt32 = 0x353b45
            ball(27, 17, 8.5, black, blackShade); ball(69, 17, 8.5, black, blackShade)
            solid("M22 70Q22 46 48 46Q74 46 74 70Q74 88 48 88Q22 88 22 70Z", coat, coatShade)
            solid("M24 58Q30 46 48 47Q66 46 72 58Q60 64 48 63Q36 64 24 58Z", black, blackShade)
            solid("M20 36Q20 12 48 12Q76 12 76 36Q76 56 48 56Q20 56 20 36Z", coat, coatShade)
            // Patches that droop outward, as a panda's do.
            c.about(36, 34, turn: 28).oval(36, 34, 6, 8, black); c.about(60, 34, turn: -28).oval(60, 34, 6, 8, black)
            c.dot(37.5, 33, 2.4, 0xffffff); c.dot(58.5, 33, 2.4, 0xffffff)
            c.oval(48, 42, 4, 2.8, black); c.line("M48 44V47M43.5 48Q46 50 48 47Q50 50 52.5 48", black, 1.8)
            ball(27, 82, 9.5, black, blackShade); ball(69, 82, 9.5, black, blackShade)
            c.oval(26, 82, 4, 4.5, 0x89919c); c.oval(68, 82, 4, 4.5, 0x89919c)
            c.line("M39 80L66 50", Self.leafShade, 5); c.line("M38.5 79L65.5 49", Self.leaf, 3.5)
            c.line("M46 71.5L49 74.5M54 62.5L57 65.5", Self.leafShade, 1.6)
            c.shape("M64 52Q66 40 78 40Q76 51 64 52Z", Self.leaf); c.shape("M65 52Q74 48 83 55Q74 61 65 52Z", Self.leafShade)
            c.line("M28 61Q32 72 44 71", black, 9); c.line("M68 61Q66 68 55 66", black, 9)

        case .mountains:
            let rock: UInt32 = 0x6fa093, rockShade: UInt32 = 0x4c7d72, far: UInt32 = 0x8fb3a8, farShade: UInt32 = 0x6b9389, snow: UInt32 = 0xf7fafa
            solid("M2 88L24 46Q27 42 30 46L52 88Z", far, farShade, dx: 11, dy: 0)
            solid("M46 88L70 40Q73 36 76 40L95 88Z", far, farShade, dx: 11, dy: 0)
            solid("M16 88L45 22Q48 17 51 22L82 88Z", rock, rockShade, dx: 17, dy: 0)
            solid("M45 22Q48 17 51 22L59.5 40L54 37L49 43L44 37L37 40.5Z", snow, 0xcfdde0, dx: 6, dy: 0)
            c.shape("M24 46Q27 42 30 46L35 55.5L30 53L26 57L19 55.5Z", snow)
            c.shape("M70 40Q73 36 76 40L81 52L76 50L71 54L64.5 51Z", snow)
            solid("M4 88Q20 76 38 84Q58 74 92 88Z", Self.leaf, Self.leafShade, dx: 3, dy: 3)

        case .forest:
            func fir(_ x: CGFloat, _ y: CGFloat, _ k: CGFloat) {
                var f = c; f.translateBy(x: x, y: y); f.scaleBy(x: k, y: k)
                f.box(-2.5, -10, 5, 10, 1, Self.bark)
                for (top, half) in [(-34, 15), (-45, 12), (-55, 9)] as [(CGFloat, CGFloat)] {
                    let d = "M0 \(top - 5)L\(half) \(top + 22)Q0 \(top + 27) \(-half) \(top + 22)Z"
                    Flat.shaded(f, SVGPath.cached(d), Self.pine, Self.pineShade, dx: 5, dy: 1.5)
                }
            }
            c.oval(48, 86, 42, 5, Self.leafShade)
            fir(30, 86, 1.08); fir(66, 86, 1.27)
            for (x, y, r) in [(48, 58, 14), (16, 71, 10), (82, 72, 9.5)] as [(CGFloat, CGFloat, CGFloat)] {
                c.line("M\(x) \(y)V86", Self.bark, 4.5); ball(x, y, r, Self.leaf, Self.leafShade)
            }
        default: break
        }
    }
}

extension GraphicsContext {
    /// Lit from the upper left, the shade left along the right and the bottom.
    func solid(_ d: String, _ lit: UInt32, _ shade: UInt32, dx: CGFloat = 5, dy: CGFloat = 1.5) {
        Flat.shaded(self, SVGPath.cached(d), lit, shade, dx: dx, dy: dy)
    }
}
