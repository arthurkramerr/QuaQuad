import SwiftUI

@main
struct QuaQuadApp: App {
    @State private var hidManager = QuadCastHIDManager()
    @State private var audioMonitor = CoreAudioMonitor()
    @State private var lightingController = QuadCastLightingController()

    var body: some Scene {
        Window("QuaQuad", id: "main") {
            ContentView(hid: hidManager, audio: audioMonitor, lighting: lightingController)
                .onAppear {
                    AppThemeManager.shared.applyCurrentAppearance()
                }
        }
        .defaultSize(width: 620, height: 680)

        Settings {
            VStack(spacing: 14) {
                ThemeSettingsView()
                LanguageSettingsView()
            }
            .frame(width: 440)
            .padding()
            .onAppear {
                AppThemeManager.shared.applyCurrentAppearance()
            }
        }

        MenuBarExtra {
            MenuBarView(hid: hidManager, lighting: lightingController)
        } label: {
            if !hidManager.isConnected {
                Image(systemName: "mic.badge.xmark")
            } else if hidManager.isMuted {
                Image(systemName: "mic.slash.fill")
            } else {
                Image(systemName: "mic.fill")
            }
        }
        .menuBarExtraStyle(.window)
    }
}

struct ThemeSettingsView: View {
    @Bindable private var themeManager = AppThemeManager.shared
    @Bindable private var l10n = L10n.shared

    var body: some View {
        GroupBox(l10n.t("Aparência e Tema", en: "Appearance & Theme", es: "Apariencia y Tema")) {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 10) {
                    ForEach(AppTheme.allCases) { theme in
                        let isSelected = themeManager.selectedTheme == theme
                        Button {
                            themeManager.selectedTheme = theme
                        } label: {
                            VStack(spacing: 6) {
                                Image(systemName: theme.symbolName)
                                    .font(.system(size: 16))
                                Text(theme.displayName)
                                    .font(.caption.weight(isSelected ? .semibold : .medium))
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.85)
                            }
                            .foregroundStyle(isSelected ? Color.accentColor : Color.primary)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                            .padding(.horizontal, 6)
                            .background(
                                RoundedRectangle(cornerRadius: 9)
                                    .fill(isSelected ? Color.accentColor.opacity(0.18) : Color.secondary.opacity(0.08))
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 9)
                                    .strokeBorder(
                                        isSelected ? Color.accentColor : Color.secondary.opacity(0.22),
                                        lineWidth: isSelected ? 1.5 : 1
                                    )
                            )
                            .contentShape(RoundedRectangle(cornerRadius: 9))
                        }
                        .buttonStyle(.plain)
                    }
                }

                Text(l10n.t(
                    "O tema altera a interface do QuaQuad imediatamente. O fundo do ícone do app acompanha automaticamente o tema do macOS (Claro/Escuro).",
                    en: "Theme changes the QuaQuad interface immediately. The app icon background automatically adapts to macOS Light/Dark mode.",
                    es: "El tema cambia la interfaz de QuaQuad al instante. El fondo del icono se adapta automáticamente al modo Claro/Oscuro de macOS."
                ))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(8)
        }
    }
}

struct LanguageSettingsView: View {
    @Bindable private var l10n = L10n.shared

    var body: some View {
        GroupBox(l10n.t("Idioma", en: "Language", es: "Idioma")) {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 10) {
                    ForEach(AppLanguage.allCases) { lang in
                        let isSelected = l10n.language == lang
                        Button {
                            l10n.language = lang
                        } label: {
                            VStack(spacing: 4) {
                                Text(lang.badge)
                                    .font(.caption2.monospaced().weight(.bold))
                                    .foregroundStyle(isSelected ? Color.accentColor : .secondary)
                                Text(lang.displayName)
                                    .font(.caption.weight(isSelected ? .semibold : .medium))
                                    .lineLimit(1)
                            }
                            .foregroundStyle(isSelected ? Color.accentColor : Color.primary)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 9)
                            .padding(.horizontal, 6)
                            .background(
                                RoundedRectangle(cornerRadius: 9)
                                    .fill(isSelected ? Color.accentColor.opacity(0.18) : Color.secondary.opacity(0.08))
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 9)
                                    .strokeBorder(
                                        isSelected ? Color.accentColor : Color.secondary.opacity(0.22),
                                        lineWidth: isSelected ? 1.5 : 1
                                    )
                            )
                            .contentShape(RoundedRectangle(cornerRadius: 9))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(8)
        }
    }
}
