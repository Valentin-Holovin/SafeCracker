import Foundation

enum AppLanguage: String, CaseIterable, Identifiable {
    case en
    case ru
    case uk
    case es
    case de
    case fr
    case ja
    case zh

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .en: return "English"
        case .ru: return "Русский"
        case .uk: return "Українська"
        case .es: return "Español"
        case .de: return "Deutsch"
        case .fr: return "Français"
        case .ja: return "日本語"
        case .zh: return "中文"
        }
    }

    static func systemDefault() -> AppLanguage {
        guard let preferred = Locale.preferredLanguages.first?.lowercased() else { return .en }
        if preferred.hasPrefix("ru") { return .ru }
        if preferred.hasPrefix("uk") { return .uk }
        if preferred.hasPrefix("es") { return .es }
        if preferred.hasPrefix("de") { return .de }
        if preferred.hasPrefix("fr") { return .fr }
        if preferred.hasPrefix("ja") { return .ja }
        if preferred.hasPrefix("zh") { return .zh }
        return .en
    }
}

struct L10n {
    let lang: AppLanguage

    // MARK: - Main Menu
    var subtitlePill: String {
        switch lang {
        case .en: return "00–99 TACTILE VAULT"
        case .ru: return "00–99 ТАКТИЛЬНЫЙ СЕЙФ"
        case .uk: return "00–99 ТАКТИЛЬНИЙ СЕЙФ"
        case .es: return "BÓVEDA TÁCTIL 00–99"
        case .de: return "00–99 TAKTILER TRESOR"
        case .fr: return "COFFRE TACTILE 00–99"
        case .ja: return "00–99 触覚金庫"
        case .zh: return "00–99 触觉金库"
        }
    }

    var playButton: String {
        switch lang {
        case .en: return "PLAY"
        case .ru: return "ИГРАТЬ"
        case .uk: return "ГРАТИ"
        case .es: return "JUGAR"
        case .de: return "SPIELEN"
        case .fr: return "JOUER"
        case .ja: return "プレイ"
        case .zh: return "开始游戏"
        }
    }

    var dailyVault: String {
        switch lang {
        case .en: return "DAILY VAULT"
        case .ru: return "СЕЙФ ДНЯ"
        case .uk: return "СЕЙФ ДНЯ"
        case .es: return "DIARIO"
        case .de: return "TAGESTRESOR"
        case .fr: return "COFFRE DU JOUR"
        case .ja: return "デイリー金庫"
        case .zh: return "每日金库"
        }
    }

    var trophies: String {
        switch lang {
        case .en: return "TROPHIES"
        case .ru: return "ТРОФЕИ"
        case .uk: return "ТРОФЕЇ"
        case .es: return "TROFEOS"
        case .de: return "TROPHÄEN"
        case .fr: return "TROPHÉES"
        case .ja: return "トロフィー"
        case .zh: return "战利品"
        }
    }

    var levelsButton: String {
        switch lang {
        case .en: return "LEVELS"
        case .ru: return "УРОВНИ"
        case .uk: return "РІВНІ"
        case .es: return "NIVELES"
        case .de: return "LEVEL"
        case .fr: return "NIVEAUX"
        case .ja: return "レベル"
        case .zh: return "关卡"
        }
    }

    func levelShort(_ n: Int) -> String {
        switch lang {
        case .en: return "LVL \(n)"
        case .ru: return "УР. \(n)"
        case .uk: return "РІВ. \(n)"
        case .es: return "NV. \(n)"
        case .de: return "LVL \(n)"
        case .fr: return "NIV. \(n)"
        case .ja: return "LV.\(n)"
        case .zh: return "第\(n)关"
        }
    }

    func pinCountLabel(_ count: Int) -> String {
        switch lang {
        case .en: return count == 1 ? "1 DIGIT" : "\(count) DIGITS"
        case .ru:
            if count == 1 { return "1 ЦИФРА" }
            if count <= 4 { return "\(count) ЦИФРЫ" }
            return "\(count) ЦИФР"
        case .uk:
            if count == 1 { return "1 ЦИФРА" }
            if count <= 4 { return "\(count) ЦИФРИ" }
            return "\(count) ЦИФР"
        case .es: return count == 1 ? "1 DÍGITO" : "\(count) DÍGITOS"
        case .de: return count == 1 ? "1 ZIFFER" : "\(count) ZIFFERN"
        case .fr: return count == 1 ? "1 CHIFFRE" : "\(count) CHIFFRES"
        case .ja: return "\(count)桁"
        case .zh: return "\(count)位密码"
        }
    }

