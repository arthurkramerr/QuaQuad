import SwiftUI

/// Aba de Iluminação com Hub Visual em tempo real do microfone, detecção de LED monocromático vs RGB,
/// controle de intensidade, modos e seletor de cores (habilitado automaticamente apenas em modelos RGB).
struct LightingControlView: View {
    @Bindable var lighting: QuadCastLightingController
    let isMuted: Bool
    @Bindable private var l10n = L10n.shared

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                capabilityBanner
                visualMicrophoneHub
                if lighting.capability.supportsUSBControl {
                    intensityAndPowerSection
                    modeSection
                    colorSection
                } else {
                    hardwareFixedInfoSection
                }
            }
            .padding(.bottom, 8)
        }
    }

    // MARK: - Capability Detection Banner

    private var capabilityBanner: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(lighting.capability.supportsCustomColors
                          ? AnyShapeStyle(AngularGradient(colors: [.red, .yellow, .green, .cyan, .blue, .purple, .red], center: .center))
                          : AnyShapeStyle(RGBColor.hyperXRed.swiftUIColor))
                    .frame(width: 34, height: 34)
                Image(systemName: lighting.capability.supportsCustomColors ? "sparkles" : "lightbulb.led.fill")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.white)
            }

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(lighting.capability.badgeTitle)
                        .font(.subheadline.weight(.semibold))
                    if !lighting.capability.supportsUSBControl {
                        Text(l10n.t("Hardware Fixo", en: "Fixed Hardware", es: "Hardware Fijo"))
                            .font(.caption2.weight(.semibold))
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.secondary.opacity(0.2), in: Capsule())
                            .foregroundStyle(.secondary)
                    } else if lighting.isControllerConnected {
                        Text(l10n.t("Conectado", en: "Connected", es: "Conectado"))
                            .font(.caption2.weight(.semibold))
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.green.opacity(0.18), in: Capsule())
                            .foregroundStyle(.green)
                    } else {
                        Text(l10n.t("Sem controlador USB", en: "No USB controller", es: "Sin controlador USB"))
                            .font(.caption2.weight(.semibold))
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.orange.opacity(0.18), in: Capsule())
                            .foregroundStyle(.orange)
                    }
                }

                Text(lighting.capability.detailDescription)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 0)
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color.secondary.opacity(0.08))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .strokeBorder(
                    lighting.capability.supportsCustomColors
                    ? Color.accentColor.opacity(0.35)
                    : RGBColor.hyperXRed.swiftUIColor.opacity(0.4),
                    lineWidth: 1
                )
        )
    }

    // MARK: - Visual Microphone Hub

    private var visualMicrophoneHub: some View {
        GroupBox(l10n.t("Hub Visual de Iluminação", en: "Lighting Visual Hub", es: "Hub Visual de Iluminación")) {
            HStack(spacing: 20) {
                QuadCastMicrophoneVisual(
                    color: lighting.effectiveColor.swiftUIColor,
                    brightness: lighting.brightness,
                    isLightEnabled: lighting.isLightEnabled,
                    isMuted: isMuted,
                    mode: lighting.mode,
                    speed: lighting.effectSpeed
                )
                .frame(width: 150, height: 210)
                .background(
                    RoundedRectangle(cornerRadius: 14)
                        .fill(Color.black.opacity(0.28))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 14)
                        .strokeBorder(Color.secondary.opacity(0.22), lineWidth: 1)
                )

                VStack(alignment: .leading, spacing: 10) {
                    Text(l10n.t("Pré-visualização ao Vivo", en: "Live Preview", es: "Vista Previa en Vivo"))
                        .font(.headline)

                    statusRow(
                        label: l10n.t("Estado do LED", en: "LED State", es: "Estado del LED"),
                        value: isMuted
                            ? l10n.t("Apagado (Mic Mutado)", en: "Off (Mic Muted)", es: "Apagado (Mic Silenciado)")
                            : (lighting.isLightEnabled && lighting.mode != .off
                               ? l10n.t("Ligado", en: "On", es: "Encendido")
                               : l10n.t("Desligado", en: "Off", es: "Apagado")),
                        tint: isMuted ? .orange : (lighting.isLightEnabled && lighting.mode != .off ? .green : .secondary)
                    )

                    statusRow(
                        label: l10n.t("Intensidade", en: "Intensity", es: "Intensidad"),
                        value: "\(lighting.brightness)%",
                        tint: lighting.effectiveColor.swiftUIColor
                    )

                    statusRow(
                        label: l10n.t("Modo Ativo", en: "Active Mode", es: "Modo Activo"),
                        value: lighting.mode.displayName,
                        tint: .primary
                    )

                    statusRow(
                        label: l10n.t("Cor", en: "Color", es: "Color"),
                        value: lighting.capability.supportsCustomColors
                            ? lighting.effectiveColor.hexString
                            : l10n.t(
                                "Vermelho Fixo (\(RGBColor.hyperXRed.hexString))",
                                en: "Fixed Red (\(RGBColor.hyperXRed.hexString))",
                                es: "Rojo Fijo (\(RGBColor.hyperXRed.hexString))"
                            ),
                        tint: lighting.effectiveColor.swiftUIColor
                    )

                    Divider()

                    HStack(spacing: 6) {
                        Image(systemName: "cable.connector")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                        Text(lighting.transportDescription)
                            .font(.caption2.monospaced())
                            .foregroundStyle(.secondary)
                    }

                    if let status = lighting.lastStatusMessage {
                        Text(status)
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                            .lineLimit(2)
                    }

                    Spacer(minLength: 0)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(8)
        }
    }

    private func statusRow(label: String, value: String, tint: Color) -> some View {
        HStack {
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
            Spacer()
            Text(value)
                .font(.caption.weight(.semibold).monospacedDigit())
                .foregroundStyle(tint)
        }
    }

    // MARK: - Power & Intensity

    private var intensityAndPowerSection: some View {
        GroupBox(l10n.t("Intensidade e Controle", en: "Intensity & Power", es: "Intensidad y Control")) {
            VStack(alignment: .leading, spacing: 14) {
                Toggle(isOn: Binding(
                    get: { lighting.isLightEnabled },
                    set: { lighting.setLightEnabled($0) }
                )) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(l10n.t("Iluminação LED", en: "LED Lighting", es: "Iluminación LED"))
                            .font(.subheadline.weight(.medium))
                        Text(l10n.t(
                            "Liga ou desliga completamente a iluminação da grade do microfone.",
                            en: "Turns the microphone grille illumination completely on or off.",
                            es: "Enciende o apaga completamente la iluminación de la rejilla del micrófono."
                        ))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .toggleStyle(.switch)

                Divider()

                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text(l10n.t("Intensidade (Brilho)", en: "Brightness Intensity", es: "Intensidad (Brillo)"))
                            .font(.subheadline.weight(.medium))
                        Spacer()
                        Text("\(lighting.brightness)%")
                            .font(.subheadline.monospacedDigit().weight(.semibold))
                            .foregroundStyle(lighting.effectiveColor.swiftUIColor)
                    }

                    Slider(
                        value: Binding(
                            get: { Double(lighting.brightness) },
                            set: { lighting.setBrightness(Int($0.rounded())) }
                        ),
                        in: 0...100,
                        step: 1
                    )
                    .tint(lighting.effectiveColor.swiftUIColor)

                    HStack(spacing: 8) {
                        ForEach([0, 25, 50, 75, 100], id: \.self) { preset in
                            Button("\(preset)%") {
                                lighting.setBrightness(preset, immediate: true)
                            }
                            .buttonStyle(.bordered)
                            .controlSize(.small)
                        }
                        Spacer()
                    }
                }
            }
            .padding(8)
        }
    }

    // MARK: - Lighting Modes

    private var modeSection: some View {
        GroupBox(l10n.t("Modo de Iluminação", en: "Lighting Mode", es: "Modo de Iluminación")) {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 10) {
                    ForEach(lighting.availableModes) { mode in
                        let selected = lighting.mode == mode
                        Button {
                            withAnimation(.easeInOut(duration: 0.2)) {
                                lighting.setMode(mode)
                            }
                        } label: {
                            VStack(spacing: 6) {
                                Image(systemName: mode.symbolName)
                                    .font(.system(size: 16))
                                Text(mode.displayName)
                                    .font(.caption.weight(selected ? .semibold : .medium))
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                            .background(
                                RoundedRectangle(cornerRadius: 9)
                                    .fill(selected ? lighting.effectiveColor.swiftUIColor.opacity(0.18) : Color.secondary.opacity(0.08))
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 9)
                                    .strokeBorder(
                                        selected ? lighting.effectiveColor.swiftUIColor : Color.secondary.opacity(0.22),
                                        lineWidth: selected ? 1.5 : 1
                                    )
                            )
                            .contentShape(RoundedRectangle(cornerRadius: 9))
                        }
                        .buttonStyle(.plain)
                    }
                }

                if lighting.mode == .breathing || lighting.mode == .wave || lighting.mode == .colorCycle {
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text(l10n.t("Velocidade do Efeito", en: "Effect Speed", es: "Velocidad del Efecto"))
                                .font(.caption.weight(.medium))
                            Spacer()
                            Text("\(lighting.effectSpeed)%")
                                .font(.caption.monospacedDigit())
                                .foregroundStyle(.secondary)
                        }
                        Slider(
                            value: Binding(
                                get: { Double(lighting.effectSpeed) },
                                set: { lighting.setEffectSpeed(Int($0.rounded())) }
                            ),
                            in: 1...100,
                            step: 1
                        )
                        .tint(lighting.effectiveColor.swiftUIColor)
                    }
                }
            }
            .padding(8)
        }
    }

    // MARK: - Color Section (Monochrome Red Lock vs Full RGB Picker)

    private var colorSection: some View {
        GroupBox(l10n.t("Cor do LED", en: "LED Color", es: "Color del LED")) {
            VStack(alignment: .leading, spacing: 12) {
                if !lighting.capability.supportsCustomColors {
                    HStack(spacing: 12) {
                        Circle()
                            .fill(RGBColor.hyperXRed.swiftUIColor)
                            .frame(width: 28, height: 28)
                            .shadow(color: RGBColor.hyperXRed.swiftUIColor.opacity(0.6), radius: 6)

                        VStack(alignment: .leading, spacing: 2) {
                            HStack(spacing: 6) {
                                Text(l10n.t("Vermelho HyperX", en: "HyperX Red", es: "Rojo HyperX"))
                                    .font(.subheadline.weight(.semibold))
                                Image(systemName: "lock.fill")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Text(l10n.t(
                                "Hardware monocromático detectado (QuadCast 2). Outras cores estão bloqueadas pois o microfone possui apenas LEDs vermelhos.",
                                en: "Monochrome hardware detected (QuadCast 2). Other colors are locked because this microphone only has red LEDs.",
                                es: "Hardware monocromático detectado (QuadCast 2). Otros colores están bloqueados porque este micrófono solo tiene LEDs rojos."
                            ))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                } else {
                    HStack {
                        ColorPicker(
                            l10n.t("Cor Personalizada", en: "Custom Color", es: "Color Personalizado"),
                            selection: Binding(
                                get: { lighting.selectedColor.swiftUIColor },
                                set: { lighting.setColor(RGBColor(swiftUIColor: $0)) }
                            ),
                            supportsOpacity: false
                        )
                        Spacer()
                        Text(lighting.selectedColor.hexString)
                            .font(.caption.monospaced())
                            .foregroundStyle(.secondary)
                    }

                    LazyVGrid(
                        columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 9),
                        spacing: 8
                    ) {
                        ForEach(RGBColor.presets, id: \.name) { preset in
                            let isSelected = preset.color == lighting.selectedColor
                            Button {
                                lighting.setColor(preset.color)
                            } label: {
                                Circle()
                                    .fill(preset.color.swiftUIColor)
                                    .frame(width: 26, height: 26)
                                    .overlay(
                                        Circle()
                                            .strokeBorder(Color.white, lineWidth: isSelected ? 2.5 : 0.6)
                                    )
                                    .shadow(color: isSelected ? preset.color.swiftUIColor.opacity(0.7) : .clear, radius: 4)
                            }
                            .buttonStyle(.plain)
                            .help(preset.name)
                        }
                    }
                }
            }
            .padding(8)
        }
    }

    private var hardwareFixedInfoSection: some View {
        GroupBox(l10n.t("Iluminação por Hardware", en: "Hardware Lighting", es: "Iluminación por Hardware")) {
            HStack(spacing: 12) {
                Image(systemName: "info.circle.fill")
                    .font(.title3)
                    .foregroundStyle(RGBColor.hyperXRed.swiftUIColor)
                Text(l10n.t(
                    "O HyperX QuadCast (1ª Geração) não possui controlador USB para ajuste de brilho ou cor. O LED vermelho acende automaticamente quando o microfone está ativo e apaga ao mutar no sensor superior.",
                    en: "The HyperX QuadCast (1st Gen) has no USB controller for brightness or color. The red LED turns on automatically when active and off when muted via the top sensor.",
                    es: "El HyperX QuadCast (1.ª Gen) no tiene controlador USB para brillo o color. El LED rojo se enciende automáticamente cuando está activo y se apaga al silenciar en el sensor superior."
                ))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(8)
        }
    }
}

/// Representação visual estilizada do HyperX QuadCast 2 com brilho dinâmico da grade em tempo real.
struct QuadCastMicrophoneVisual: View {
    let color: Color
    let brightness: Int
    let isLightEnabled: Bool
    let isMuted: Bool
    let mode: LightingMode
    let speed: Int

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0, paused: !isAnimatedMode)) { timeline in
            let phase = animationPhase(for: timeline.date)
            let effectiveOpacity = computedGlowOpacity(phase: phase)
            let displayColor = computedColor(phase: phase)

            ZStack {
                // Halo ambiente atrás da cápsula
                if effectiveOpacity > 0.01 {
                    Ellipse()
                        .fill(displayColor.opacity(effectiveOpacity * 0.48))
                        .frame(width: 112, height: 148)
                        .blur(radius: 26)
                        .offset(y: -14)
                }

                VStack(spacing: 0) {
                    // Sensor superior Tap-to-Mute
                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: [Color(white: 0.25), Color(white: 0.12)],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                        .frame(width: 50, height: 11)
                        .overlay(
                            Image(systemName: isMuted ? "mic.slash.fill" : "mic.fill")
                                .font(.system(size: 7))
                                .foregroundStyle(isMuted ? Color.red : Color.white.opacity(0.55))
                        )
                        .zIndex(2)

                    // Corpo principal / grade iluminada
                    ZStack {
                        // Base escura interna
                        RoundedRectangle(cornerRadius: 24)
                            .fill(Color(white: 0.11))

                        // Brilho LED interno
                        RoundedRectangle(cornerRadius: 24)
                            .fill(
                                LinearGradient(
                                    colors: [
                                        displayColor.opacity(effectiveOpacity * 0.95),
                                        displayColor.opacity(effectiveOpacity * 0.72),
                                        displayColor.opacity(effectiveOpacity * 0.95)
                                    ],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )

                        // Malha estilizada da grade do QuadCast 2
                        Canvas { ctx, size in
                            let step: CGFloat = 7
                            var y: CGFloat = 6
                            var row = 0
                            while y < size.height - 4 {
                                var x: CGFloat = (row % 2 == 0) ? 5 : 8.5
                                while x < size.width - 4 {
                                    let rect = CGRect(x: x, y: y, width: 2.2, height: 2.2)
                                    ctx.fill(Path(ellipseIn: rect), with: .color(.black.opacity(0.52)))
                                    x += step
                                }
                                y += step * 0.85
                                row += 1
                            }
                        }
                        .clipShape(RoundedRectangle(cornerRadius: 24))

                        // Reflexo metálico lateral
                        RoundedRectangle(cornerRadius: 24)
                            .strokeBorder(
                                LinearGradient(
                                    colors: [Color.white.opacity(0.28), Color.black.opacity(0.5)],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                ),
                                lineWidth: 1.5
                            )
                    }
                    .frame(width: 60, height: 118)
                    .offset(y: -3)

                    // Knob inferior de ganho
                    RoundedRectangle(cornerRadius: 4)
                        .fill(
                            LinearGradient(
                                colors: [Color(white: 0.24), Color(white: 0.10)],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: 46, height: 20)
                        .offset(y: -4)

                    // Haste e base do suporte
                    Rectangle()
                        .fill(Color(white: 0.18))
                        .frame(width: 6, height: 16)
                        .offset(y: -4)

                    Capsule()
                        .fill(Color(white: 0.22))
                        .frame(width: 74, height: 8)
                        .offset(y: -4)
                }
            }
        }
    }

    private var isAnimatedMode: Bool {
        !isMuted && isLightEnabled && (mode == .breathing || mode == .wave || mode == .colorCycle)
    }

    private func animationPhase(for date: Date) -> Double {
        let freq = 0.25 + (Double(speed) / 100.0) * 1.15
        return date.timeIntervalSinceReferenceDate * freq
    }

    private func computedGlowOpacity(phase: Double) -> Double {
        guard !isMuted, isLightEnabled, mode != .off else { return 0.0 }
        let base = Double(brightness) / 100.0
        switch mode {
        case .solid, .colorCycle, .wave:
            return base
        case .breathing:
            let wave = 0.5 + 0.5 * sin(phase * 2.0 * .pi)
            return base * (0.18 + 0.82 * wave)
        case .off:
            return 0.0
        }
    }

    private func computedColor(phase: Double) -> Color {
        if mode == .colorCycle || mode == .wave {
            let hue = phase.truncatingRemainder(dividingBy: 1.0)
            return Color(hue: hue < 0 ? hue + 1 : hue, saturation: 0.9, brightness: 1.0)
        }
        return color
    }
}
