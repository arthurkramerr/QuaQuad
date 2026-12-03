import Foundation
import Observation

/// Idiomas suportados nativamente dentro do QuaQuad (troca instantânea sem reiniciar).
enum AppLanguage: String, CaseIterable, Identifiable {
    case portuguese = "pt"
    case english = "en"
    case spanish = "es"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .portuguese: return "Português"
        case .english: return "English"
        case .spanish: return "Español"
        }
    }

    var badge: String {
        switch self {
        case .portuguese: return "PT-BR"
        case .english: return "EN"
        case .spanish: return "ES"
        }
    }
}

/// Gerenciador global de idioma (@Observable) persistido em UserDefaults.
@MainActor
@Observable
final class L10n {
    static let shared = L10n()
    private static let defaultsKey = "appLanguage"

    var language: AppLanguage {
        didSet {
            UserDefaults.standard.set(language.rawValue, forKey: Self.defaultsKey)
        }
    }

    private init() {
        if let saved = UserDefaults.standard.string(forKey: Self.defaultsKey),
           let parsed = AppLanguage(rawValue: saved) {
            self.language = parsed
        } else {
            let preferred = Locale.preferredLanguages.first?.lowercased() ?? "pt"
            if preferred.hasPrefix("en") {
                self.language = .english
            } else if preferred.hasPrefix("es") {
                self.language = .spanish
            } else {
                self.language = .portuguese
            }
        }
    }

    func t(_ pt: String, en: String, es: String) -> String {
        switch language {
        case .portuguese: return pt
        case .english: return en
        case .spanish: return es
        }
    }
}