    func chapterName(_ chapter: VaultChapter) -> String {
        switch (lang, chapter) {
        case (.en, .classicBank): return "Classic Bank"
        case (.en, .obsidianStealth): return "Obsidian Vault"
        case (.en, .cyberVault): return "Cyber Vault"
        case (.en, .royalTreasury): return "Royal Treasury"
        case (.en, .grandMaster): return "Grand Master"

        case (.ru, .classicBank): return "Классический банк"
        case (.ru, .obsidianStealth): return "Обсидиан Стелс"
        case (.ru, .cyberVault): return "Кибер-хранилище"
        case (.ru, .royalTreasury): return "Королевская казна"
        case (.ru, .grandMaster): return "Гранд-Мастер"

        case (.uk, .classicBank): return "Класичний банк"
        case (.uk, .obsidianStealth): return "Обсидіан Стелс"
        case (.uk, .cyberVault): return "Кібер-сховище"
        case (.uk, .royalTreasury): return "Королівська скарбниця"
        case (.uk, .grandMaster): return "Гранд-Майстер"

        case (.es, .classicBank): return "Banco Clásico"
        case (.es, .obsidianStealth): return "Bóveda Obsidiana"
        case (.es, .cyberVault): return "Ciber Bóveda"
        case (.es, .royalTreasury): return "Tesoro Real"
        case (.es, .grandMaster): return "Gran Maestro"

        case (.de, .classicBank): return "Klassik Bank"
        case (.de, .obsidianStealth): return "Obsidian Tresor"
        case (.de, .cyberVault): return "Cyber Tresor"
        case (.de, .royalTreasury): return "Königsschatz"
        case (.de, .grandMaster): return "Großmeister"

        case (.fr, .classicBank): return "Banque Classique"
        case (.fr, .obsidianStealth): return "Coffre Obsidienne"
        case (.fr, .cyberVault): return "Cyber Coffre"
        case (.fr, .royalTreasury): return "Trésor Royal"
        case (.fr, .grandMaster): return "Grand Maître"

        case (.ja, .classicBank): return "クラシック銀行"
        case (.ja, .obsidianStealth): return "オブシディアン"
        case (.ja, .cyberVault): return "サイバー金庫"
        case (.ja, .royalTreasury): return "王立宝物庫"
        case (.ja, .grandMaster): return "グランドマスター"

        case (.zh, .classicBank): return "经典银行"
        case (.zh, .obsidianStealth): return "曜石密库"
        case (.zh, .cyberVault): return "赛博金库"
        case (.zh, .royalTreasury): return "皇家宝库"
        case (.zh, .grandMaster): return "宗师终极金库"
        }
    }

    var allLevelsClearedBadge: String {
        switch lang {
        case .en: return "ALL 50 LEVELS CLEARED!"
        case .ru: return "ВСЕ 50 УРОВНЕЙ ПРОЙДЕНЫ!"
        case .uk: return "УСІ 50 РІВНІВ ПРОЙДЕНО!"
        case .es: return "¡LOS 50 NIVELES SUPERADOS!"
        case .de: return "ALLE 50 LEVEL GESCHAFFT!"
        case .fr: return "LES 50 NIVEAUX RÉUSSIS !"
        case .ja: return "全50レベル制覇！"
        case .zh: return "全部50关已通关！"
        }
    }

    var bestLabel: String {
        switch lang {
        case .en: return "BEST"
        case .ru: return "РЕКОРД"
        case .uk: return "РЕКОРД"
        case .es: return "RÉCORD"
        case .de: return "BESTZEIT"
        case .fr: return "RECORD"
        case .ja: return "ベスト"
        case .zh: return "最佳"
        }
    }

