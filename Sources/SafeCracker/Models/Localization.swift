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
        case (.en, .classicBank): return "Mini Safe"
        case (.en, .obsidianStealth): return "Office Cube"
        case (.en, .cyberVault): return "Fireproof Tower"
        case (.en, .royalTreasury): return "Bank Vault"
        case (.en, .grandMaster): return "Fort Knox"

        case (.ru, .classicBank): return "Мини-сейф"
        case (.ru, .obsidianStealth): return "Офисный куб"
        case (.ru, .cyberVault): return "Огнестойкий шкаф"
        case (.ru, .royalTreasury): return "Банковское хранилище"
        case (.ru, .grandMaster): return "Цитадель Форт-Нокс"

        case (.uk, .classicBank): return "Міні-сейф"
        case (.uk, .obsidianStealth): return "Офісний куб"
        case (.uk, .cyberVault): return "Вогнестійка шафа"
        case (.uk, .royalTreasury): return "Банківське сховище"
        case (.uk, .grandMaster): return "Цитадель Форт-Нокс"

        case (.es, .classicBank): return "Mini Caja"
        case (.es, .obsidianStealth): return "Cubo de Oficina"
        case (.es, .cyberVault): return "Torre Ignífuga"
        case (.es, .royalTreasury): return "Bóveda Bancaria"
        case (.es, .grandMaster): return "Fort Knox"

        case (.de, .classicBank): return "Mini-Tresor"
        case (.de, .obsidianStealth): return "Büro-Würfel"
        case (.de, .cyberVault): return "Feuerschutz-Turm"
        case (.de, .royalTreasury): return "Bank-Tresor"
        case (.de, .grandMaster): return "Fort Knox"

        case (.fr, .classicBank): return "Mini Coffre"
        case (.fr, .obsidianStealth): return "Cube de Bureau"
        case (.fr, .cyberVault): return "Armoire Blindée"
        case (.fr, .royalTreasury): return "Coffre de Banque"
        case (.fr, .grandMaster): return "Fort Knox"

        case (.ja, .classicBank): return "ミニ金庫"
        case (.ja, .obsidianStealth): return "オフィスキューブ"
        case (.ja, .cyberVault): return "耐火タワー金庫"
        case (.ja, .royalTreasury): return "銀行大金庫"
        case (.ja, .grandMaster): return "フォートノックス"

        case (.zh, .classicBank): return "迷你家用金库"
        case (.zh, .obsidianStealth): return "办公钢立方"
        case (.zh, .cyberVault): return "防火保险柜"
        case (.zh, .royalTreasury): return "银行金库门"
        case (.zh, .grandMaster): return "诺克斯堡终极库"
        }
    }

    var allLevelsClearedBadge: String {
        let n = VaultConfig.totalLevels
        switch lang {
        case .en: return "ALL \(n) LEVELS CLEARED!"
        case .ru: return "ВСЕ \(n) УРОВНЕЙ ПРОЙДЕНЫ!"
        case .uk: return "УСІ \(n) РІВНІВ ПРОЙДЕНО!"
        case .es: return "¡LOS \(n) NIVELES SUPERADOS!"
        case .de: return "ALLE \(n) LEVEL GESCHAFFT!"
        case .fr: return "LES \(n) NIVEAUX RÉUSSIS !"
        case .ja: return "全\(n)レベル制覇！"
        case .zh: return "全部\(n)关已通关！"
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
        case .en: return "REWARDS"
        case .ru: return "НАГРАД"
        case .uk: return "НАГОРОД"
        case .es: return "PREMIOS"
        case .de: return "BELOHNUNGEN"
        case .fr: return "TRÉSORS"
        case .ja: return "報酬"
        case .zh: return "奖励"
        }
    }

    var rareBadge: String {
        switch lang {
        case .en: return "RARE"
        case .ru: return "РЕДКАЯ"
        case .uk: return "РІДКІСНА"
        case .es: return "RARO"
        case .de: return "SELTEN"
        case .fr: return "RARE"
        case .ja: return "レア"
        case .zh: return "稀有"
        }
    }

    var noMistakesLabel: String {
        switch lang {
        case .en: return "NO MISTAKES"
        case .ru: return "БЕЗ ОШИБОК"
        case .uk: return "БЕЗ ПОМИЛОК"
        case .es: return "SIN FALLOS"
        case .de: return "FEHLERFREI"
        case .fr: return "SANS ERREUR"
        case .ja: return "ノーミス"
        case .zh: return "零失误"
        }
    }

    func speedStarLabel(_ seconds: Int) -> String {
        switch lang {
        case .en: return "≤ \(seconds)s"
        case .ru: return "≤ \(seconds)с"
        case .uk: return "≤ \(seconds)с"
        case .es: return "≤ \(seconds)s"
        case .de: return "≤ \(seconds)s"
        case .fr: return "≤ \(seconds)s"
        case .ja: return "\(seconds)秒以内"
        case .zh: return "≤ \(seconds)秒"
        }
    }

    var replayForStarsTooltip: String {
        switch lang {
        case .en: return "Replay level"
        case .ru: return "Пройти заново"
        case .uk: return "Пройти знову"
        case .es: return "Repetir nivel"
        case .de: return "Level wiederholen"
        case .fr: return "Rejouer le niveau"
        case .ja: return "もう一度挑戦"
        case .zh: return "重玩本关"
        }
    }

    // MARK: - Endless Mode (Levels 51+ ∞)
    var endlessButton: String {
        switch lang {
        case .en: return "ENDLESS"
        case .ru: return "БЕСКОНЕЧНО"
        case .uk: return "НЕСКІНЧЕННО"
        case .es: return "INFINITO"
        case .de: return "ENDLOS"
        case .fr: return "INFINI"
        case .ja: return "エンドレス"
        case .zh: return "无尽模式"
        }
    }

    var endlessUnlockedNext: String {
        switch lang {
        case .en: return "ENDLESS LVL"
        case .ru: return "БЕСКОН. УР."
        case .uk: return "НЕСКІНЧ. РІВ."
        case .es: return "NIVEL INF."
        case .de: return "ENDLOS LVL"
        case .fr: return "NIV. INFINI"
        case .ja: return "エンドレス LV"
        case .zh: return "无尽关卡"
        }
    }

    var timeExpiredTitle: String {
        switch lang {
        case .en: return "TIME'S UP!"
        case .ru: return "ВРЕМЯ ВЫШЛО!"
        case .uk: return "ЧАС ВИЧЕРПАНО!"
        case .es: return "¡TIEMPO AGOTADO!"
        case .de: return "ZEIT ABGELAUFEN!"
        case .fr: return "TEMPS ÉCOULÉ !"
        case .ja: return "タイムアップ！"
        case .zh: return "时间耗尽！"
        }
    }

    func modifierLabel(_ mod: VaultModifier, timeLimit: TimeInterval? = nil) -> String {
        switch (lang, mod) {
        case (.en, .blindDial): return "BLIND DIAL"
        case (.en, .alarmTimer): return "ALARM \(Int(timeLimit ?? 30))s"
        case (.en, .oneShot): return "1 TRY ONLY"
        case (.en, .noApproachTicks): return "PINPOINT"
        case (.en, .decoyPin): return "DECOY PIN"

        case (.ru, .blindDial): return "ВСЛЕПУЮ"
        case (.ru, .alarmTimer): return "ТАЙМЕР \(Int(timeLimit ?? 30))с"
        case (.ru, .oneShot): return "1 ПОПЫТКА"
        case (.ru, .noApproachTicks): return "ЮВЕЛИРНО"
        case (.ru, .decoyPin): return "ОБМАНКА"

        case (.uk, .blindDial): return "НАОСЛІП"
        case (.uk, .alarmTimer): return "ТАЙМЕР \(Int(timeLimit ?? 30))с"
        case (.uk, .oneShot): return "1 СПРОБА"
        case (.uk, .noApproachTicks): return "ЮВЕЛІРНО"
        case (.uk, .decoyPin): return "ОБМАНКА"

        case (.es, .blindDial): return "A CIEGAS"
        case (.es, .alarmTimer): return "ALARMA \(Int(timeLimit ?? 30))s"
        case (.es, .oneShot): return "1 INTENTO"
        case (.es, .noApproachTicks): return "PRECISIÓN"
        case (.es, .decoyPin): return "SEÑUELO"

        case (.de, .blindDial): return "BLIND-MODUS"
        case (.de, .alarmTimer): return "TIMER \(Int(timeLimit ?? 30))s"
        case (.de, .oneShot): return "1 VERSUCH"
        case (.de, .noApproachTicks): return "PRÄZISION"
        case (.de, .decoyPin): return "FALLE"

        case (.fr, .blindDial): return "À L'AVEUGLE"
        case (.fr, .alarmTimer): return "CHRONO \(Int(timeLimit ?? 30))s"
        case (.fr, .oneShot): return "1 ESSAI"
        case (.fr, .noApproachTicks): return "PRÉCISION"
        case (.fr, .decoyPin): return "LEURRE"

        case (.ja, .blindDial): return "ブラインド"
        case (.ja, .alarmTimer): return "制限 \(Int(timeLimit ?? 30))秒"
        case (.ja, .oneShot): return "1回勝負"
        case (.ja, .noApproachTicks): return "ピンポイント"
        case (.ja, .decoyPin): return "ダミーピン"

        case (.zh, .blindDial): return "盲开模式"
        case (.zh, .alarmTimer): return "限时 \(Int(timeLimit ?? 30))秒"
        case (.zh, .oneShot): return "仅1次机会"
        case (.zh, .noApproachTicks): return "精准探测"
        case (.zh, .decoyPin): return "干扰假锁"
        }
    }

    // MARK: - Regular & Rare Vault Rewards
    func lootTitle(_ item: LootItem) -> String {
        switch (lang, item) {
        case (.en, .cashStacks): return "CASH BUNDLES"
        case (.en, .coinHoard): return "GOLD COIN STACKS"
        case (.en, .silverGoldBars): return "SILVER & GOLD BARS"
        case (.en, .gemsAndKey): return "GEMS & VAULT KEY"
        case (.en, .goldenDuck): return "ROYAL GOLDEN DUCKY"
        case (.en, .obsidianCat): return "LUCKY VAULT CAT"
        case (.en, .emeraldDiamond): return "ORBITAL VAULT CRYSTAL"
        case (.en, .goldIngots): return "ROYAL BULLION RESERVE"
        case (.en, .grandMasterCrown): return "GRAND MASTER CROWN"

        case (.ru, .cashStacks): return "ПАЧКИ КУПЮР"
        case (.ru, .coinHoard): return "ЗОЛОТЫЕ МОНЕТЫ"
        case (.ru, .silverGoldBars): return "СЛИТКИ СЕРЕБРА И ЗОЛОТА"
        case (.ru, .gemsAndKey): return "САМОЦВЕТЫ И КЛЮЧ"
        case (.ru, .goldenDuck): return "КОРОЛЕВСКАЯ УТКА"
        case (.ru, .obsidianCat): return "СЧАСТЛИВЫЙ КОТ"
        case (.ru, .emeraldDiamond): return "ОРБИТАЛЬНЫЙ КРИСТАЛЛ"
        case (.ru, .goldIngots): return "КОРОЛЕВСКИЙ ЗАПАС"
        case (.ru, .grandMasterCrown): return "ИМПЕРАТОРСКАЯ КОРОНА"

        case (.uk, .cashStacks): return "ПАЧКИ КУПЮР"
        case (.uk, .coinHoard): return "ЗОЛОТІ МОНЕТИ"
        case (.uk, .silverGoldBars): return "ЗЛИТКИ СРІБЛА І ЗОЛОТА"
        case (.uk, .gemsAndKey): return "САМОЦВІТИ ТА КЛЮЧ"
        case (.uk, .goldenDuck): return "КОРОЛІВСЬКА КАЧКА"
        case (.uk, .obsidianCat): return "ЩАСЛИВИЙ КІТ"
        case (.uk, .emeraldDiamond): return "ОРБІТАЛЬНИЙ КРИСТАЛ"
        case (.uk, .goldIngots): return "КОРОЛІВСЬКИЙ ЗАПАС"
        case (.uk, .grandMasterCrown): return "ІМПЕРАТОРСЬКА КОРОНА"

        case (.es, .cashStacks): return "FAJOS DE BILLETES"
        case (.es, .coinHoard): return "TORRES DE MONEDAS"
        case (.es, .silverGoldBars): return "LINGOTES PLATA Y ORO"
        case (.es, .gemsAndKey): return "GEMAS Y LLAVE DE ORO"
        case (.es, .goldenDuck): return "PATITO REAL DE ORO"
        case (.es, .obsidianCat): return "GATO DE LA SUERTE"
        case (.es, .emeraldDiamond): return "CRISTAL ORBITAL"
        case (.es, .goldIngots): return "RESERVA REAL DE ORO"
        case (.es, .grandMasterCrown): return "CORONA GRAN MAESTRO"

        case (.de, .cashStacks): return "GELD-BÜNDEL"
        case (.de, .coinHoard): return "GOLDMÜNZEN-TÜRME"
        case (.de, .silverGoldBars): return "SILBER- & GOLDBARREN"
        case (.de, .gemsAndKey): return "EDELSTEINE & SCHLÜSSEL"
        case (.de, .goldenDuck): return "GOLDENE KÖNIGSGUMMIENTE"
        case (.de, .obsidianCat): return "GLÜCKSKATZE"
        case (.de, .emeraldDiamond): return "ORBIT-KRISTALL"
        case (.de, .goldIngots): return "KÖNIGLICHE GOLDRESERVE"
        case (.de, .grandMasterCrown): return "GROSSMEISTER-KRONE"

        case (.fr, .cashStacks): return "LIASSES DE BILLETS"
        case (.fr, .coinHoard): return "PILES DE PIÈCES D'OR"
        case (.fr, .silverGoldBars): return "LINGOTS ARGENT & OR"
        case (.fr, .gemsAndKey): return "GEMMES & CLÉ D'OR"
        case (.fr, .goldenDuck): return "CANARD ROYAL EN OR"
        case (.fr, .obsidianCat): return "CHAT PORTE-BONHEUR"
        case (.fr, .emeraldDiamond): return "CRISTAL ORBITAL"
        case (.fr, .goldIngots): return "RÉSERVE ROYALE D'OR"
        case (.fr, .grandMasterCrown): return "COURONNE GRAND MAÎTRE"

        case (.ja, .cashStacks): return "札束スタック"
        case (.ja, .coinHoard): return "金貨タワー"
        case (.ja, .silverGoldBars): return "銀＆金の延べ棒"
        case (.ja, .gemsAndKey): return "宝石と黄金の鍵"
        case (.ja, .goldenDuck): return "黄金の王冠アヒル"
        case (.ja, .obsidianCat): return "招き金庫ネコ"
        case (.ja, .emeraldDiamond): return "軌道クリスタル"
        case (.ja, .goldIngots): return "王立ゴールド備蓄"
        case (.ja, .grandMasterCrown): return "グランドマスターの王冠"

        case (.zh, .cashStacks): return "银行钞票堆"
        case (.zh, .coinHoard): return "24K金币塔"
        case (.zh, .silverGoldBars): return "银条与黄金条"
        case (.zh, .gemsAndKey): return "宝石与金钥匙"
        case (.zh, .goldenDuck): return "皇家黄金小鸭"
        case (.zh, .obsidianCat): return "招财金库猫"
        case (.zh, .emeraldDiamond): return "星轨翡翠水晶"
        case (.zh, .goldIngots): return "皇家黄金储备"
        case (.zh, .grandMasterCrown): return "宗师帝国皇冠"
        }
    }

    func lootSubtitle(_ item: LootItem) -> String {
        let b1 = VaultConfig.levelsPerChapter * 1
        let b2 = VaultConfig.levelsPerChapter * 2
        let b3 = VaultConfig.levelsPerChapter * 3
        let b4 = VaultConfig.levelsPerChapter * 4
        let b5 = VaultConfig.levelsPerChapter * 5
        switch (lang, item) {
        case (.en, .cashStacks): return "Crisp banded bank notes"
        case (.en, .coinHoard): return "7 gleaming 24K coin towers"
        case (.en, .silverGoldBars): return "Platinum & pure 24K trio"
        case (.en, .gemsAndKey): return "Ruby, sapphire & master key"
        case (.en, .goldenDuck): return "Level \(b1) Boss • 24K Legend"
        case (.en, .obsidianCat): return "Level \(b2) Boss • Lucky Guardian"
        case (.en, .emeraldDiamond): return "Level \(b3) Boss • Orbiting Shards"
        case (.en, .goldIngots): return "Level \(b4) Boss • 999.9 Reserve"
        case (.en, .grandMasterCrown): return "Level \(b5) Final • Imperial Jewel"

        case (.ru, .cashStacks): return "Банковские пачки с золотой лентой"
        case (.ru, .coinHoard): return "7 башенок золотых монет 24K"
        case (.ru, .silverGoldBars): return "2 платиновых и золотой слиток"
        case (.ru, .gemsAndKey): return "Рубин, сапфир, аметист и ключ"
        case (.ru, .goldenDuck): return "Уровень \(b1) • Корона и 3 слитка"
        case (.ru, .obsidianCat): return "Уровень \(b2) • Держит золотую монету"
        case (.ru, .emeraldDiamond): return "Уровень \(b3) • Изумруд с орбитой"
        case (.ru, .goldIngots): return "Уровень \(b4) • 6 слитков и кэш"
        case (.ru, .grandMasterCrown): return "Уровень \(b5) • Финальная реликвия"

        case (.uk, .cashStacks): return "Банківські пачки із золотою стрічкою"
        case (.uk, .coinHoard): return "7 веж золотих монет 24K"
        case (.uk, .silverGoldBars): return "2 платинових і золотий злиток"
        case (.uk, .gemsAndKey): return "Рубін, сапфір, аметист і ключ"
        case (.uk, .goldenDuck): return "Рівень \(b1) • Корона та 3 злитки"
        case (.uk, .obsidianCat): return "Рівень \(b2) • Тримає золоту монету"
        case (.uk, .emeraldDiamond): return "Рівень \(b3) • Смарагд з орбітою"
        case (.uk, .goldIngots): return "Рівень \(b4) • 6 злитків і готівка"
        case (.uk, .grandMasterCrown): return "Рівень \(b5) • Фінальна реліквія"

        case (.es, .cashStacks): return "Fajos bancarios recién sellados"
        case (.es, .coinHoard): return "7 torres de monedas 24K"
        case (.es, .silverGoldBars): return "Trío de platino y oro puro"
        case (.es, .gemsAndKey): return "Rubí, zafiro y llave maestra"
        case (.es, .goldenDuck): return "Nivel \(b1) • Leyenda 24K"
        case (.es, .obsidianCat): return "Nivel \(b2) • Guardián de la moneda"
        case (.es, .emeraldDiamond): return "Nivel \(b3) • Gema flotante"
        case (.es, .goldIngots): return "Nivel \(b4) • Oro puro 999.9"
        case (.es, .grandMasterCrown): return "Nivel \(b5) • Reliquia imperial"

        case (.de, .cashStacks): return "Frische gebündelte Banknoten"
        case (.de, .coinHoard): return "7 glänzende 24K Münztürme"
        case (.de, .silverGoldBars): return "Platin- & Feingold-Trio"
        case (.de, .gemsAndKey): return "Rubin, Saphir & Tresorschlüssel"
        case (.de, .goldenDuck): return "Level \(b1) • Krone & Goldbarren"
        case (.de, .obsidianCat): return "Level \(b2) • Hält eine Goldmünze"
        case (.de, .emeraldDiamond): return "Level \(b3) • Schwebender Smaragd"
        case (.de, .goldIngots): return "Level \(b4) • 999.9 Goldpyramide"
        case (.de, .grandMasterCrown): return "Level \(b5) • Kaiserliche Krone"

        case (.fr, .cashStacks): return "Liasses bancaires scellées d'or"
        case (.fr, .coinHoard): return "7 tours de pièces 24K"
        case (.fr, .silverGoldBars): return "Trio platine et or pur"
        case (.fr, .gemsAndKey): return "Rubis, saphir et clé du coffre"
        case (.fr, .goldenDuck): return "Niveau \(b1) • Légende 24K"
        case (.fr, .obsidianCat): return "Niveau \(b2) • Tient une pièce d'or"
        case (.fr, .emeraldDiamond): return "Niveau \(b3) • Émeraude en lévitation"
        case (.fr, .goldIngots): return "Niveau \(b4) • Pyramide d'or 999.9"
        case (.fr, .grandMasterCrown): return "Niveau \(b5) • Relique impériale"

        case (.ja, .cashStacks): return "金の帯付き銀行札束"
        case (.ja, .coinHoard): return "輝く24K金貨の7連タワー"
        case (.ja, .silverGoldBars): return "プラチナ銀と純金トリオ"
        case (.ja, .gemsAndKey): return "ルビー・サファイアと黄金の鍵"
        case (.ja, .goldenDuck): return "レベル\(b1) • 王冠と24K金塊"
        case (.ja, .obsidianCat): return "レベル\(b2) • 金貨を持つ招き猫"
        case (.ja, .emeraldDiamond): return "レベル\(b3) • 浮遊エメラルド"
        case (.ja, .goldIngots): return "レベル\(b4) • 純金ピラミッド"
        case (.ja, .grandMasterCrown): return "レベル\(b5) • 究極の帝国王冠"

        case (.zh, .cashStacks): return "金带封捆的银行现钞"
        case (.zh, .coinHoard): return "7座闪耀24K金币塔"
        case (.zh, .silverGoldBars): return "铂银与纯金三联金条"
        case (.zh, .gemsAndKey): return "红蓝宝石与黄金主钥匙"
        case (.zh, .goldenDuck): return "第\(b1)关 • 皇冠与24K金条"
        case (.zh, .obsidianCat): return "第\(b2)关 • 手握金币的招财猫"
        case (.zh, .emeraldDiamond): return "第\(b3)关 • 悬浮星轨祖母绿"
        case (.zh, .goldIngots): return "第\(b4)关 • 999.9纯金金字塔"
        case (.zh, .grandMasterCrown): return "第\(b5)关 • 终极帝国皇冠"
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
        case .en: return "Every notch clicks softly. One tick away feels firmer, and the exact digit rumbles strongly without stopping."
        case .ru: return "Каждая цифра слегка щёлкает. За 1 деление тик плотнее, а ровно на цели трекпад сильно и непрерывно вибрирует."
        case .uk: return "Кожна цифра злегка клацає. За 1 поділку тік щільніший, а рівно на цілі трекпад сильно й безперервно вібрує."
        case .es: return "Cada número vibra muy suave. A 1 marca se siente más firme y el número exacto vibra fuerte sin parar."
        case .de: return "Jede Zahl klickt sanft. 1 davor spürbar fester, und die richtige Zahl vibriert stark und dauerhaft."
        case .fr: return "Chaque chiffre clique doucement. À 1 cran le clic se renforce, et le bon chiffre vibre fort en continu."
        case .ja: return "各数字で軽くクリック。1目盛り前で少し強まり、正解の数字では強く連続振動します。"
        case .zh: return "每个数字都会轻触震动；距目标1格更清晰；准确命中时会强烈持续震动。"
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

    // MARK: - iOS Mobile Controls & Guide
    var lockPinButton: String {
        switch lang {
        case .en: return "LOCK PIN"
        case .ru: return "ЗАФИКСИРОВАТЬ"
        case .uk: return "ЗАФІКСУВАТИ"
        case .es: return "FIJAR NÚMERO"
        case .de: return "EINRASTEN"
        case .fr: return "VERROUILLER"
        case .ja: return "ロックする"
        case .zh: return "锁定数字"
        }
    }

    var iosGuideSubtitle: String {
        switch lang {
        case .en: return "No visual hints — trust your iPhone Taptic Engine"
        case .ru: return "Никаких визуальных подсказок — только вибрация iPhone"
        case .uk: return "Жодних візуальних підказок — лише вібрація iPhone"
        case .es: return "Sin pistas visuales — confía en la vibración del iPhone"
        case .de: return "Keine visuellen Hinweise — vertraue der iPhone-Haptik"
        case .fr: return "Aucun indice visuel — fiez-vous aux vibrations de l'iPhone"
        case .ja: return "視覚ヒントなし — iPhoneの振動だけを頼りに"
        case .zh: return "无视觉提示 — 全靠 iPhone 震动寻找密码"
        }
    }

    var iosGuideStep1Detail: String {
        switch lang {
        case .en: return "Drag in a circle on the 3D dial in the shown direction (↻ → ↺). Use ◀ ▶ buttons for ±1 precision."
        case .ru: return "Крути 3D-диск пальцем по кругу в указанную сторону (↻ → ↺). Кнопки ◀ ▶ сдвигают на ±1."
        case .uk: return "Крути 3D-диск пальцем по колу у вказаний бік (↻ → ↺). Кнопки ◀ ▶ зсувають на ±1."
        case .es: return "Gira el dial 3D con un dedo en la dirección indicada (↻ → ↺). Botones ◀ ▶ ajustan ±1."
        case .de: return "Drehe das 3D-Rad mit einem Finger in die angezeigte Richtung. ◀ ▶ für ±1 Feineinstellung."
        case .fr: return "Tournez le cadran 3D au doigt dans le sens indiqué (↻ → ↺). Boutons ◀ ▶ pour ±1."
        case .ja: return "3Dダイヤルを指で円を描くように回します。◀ ▶ ボタンで1目盛りずつ微調整できます。"
        case .zh: return "用手指在 3D 转盘上按指示方向画圈旋转，点击 ◀ ▶ 按钮可微调 1 格。"
        }
    }

    var iosGuideStep3Detail: String {
        switch lang {
        case .en: return "When you feel the deep heavy mechanical drop, tap LOCK PIN (or tap the center hub) to lock it in."
        case .ru: return "Почувствовал глубокий тяжёлый «провал» механизма — нажми ЗАФИКСИРОВАТЬ или тапни по центру диска."
        case .uk: return "Відчув глибокий важкий «провал» механізму — натисни ЗАФІКСУВАТИ або тапни по центру диска."
        case .es: return "Cuando sientas el clic profundo y pesado del mecanismo, pulsa FIJAR NÚMERO o toca el centro."
        case .de: return "Spürst du das tiefe mechanische Einrasten, tippe auf EINRASTEN oder direkt in die Mitte."
        case .fr: return "Dès le déclic profond et lourd du mécanisme, touchez VERROUILLER ou tapez au centre."
        case .ja: return "深く重い手応えを感じたら「ロックする」か中央をタップして確定します。"
        case .zh: return "感受到沉重的机械落锁感时，点击「锁定数字」或轻点转盘中心即可锁定。"
        }
    }

    // MARK: - Trophy Showcase, Star-Unlocked Dial Styles & Game Center

    var showcaseTabTrophies: String {
        switch lang {
        case .en: return "TROPHIES"
        case .ru: return "ТРОФЕИ"
        case .uk: return "ТРОФЕЇ"
        case .es: return "TROFEOS"
        case .de: return "TROPHÄEN"
        case .fr: return "TROPHÉES"
        case .ja: return "トロフィー"
        case .zh: return "奖杯"
        }
    }

    var showcaseTabDials: String {
        switch lang {
        case .en: return "DIAL STYLES"
        case .ru: return "СТИЛИ ДИСКА"
        case .uk: return "СТИЛІ ДИСКА"
        case .es: return "ESTILOS"
        case .de: return "DIAL-STILE"
        case .fr: return "STYLES"
        case .ja: return "ダイヤル"
        case .zh: return "转盘样式"
        }
    }

    var regularTreasuresHeader: String {
        switch lang {
        case .en: return "VAULT LOOT"
        case .ru: return "ОБЫЧНАЯ ДОБЫЧА"
        case .uk: return "ЗВИЧАЙНА ЗДОБИЧ"
        case .es: return "BOTÍN COMÚN"
        case .de: return "TRESOR-BEUTE"
        case .fr: return "BUTIN COURANT"
        case .ja: return "通常トレジャー"
        case .zh: return "常规宝藏"
        }
    }

    var rareBossRelicsHeader: String {
        switch lang {
        case .en: return "BOSS RELICS"
        case .ru: return "РЕДКИЕ БОСС-РЕЛИКВИИ"
        case .uk: return "РІДКІСНІ БОС-РЕЛІКВІЇ"
        case .es: return "RELIQUIAS DE JEFE"
        case .de: return "BOSS-RELIKTE"
        case .fr: return "RELIQUES DE BOSS"
        case .ja: return "ボス限定レリック"
        case .zh: return "首领稀有遗物"
        }
    }

    func lockedLootHint(for item: LootItem) -> String {
        if let bossLv = item.bossLevel {
            switch lang {
            case .en: return "Crack Boss Level \(bossLv) to unlock this 3D relic"
            case .ru: return "Пройди босс-уровень \(bossLv), чтобы открыть реликвию"
            case .uk: return "Пройди бос-рівень \(bossLv), щоб відкрити реліквію"
            case .es: return "Supera el nivel jefe \(bossLv) para desbloquear"
            case .de: return "Schaffe Boss-Level \(bossLv) zum Freischalten"
            case .fr: return "Battez le niveau boss \(bossLv) pour débloquer"
            case .ja: return "ボスレベル\(bossLv)クリアで解放"
            case .zh: return "通关第 \(bossLv) 关首领解锁"
            }
        }
        switch lang {
        case .en: return "Crack campaign vaults to collect this 3D loot"
        case .ru: return "Взламывай сейфы кампании, чтобы открыть эту добычу"
        case .uk: return "Зламуй сейфи кампанії, щоб відкрити цю здобич"
        case .es: return "Abre bóvedas de campaña para conseguirlo"
        case .de: return "Knacke Kampagnen-Tresore zum Freischalten"
        case .fr: return "Ouvrez des coffres de campagne pour l'obtenir"
        case .ja: return "キャンペーンの金庫を解錠して収集しよう"
        case .zh: return "破解战役保险箱即可收集此宝藏"
        }
    }

    func dialStyleName(_ style: DialStyle) -> String {
        switch (lang, style) {
        case (.en, .classic): return "Classic Steel"
        case (.en, .brass): return "24K Brass"
        case (.en, .cyberNeon): return "Cyber Neon"
        case (.en, .obsidianRuby): return "Obsidian Ruby"
        case (.en, .royalEmerald): return "Royal Emerald"

        case (.ru, .classic): return "Классика"
        case (.ru, .brass): return "Латунь 24K"
        case (.ru, .cyberNeon): return "Кибер-неон"
        case (.ru, .obsidianRuby): return "Обсидиан-рубин"
        case (.ru, .royalEmerald): return "Королевский изумруд"

        case (.uk, .classic): return "Класика"
        case (.uk, .brass): return "Латунь 24K"
        case (.uk, .cyberNeon): return "Кібер-неон"
        case (.uk, .obsidianRuby): return "Обсидіан-рубін"
        case (.uk, .royalEmerald): return "Королівський смарагд"

        case (.es, .classic): return "Acero Clásico"
        case (.es, .brass): return "Latón 24K"
        case (.es, .cyberNeon): return "Neón Cibernético"
        case (.es, .obsidianRuby): return "Rubí Obsidiana"
        case (.es, .royalEmerald): return "Esmeralda Real"

        case (.de, .classic): return "Klassik-Stahl"
        case (.de, .brass): return "24K Messing"
        case (.de, .cyberNeon): return "Cyber-Neon"
        case (.de, .obsidianRuby): return "Obsidian-Rubin"
        case (.de, .royalEmerald): return "Königssmaragd"

        case (.fr, .classic): return "Acier Classique"
        case (.fr, .brass): return "Laiton 24K"
        case (.fr, .cyberNeon): return "Néon Cyber"
        case (.fr, .obsidianRuby): return "Rubis Obsidienne"
        case (.fr, .royalEmerald): return "Émeraude Royale"

        case (.ja, .classic): return "クラシックスチール"
        case (.ja, .brass): return "24Kブラス"
        case (.ja, .cyberNeon): return "サイバーネオン"
        case (.ja, .obsidianRuby): return "オブシディアンルビー"
        case (.ja, .royalEmerald): return "ロイヤルエメラルド"

        case (.zh, .classic): return "经典精钢"
        case (.zh, .brass): return "24K黄铜"
        case (.zh, .cyberNeon): return "赛博霓虹"
        case (.zh, .obsidianRuby): return "黑曜红宝石"
        case (.zh, .royalEmerald): return "皇家祖母绿"
        }
    }

    var dialEquippedLabel: String {
        switch lang {
        case .en: return "EQUIPPED"
        case .ru: return "АКТИВЕН"
        case .uk: return "АКТИВНИЙ"
        case .es: return "ACTIVO"
        case .de: return "AKTIV"
        case .fr: return "ACTIF"
        case .ja: return "装着中"
        case .zh: return "已装备"
        }
    }

    func unlockAtStarsLabel(_ stars: Int) -> String {
        switch lang {
        case .en: return "Earn \(stars) ★ to equip (3D preview active)"
        case .ru: return "Набери \(stars) ★ для разблокировки (превью в 3D)"
        case .uk: return "Набери \(stars) ★ для розблокування (прев'ю в 3D)"
        case .es: return "Consigue \(stars) ★ para equipar (vista 3D)"
        case .de: return "Sammle \(stars) ★ zum Ausrüsten (3D-Vorschau)"
        case .fr: return "Obtenez \(stars) ★ pour équiper (aperçu 3D)"
        case .ja: return "\(stars) ★ で装備解放（3Dプレビュー中）"
        case .zh: return "集齐 \(stars) ★ 解锁装备（正在 3D 预览）"
        }
    }

    var gameCenterButtonLabel: String {
        switch lang {
        case .en: return "GAME CENTER"
        case .ru: return "GAME CENTER"
        case .uk: return "GAME CENTER"
        case .es: return "GAME CENTER"
        case .de: return "GAME CENTER"
        case .fr: return "GAME CENTER"
        case .ja: return "GAME CENTER"
        case .zh: return "GAME CENTER"
        }
    }
}