    var backToMenu: String {
        switch lang {
        case .en: return "MENU"
        case .ru: return "МЕНЮ"
        case .uk: return "МЕНЮ"
        case .es: return "MENÚ"
        case .de: return "MENÜ"
        case .fr: return "MENU"
        case .ja: return "メニュー"
        case .zh: return "菜单"
        }
    }

    // MARK: - Settings Modal
    var settingsTitle: String {
        switch lang {
        case .en: return "SETTINGS"
        case .ru: return "НАСТРОЙКИ"
        case .uk: return "НАЛАШТУВАННЯ"
        case .es: return "AJUSTES"
        case .de: return "EINSTELLUNGEN"
        case .fr: return "PARAMÈTRES"
        case .ja: return "設定"
        case .zh: return "设置"
        }
    }

    var languageHeader: String {
        switch lang {
        case .en: return "LANGUAGE"
        case .ru: return "ЯЗЫК"
        case .uk: return "МОВА"
        case .es: return "IDIOMA"
        case .de: return "SPRACHE"
        case .fr: return "LANGUE"
        case .ja: return "言語"
        case .zh: return "语言"
        }
    }

    var soundEffectsLabel: String {
        switch lang {
        case .en: return "SOUND EFFECTS"
        case .ru: return "ЗВУКОВЫЕ ЭФФЕКТЫ"
        case .uk: return "ЗВУКОВІ ЕФЕКТИ"
        case .es: return "EFECTOS DE SONIDO"
        case .de: return "SOUNDEFFEKTE"
        case .fr: return "EFFETS SONORES"
        case .ja: return "効果音"
        case .zh: return "音效"
        }
    }

    var keepOnTopLabel: String {
        switch lang {
        case .en: return "KEEP ON TOP"
        case .ru: return "ПОВЕРХ ОКОН"
        case .uk: return "ПОВЕРХ ВІКОН"
        case .es: return "SIEMPRE VISIBLE"
        case .de: return "IM VORDERGRUND"
        case .fr: return "TOUJOURS AU-DESSUS"
        case .ja: return "常に手前に表示"
        case .zh: return "窗口置顶"
        }
    }

    var doneButton: String {
        switch lang {
        case .en: return "DONE"
        case .ru: return "ГОТОВО"
        case .uk: return "ГОТОВО"
        case .es: return "LISTO"
        case .de: return "FERTIG"
        case .fr: return "TERMINÉ"
        case .ja: return "完了"
        case .zh: return "完成"
        }
    }

    // MARK: - Gameplay HUD
    func directionLabel(_ dir: TurnDirection, wrongWay: Bool) -> String {
        let base: String
        switch (lang, dir) {
        case (.en, .clockwise): base = "TURN CLOCKWISE"
        case (.en, .counterClockwise): base = "TURN COUNTER-CLOCKWISE"
        case (.ru, .clockwise): base = "ПО ЧАСОВОЙ"
        case (.ru, .counterClockwise): base = "ПРОТИВ ЧАСОВОЙ"
        case (.uk, .clockwise): base = "ЗА ГОДИННИКОВОЮ"
        case (.uk, .counterClockwise): base = "ПРОТИ ГОДИННИКОВОЇ"
        case (.es, .clockwise): base = "GIRA A LA DERECHA"
        case (.es, .counterClockwise): base = "GIRA A LA IZQUIERDA"
        case (.de, .clockwise): base = "RECHTS DREHEN"
        case (.de, .counterClockwise): base = "LINKS DREHEN"
        case (.fr, .clockwise): base = "SENS HORAIRE"
        case (.fr, .counterClockwise): base = "SENS ANTIHORAIRE"
        case (.ja, .clockwise): base = "時計回りに回す"
        case (.ja, .counterClockwise): base = "反時計回りに回す"
        case (.zh, .clockwise): base = "顺时针旋转"
        case (.zh, .counterClockwise): base = "逆时针旋转"
        }
        guard wrongWay else { return base }
        let prefix: String
        switch lang {
        case .en: prefix = "WRONG WAY — "
        case .ru: prefix = "НЕ ТУДА — "
        case .uk: prefix = "НЕ ТУДИ — "
        case .es: prefix = "AL REVÉS — "
        case .de: prefix = "FALSCH — "
        case .fr: prefix = "MAUVAIS SENS — "
        case .ja: prefix = "逆方向 — "
        case .zh: prefix = "方向反了 — "
        }
        return prefix + base
    }

    var triesLabel: String {
        switch lang {
        case .en: return "TRIES"
        case .ru: return "ПОПЫТКИ"
        case .uk: return "СПРОБИ"
        case .es: return "INTENTOS"
        case .de: return "VERSUCHE"
        case .fr: return "ESSAIS"
        case .ja: return "残り"
        case .zh: return "次数"
        }
    }

    var hintRotate: String {
        switch lang {
        case .en: return "Circle / Scroll"
        case .ru: return "Круг / Скролл"
        case .uk: return "Коло / Скрол"
        case .es: return "Círculo / Scroll"
        case .de: return "Kreis / Scrollen"
        case .fr: return "Cercle / Défiler"
        case .ja: return "円 / スクロール"
        case .zh: return "画圈 / 滚动"
        }
    }

    var hintLock: String {
        switch lang {
        case .en: return "Force Press / Space"
        case .ru: return "Force Touch / Пробел"
        case .uk: return "Force Touch / Пробіл"
        case .es: return "Force Touch / Espacio"
        case .de: return "Force Touch / Leertaste"
        case .fr: return "Force Touch / Espace"
        case .ja: return "強め押し / Space"
        case .zh: return "用力按压 / 空格"
        }
    }

    // MARK: - Victory & Alarm
    var vaultWord: String {
        switch lang {
        case .en: return "VAULT"
        case .ru: return "СЕЙФ"
        case .uk: return "СЕЙФ"
        case .es: return "BÓVEDA"
        case .de: return "TRESOR"
        case .fr: return "COFFRE"
        case .ja: return "金庫"
        case .zh: return "金库"
        }
    }

    var crackedWord: String {
        switch lang {
        case .en: return "CRACKED"
        case .ru: return "ВЗЛОМАН"
        case .uk: return "ЗЛАМАНО"
        case .es: return "ABIERTA"
        case .de: return "GEKNACKT"
        case .fr: return "OUVERT"
        case .ja: return "解錠"
        case .zh: return "已破解"
        }
    }

    var newBadge: String {
        switch lang {
        case .en: return "NEW"
        case .ru: return "НОВОЕ"
        case .uk: return "НОВЕ"
        case .es: return "NUEVO"
        case .de: return "NEU"
        case .fr: return "NOUVEAU"
        case .ja: return "新規"
        case .zh: return "新获得"
        }
    }

    var timeLabel: String {
        switch lang {
        case .en: return "TIME"
        case .ru: return "ВРЕМЯ"
        case .uk: return "ЧАС"
        case .es: return "TIEMPO"
        case .de: return "ZEIT"
        case .fr: return "TEMPS"
        case .ja: return "タイム"
        case .zh: return "用时"
        }
    }

    var codeLabel: String {
        switch lang {
        case .en: return "CODE"
        case .ru: return "КОД"
        case .uk: return "КОД"
        case .es: return "CÓDIGO"
        case .de: return "CODE"
        case .fr: return "CODE"
        case .ja: return "コード"
        case .zh: return "密码"
        }
    }

    var nextLevelButton: String {
        switch lang {
        case .en: return "NEXT LEVEL"
        case .ru: return "СЛЕДУЮЩИЙ УРОВЕНЬ"
        case .uk: return "НАСТУПНИЙ РІВЕНЬ"
        case .es: return "SIGUIENTE NIVEL"
        case .de: return "NÄCHSTES LEVEL"
        case .fr: return "NIVEAU SUIVANT"
        case .ja: return "次のレベルへ"
        case .zh: return "下一关"
        }
    }

    var nextVaultButton: String {
        switch lang {
        case .en: return "NEXT VAULT"
        case .ru: return "СЛЕДУЮЩИЙ СЕЙФ"
        case .uk: return "НАСТУПНИЙ СЕЙФ"
        case .es: return "SIGUIENTE"
        case .de: return "NÄCHSTER TRESOR"
        case .fr: return "COFFRE SUIVANT"
        case .ja: return "次の金庫へ"
        case .zh: return "下一个金库"
        }
    }

    var shareResultButton: String {
        switch lang {
        case .en: return "COPY RESULT"
        case .ru: return "ПОДЕЛИТЬСЯ"
        case .uk: return "ПОДІЛИТИСЯ"
        case .es: return "COPIAR"
        case .de: return "TEILEN"
        case .fr: return "PARTAGER"
        case .ja: return "結果をコピー"
        case .zh: return "复制成绩"
        }
    }

    var copiedLabel: String {
        switch lang {
        case .en: return "COPIED!"
        case .ru: return "СКОПИРОВАНО!"
        case .uk: return "СКОПІЙОВАНО!"
        case .es: return "¡COPIADO!"
        case .de: return "KOPIERT!"
        case .fr: return "COPIÉ !"
        case .ja: return "コピー完了!"
        case .zh: return "已复制!"
        }
    }

    var alarmTriggered: String {
        switch lang {
        case .en: return "ALARM TRIGGERED"
        case .ru: return "СРАБОТАЛА ТРЕВОГА"
        case .uk: return "СПРАЦЮВАЛА ТРИВОГА"
        case .es: return "ALARMA ACTIVADA"
        case .de: return "ALARM AUSGELÖST"
        case .fr: return "ALARME DÉCLENCHÉE"
        case .ja: return "警報が作動"
        case .zh: return "触发警报"
        }
    }

    var combinationWas: String {
        switch lang {
        case .en: return "COMBINATION WAS"
        case .ru: return "КОД БЫЛ"
        case .uk: return "КОД БУВ"
        case .es: return "EL CÓDIGO ERA"
        case .de: return "DER CODE WAR"
        case .fr: return "LE CODE ÉTAIT"
        case .ja: return "正解の番号"
        case .zh: return "正确密码"
        }
    }

    var tryAgainButton: String {
        switch lang {
        case .en: return "TRY AGAIN"
        case .ru: return "ЕЩЁ РАЗ"
        case .uk: return "ЩЕ РАЗ"
        case .es: return "REINTENTAR"
        case .de: return "NOCHMAL"
        case .fr: return "RÉESSAYER"
        case .ja: return "もう一度"
        case .zh: return "再试一次"
        }
    }

    var treasuresWord: String {
        switch lang {
        case .en: return "TREASURES"
        case .ru: return "СОКРОВИЩ"
        case .uk: return "СКАРБІВ"
        case .es: return "TESOROS"
        case .de: return "SCHÄTZE"
        case .fr: return "TRÉSORS"
        case .ja: return "コレクション"
        case .zh: return "藏品"
        }
    }

    // MARK: - Trophies & Skins
    func lootTitle(_ item: LootItem) -> String {
        switch (lang, item) {
        case (.en, .goldenDuck): return "ROYAL GOLDEN DUCKY"
        case (.en, .goldIngots): return "BULLION & CASH VAULT"
        case (.en, .emeraldDiamond): return "ORBITAL VAULT CRYSTAL"
        case (.en, .obsidianCat): return "LUCKY VAULT CAT"

        case (.ru, .goldenDuck): return "КОРОЛЕВСКАЯ УТОЧКА"
        case (.ru, .goldIngots): return "СЛИТКИ И КУПЮРЫ"
        case (.ru, .emeraldDiamond): return "КРИСТАЛЛ СЕЙФА"
        case (.ru, .obsidianCat): return "УДАЧЛИВЫЙ КОТИК"

        case (.uk, .goldenDuck): return "КОРОЛІВСЬКА КАЧКА"
        case (.uk, .goldIngots): return "ЗЛИТКИ ТА КУПЮРИ"
        case (.uk, .emeraldDiamond): return "КРИСТАЛ СЕЙФА"
        case (.uk, .obsidianCat): return "ЩАСЛИВИЙ КОТИК"

        case (.es, .goldenDuck): return "PATITO REAL DE ORO"
        case (.es, .goldIngots): return "LINGOTES Y BILLETES"
        case (.es, .emeraldDiamond): return "CRISTAL DE BÓVEDA"
        case (.es, .obsidianCat): return "GATO DE LA SUERTE"

        case (.de, .goldenDuck): return "GOLDENE KÖNIGSGUMMIENTE"
        case (.de, .goldIngots): return "GOLDBARREN & BARGELD"
        case (.de, .emeraldDiamond): return "TRESOR-KRISTALL"
        case (.de, .obsidianCat): return "GLÜCKSKATZE"

        case (.fr, .goldenDuck): return "CANARD ROYAL EN OR"
        case (.fr, .goldIngots): return "LINGOTS & BILLETS"
        case (.fr, .emeraldDiamond): return "CRISTAL DU COFFRE"
        case (.fr, .obsidianCat): return "CHAT PORTE-BONHEUR"

        case (.ja, .goldenDuck): return "黄金の王冠アヒル"
        case (.ja, .goldIngots): return "金の延べ棒＆札束"
        case (.ja, .emeraldDiamond): return "軌道クリスタル"
        case (.ja, .obsidianCat): return "招き金庫ネコ"

        case (.zh, .goldenDuck): return "皇家黄金小鸭"
        case (.zh, .goldIngots): return "金条与钞票堆"
        case (.zh, .emeraldDiamond): return "星轨翡翠水晶"
        case (.zh, .obsidianCat): return "招财金库猫"
        }
    }

    func lootSubtitle(_ item: LootItem) -> String {
        switch (lang, item) {
        case (.en, .goldenDuck): return "24K Crowned Legend"
        case (.en, .goldIngots): return "999.9 Pure Bullion"
        case (.en, .emeraldDiamond): return "Priceless Faceted Gem"
        case (.en, .obsidianCat): return "Brings 31 Hz Fortune"

        case (.ru, .goldenDuck): return "Корона и 3 слитка 999.9"
        case (.ru, .goldIngots): return "6 слитков и пачки налички"
        case (.ru, .emeraldDiamond): return "Изумруд с орбитой осколков"
        case (.ru, .obsidianCat): return "Держит золотую монету"

        case (.uk, .goldenDuck): return "Корона та 3 злитки 999.9"
        case (.uk, .goldIngots): return "6 злитків та пачки готівки"
        case (.uk, .emeraldDiamond): return "Смарагд з орбітою уламків"
        case (.uk, .obsidianCat): return "Тримає золоту монету"

        case (.es, .goldenDuck): return "Corona real y lingotes 24K"
        case (.es, .goldIngots): return "Oro puro 999.9 y fajos"
        case (.es, .emeraldDiamond): return "Gema esmeralda flotante"
        case (.es, .obsidianCat): return "Guardián de la moneda"

        case (.de, .goldenDuck): return "Krone & 24K Goldbarren"
        case (.de, .goldIngots): return "999.9 Feingold & Scheine"
        case (.de, .emeraldDiamond): return "Schwebender Smaragd"
        case (.de, .obsidianCat): return "Hält eine Goldmünze"

        case (.fr, .goldenDuck): return "Couronne et lingots 24K"
        case (.fr, .goldIngots): return "Or pur 999.9 et liasses"
        case (.fr, .emeraldDiamond): return "Émeraude en lévitation"
        case (.fr, .obsidianCat): return "Tient une pièce d'or"

        case (.ja, .goldenDuck): return "王冠と24Kゴールドバー"
        case (.ja, .goldIngots): return "純金999.9のピラミッド"
        case (.ja, .emeraldDiamond): return "浮遊するエメラルド"
        case (.ja, .obsidianCat): return "金貨を持つ幸運の猫"

        case (.zh, .goldenDuck): return "红宝石皇冠与24K金条"
        case (.zh, .goldIngots): return "999.9纯金金字塔"
        case (.zh, .emeraldDiamond): return "悬浮星轨祖母绿"
        case (.zh, .obsidianCat): return "手握金币的招财猫"
        }
    }

    var lockedTreasureTitle: String {
        switch lang {
        case .en: return "UNDISCOVERED"
        case .ru: return "НЕ ОТКРЫТО"
        case .uk: return "НЕ ВІДКРИТО"
        case .es: return "BLOQUEADO"
        case .de: return "UNENTDECKT"
        case .fr: return "VERROUILLÉ"
        case .ja: return "未発見"
        case .zh: return "尚未解锁"
        }
    }

    var lockedTreasureHint: String {
        switch lang {
        case .en: return "Crack more vaults to unlock this 3D treasure"
        case .ru: return "Взломай ещё сейфы, чтобы найти это сокровище"
        case .uk: return "Зламай ще сейфи, щоб знайти цей скарб"
        case .es: return "Abre más bóvedas para descubrir este tesoro"
        case .de: return "Knacke weitere Tresore, um diesen Schatz zu finden"
        case .fr: return "Ouvrez plus de coffres pour débloquer ce trésor"
        case .ja: return "さらに金庫を開けてこのお宝を発見しよう"
        case .zh: return "破解更多金库以解锁此3D藏品"
        }
    }

    var inspect3DHint: String {
        switch lang {
        case .en: return "Drag or scroll to spin treasure in 3D"
        case .ru: return "Крути трекпадом, чтобы рассмотреть в 3D"
        case .uk: return "Крути трекпадом, щоб роздивитись у 3D"
        case .es: return "Desliza o gira para ver en 3D"
        case .de: return "Ziehen oder scrollen für 3D-Ansicht"
        case .fr: return "Faites glisser pour tourner en 3D"
        case .ja: return "ドラッグやスクロールで3D回転"
        case .zh: return "拖动或滚动以3D旋转查看"
        }
    }

    // MARK: - How-To-Play Guide
    var guideTitle: String {
        switch lang {
        case .en: return "HOW TO CRACK THE VAULT"
        case .ru: return "КАК ВЗЛОМАТЬ СЕЙФ"
        case .uk: return "ЯК ЗЛАМАТИ СЕЙФ"
        case .es: return "CÓMO ABRIR LA BÓVEDA"
        case .de: return "SO KNACKST DU DEN TRESOR"
        case .fr: return "COMMENT OUVRIR LE COFFRE"
        case .ja: return "金庫の開け方"
        case .zh: return "金库破解指南"
        }
    }

    var guideSubtitle: String {
        switch lang {
        case .en: return "No visual hints — trust your trackpad vibration"
        case .ru: return "Никаких визуальных подсказок — только вибрация трекпада"
        case .uk: return "Жодних візуальних підказок — лише вібрація трекпада"
        case .es: return "Sin pistas visuales — confía en la vibración del trackpad"
        case .de: return "Keine visuellen Hinweise — vertraue dem Trackpad"
        case .fr: return "Aucun indice visuel — fiez-vous à la vibration du trackpad"
        case .ja: return "視覚ヒントなし — トラックパッドの振動だけを頼りに"
        case .zh: return "无视觉提示 — 全靠触控板震动寻找密码"
        }
    }

    var guideStep1Title: String {
        switch lang {
        case .en: return "1. Spin in the shown direction"
        case .ru: return "1. Крути в указанную сторону"
        case .uk: return "1. Крути у вказаний бік"
        case .es: return "1. Gira en la dirección indicada"
        case .de: return "1. In die angezeigte Richtung drehen"
        case .fr: return "1. Tournez dans le sens indiqué"
        case .ja: return "1. 表示された方向に回す"
        case .zh: return "1. 按指示方向旋转"
        }
    }

    var guideStep1Detail: String {
        switch lang {
        case .en: return "Trace circles on the trackpad or use 2-finger scroll (↻ → ↺ → ↻). Arrows ← → nudge by 1."
        case .ru: return "Води круги по трекпаду или крути двумя пальцами (↻ → ↺ → ↻). Стрелки ← → сдвигают на 1."
        case .uk: return "Води кола по трекпаду або скроль двома пальцями (↻ → ↺ → ↻). Стрілки ← → зсувають на 1."
        case .es: return "Traza círculos en el trackpad o usa scroll con 2 dedos (↻ → ↺ → ↻). Flechas ← → ajustan ±1."
        case .de: return "Kreise auf dem Trackpad ziehen oder mit 2 Fingern scrollen (↻ → ↺ → ↻). Pfeile ← → für ±1."
        case .fr: return "Tracez des cercles ou défilez à 2 doigts (↻ → ↺ → ↻). Les flèches ← → ajustent de 1."
        case .ja: return "トラックパッドで円を描くか2本指スクロール（↻→↺→↻）。矢印キーで1目盛り調整。"
        case .zh: return "在触控板上画圈或双指滚动（↻ → ↺ → ↻），方向键 ← → 可微调 1 格。"
        }
    }

    var guideStep2Title: String {
        switch lang {
        case .en: return "2. Feel the secret vibration"
        case .ru: return "2. Почувствуй секретную вибрацию"
        case .uk: return "2. Відчуй секретну вібрацію"
        case .es: return "2. Siente la vibración secreta"
        case .de: return "2. Spüre die geheime Vibration"
        case .fr: return "2. Ressentez la vibration secrète"
        case .ja: return "2. 秘密の振動を感じ取る"
        case .zh: return "2. 感受秘密震动"
        }
    }

    var guideStep2Detail: String {
        switch lang {
        case .en: return "Wrong numbers are silent. A light tick warns 1–2 away, and the exact digit rumbles continuously."
        case .ru: return "Неверные числа молчат. За 1–2 деления идёт лёгкий тик, а ровно на цели трекпад непрерывно вибрирует."
        case .uk: return "Невірні числа мовчать. За 1–2 поділки йде легкий тік, а рівно на цілі трекпад безперервно вібрує."
        case .es: return "Los números falsos no vibran. A 1–2 marcas notas un toque y el número exacto vibra sin parar."
        case .de: return "Falsche Zahlen bleiben still. 1–2 davor ein leichtes Tippen, bei der richtigen Zahl dauerhafte Vibration."
        case .fr: return "Les mauvais chiffres sont silencieux. Un léger clic prévient à 1–2 crans, le bon chiffre vibre en continu."
        case .ja: return "ハズレは無振動。1〜2目盛り前で軽いクリック、正解の数字では連続振動します。"
        case .zh: return "错误数字完全静默；距目标1–2格有轻微提示；准确命中时会持续震动。"
        }
    }

    var guideStep3Title: String {
        switch lang {
        case .en: return "3. Lock every pin in sequence"
        case .ru: return "3. Зафиксируй все пины по очереди"
        case .uk: return "3. Зафіксуй усі піни по черзі"
        case .es: return "3. Fija todos los pasadores"
        case .de: return "3. Alle Stifte nacheinander einrasten"
        case .fr: return "3. Verrouillez toutes les goupilles"
        case .ja: return "3. すべてのピンを順番にロック"
        case .zh: return "3. 依次锁定全部锁销"
        }
    }

    var guideStep3Detail: String {
        switch lang {
        case .en: return "Deep-press Force Touch, click, or hit Space when you feel the rumble to open the vault."
        case .ru: return "Продави Force Touch, кликни или нажми Пробел, когда чувствуешь вибрацию — и забери добычу!"
        case .uk: return "Продави Force Touch, клікни або натисни Пробіл, коли відчуваєш вібрацію — і забери здобич!"
        case .es: return "Presiona con Force Touch, haz clic o pulsa Espacio al sentir la vibración para abrir la bóveda."
        case .de: return "Drücke Force Touch, klicke oder drücke die Leertaste bei der Vibration, um den Tresor zu öffnen."
        case .fr: return "Appuyez fort (Force Touch), cliquez ou appuyez sur Espace pendant la vibration pour ouvrir."
        case .ja: return "振動を感じたらForce Touch（強め押し）、クリック、またはSpaceキーで解錠！"
        case .zh: return "感受到持续震动时用力按压（Force Touch）、点击或按空格即可锁定开锁。"
        }
    }

    var startCrackingButton: String {
        switch lang {
        case .en: return "START CRACKING"
        case .ru: return "НАЧАТЬ ВЗЛОМ"
        case .uk: return "ПОЧАТИ ЗЛАМ"
        case .es: return "EMPEZAR"
        case .de: return "LOS GEHT'S"
        case .fr: return "COMMENCER"
        case .ja: return "解錠を始める"
        case .zh: return "开始破解"
        }
    }
}
