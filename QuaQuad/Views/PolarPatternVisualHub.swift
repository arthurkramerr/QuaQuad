import SwiftUI

/// Hub visual interativo para seleção e visualização dos padrões polares do QuadCast 2.
struct PolarPatternVisualHub: View {
    let selectedPattern: PolarPattern
    let isMuted: Bool
    let accentColor: Color
    let model: QuadCastModel
    let onSelect: (PolarPattern) -> Void
    @Bindable private var l10n = L10n.shared

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            // Painel principal: diagrama polar ampliado + descrição
            HStack(spacing: 16) {
                PolarDiagramCanvas(
                    pattern: selectedPattern,
                    accentColor: isMuted ? .gray : accentColor,
                    showLabels: true,
                    isActive: true
                )
                .frame(width: 156, height: 156)
                .background(
                    RoundedRectangle(cornerRadius: 12)
                        .fill(Color.black.opacity(0.22))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .strokeBorder(accentColor.opacity(0.35), lineWidth: 1)
                )

                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 6) {
                        Image(systemName: selectedPattern.symbolName)
                            .foregroundStyle(isMuted ? Color.secondary : accentColor)
                        Text(selectedPattern.displayName)
                            .font(.title3.weight(.semibold))
                    }

                    Text(selectedPattern.shortRole)
                        .font(.caption.weight(.medium))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(accentColor.opacity(0.16), in: Capsule())
                        .foregroundStyle(accentColor)

                    Text(selectedPattern.description)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)

                    Spacer(minLength: 0)

                    HStack(spacing: 6) {
                        Circle()
                            .fill(isMuted ? Color.red : Color.green)
                            .frame(width: 7, height: 7)
                        if model.supportsSoftwarePolarPattern {
                            let hw = selectedPattern.hardwareCode(for: model)
                            Text(isMuted
                                 ? l10n.t("Microfone mutado", en: "Microphone muted", es: "Micrófono silenciado")
                                 : String(format: l10n.t("Captação ativa • Código HW 0x%02X", en: "Active pickup • HW Code 0x%02X", es: "Captación activa • Código HW 0x%02X"), hw))
                                .font(.caption2.monospaced())
                                .foregroundStyle(.secondary)
                        } else {
                            Text(l10n.t(
                                "Seletor físico traseiro (\(model.generationLabel)) • Guia visual",
                                en: "Rear physical dial (\(model.generationLabel)) • Visual guide",
                                es: "Selector físico trasero (\(model.generationLabel)) • Guía visual"
                            ))
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }

            // Grade 2x2 de cards clicáveis com mini-diagramas
            LazyVGrid(
                columns: [
                    GridItem(.flexible(), spacing: 10),
                    GridItem(.flexible(), spacing: 10)
                ],
                spacing: 10
            ) {
                ForEach(PolarPattern.allCases) { pattern in
                    PolarPatternCard(
                        pattern: pattern,
                        isSelected: pattern == selectedPattern,
                        accentColor: accentColor
                    ) {
                        withAnimation(.spring(response: 0.28, dampingFraction: 0.8)) {
                            onSelect(pattern)
                        }
                    }
                }
            }
        }
    }
}

private struct PolarPatternCard: View {
    let pattern: PolarPattern
    let isSelected: Bool
    let accentColor: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                PolarDiagramCanvas(
                    pattern: pattern,
                    accentColor: isSelected ? accentColor : .secondary,
                    showLabels: false,
                    isActive: isSelected
                )
                .frame(width: 52, height: 52)

                VStack(alignment: .leading, spacing: 3) {
                    Text(pattern.displayName)
                        .font(.subheadline.weight(isSelected ? .semibold : .medium))
                        .foregroundStyle(.primary)
                    Text(pattern.shortRole)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                }

                Spacer(minLength: 0)

                if isSelected {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(accentColor)
                        .font(.system(size: 16))
                }
            }
            .padding(10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 10)
                    .fill(isSelected ? accentColor.opacity(0.14) : Color.secondary.opacity(0.08))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 10)
                    .strokeBorder(
                        isSelected ? accentColor.opacity(0.85) : Color.secondary.opacity(0.22),
                        lineWidth: isSelected ? 1.5 : 1
                    )
            )
        }
        .buttonStyle(.plain)
    }
}

/// Desenha a curva de sensibilidade polar real (Cardioide, Omnidirecional, Estéreo, Bidirecional).
struct PolarDiagramCanvas: View {
    let pattern: PolarPattern
    let accentColor: Color
    let showLabels: Bool
    let isActive: Bool

    var body: some View {
        Canvas { context, size in
            let center = CGPoint(x: size.width / 2, y: size.height / 2)
            let maxR = min(size.width, size.height) * (showLabels ? 0.36 : 0.42)

            // Anéis concêntricos da grade polar
            for fraction in [0.35, 0.68, 1.0] {
                let r = maxR * fraction
                let rect = CGRect(x: center.x - r, y: center.y - r, width: r * 2, height: r * 2)
                context.stroke(
                    Path(ellipseIn: rect),
                    with: .color(Color.secondary.opacity(showLabels ? 0.26 : 0.2)),
                    lineWidth: 0.75
                )
            }

            // Eixos cruzados
            var axes = Path()
            axes.move(to: CGPoint(x: center.x - maxR, y: center.y))
            axes.addLine(to: CGPoint(x: center.x + maxR, y: center.y))
            axes.move(to: CGPoint(x: center.x, y: center.y - maxR))
            axes.addLine(to: CGPoint(x: center.x, y: center.y + maxR))
            context.stroke(axes, with: .color(Color.secondary.opacity(0.2)), lineWidth: 0.6)

            // Curva de captação
            switch pattern {
            case .cardioid:
                let path = polarCurvePath(center: center, maxR: maxR) { theta in
                    // Cardioide voltada para frente (topo, theta = 0)
                    0.5 * (1.0 + cos(theta))
                }
                drawLobe(path: path, in: &context, color: accentColor)

            case .omnidirectional:
                let r = maxR * 0.84
                let rect = CGRect(x: center.x - r, y: center.y - r, width: r * 2, height: r * 2)
                drawLobe(path: Path(ellipseIn: rect), in: &context, color: accentColor)

            case .bidirectional:
                let path = polarCurvePath(center: center, maxR: maxR) { theta in
                    abs(cos(theta))
                }
                drawLobe(path: path, in: &context, color: accentColor)

            case .stereo:
                // Canal esquerdo (-90°) e direito (+90°)
                let leftPath = polarCurvePath(center: center, maxR: maxR) { theta in
                    let shifted = theta + .pi / 2
                    return max(0, pow(max(0, cos(shifted)), 1.3))
                }
                let rightPath = polarCurvePath(center: center, maxR: maxR) { theta in
                    let shifted = theta - .pi / 2
                    return max(0, pow(max(0, cos(shifted)), 1.3))
                }
                drawLobe(path: leftPath, in: &context, color: accentColor)
                drawLobe(path: rightPath, in: &context, color: accentColor.opacity(0.85))
            }

            // Cápsula central do microfone
            let dotR: CGFloat = showLabels ? 3.5 : 2.2
            let dotRect = CGRect(x: center.x - dotR, y: center.y - dotR, width: dotR * 2, height: dotR * 2)
            context.fill(Path(ellipseIn: dotRect), with: .color(.white))

            // Rótulos direcionais no diagrama grande
            if showLabels {
                let labelColor = Color.secondary.opacity(0.85)
                let font = Font.system(size: 8.5, weight: .semibold, design: .monospaced)
                let front = L10n.shared.t("FRENTE", en: "FRONT", es: "FRENTE")
                let back = L10n.shared.t("TRÁS", en: "BACK", es: "ATRÁS")
                let left = L10n.shared.t("E", en: "L", es: "I")
                let right = L10n.shared.t("D", en: "R", es: "D")
                context.draw(Text(front).font(font).foregroundStyle(labelColor), at: CGPoint(x: center.x, y: 11))
                context.draw(Text(back).font(font).foregroundStyle(labelColor), at: CGPoint(x: center.x, y: size.height - 11))
                context.draw(Text(left).font(font).foregroundStyle(labelColor), at: CGPoint(x: 11, y: center.y))
                context.draw(Text(right).font(font).foregroundStyle(labelColor), at: CGPoint(x: size.width - 11, y: center.y))
            }
        }
    }

    private func polarCurvePath(center: CGPoint, maxR: CGFloat, radiusForAngle: (Double) -> Double) -> Path {
        var path = Path()
        let steps = 120
        for i in 0...steps {
            let theta = (Double(i) / Double(steps)) * 2.0 * .pi
            let r = CGFloat(radiusForAngle(theta)) * maxR
            // theta = 0 aponta para o topo (frente do microfone)
            let x = center.x + r * CGFloat(sin(theta))
            let y = center.y - r * CGFloat(cos(theta))
            if i == 0 {
                path.move(to: CGPoint(x: x, y: y))
            } else {
                path.addLine(to: CGPoint(x: x, y: y))
            }
        }
        path.closeSubpath()
        return path
    }

    private func drawLobe(path: Path, in context: inout GraphicsContext, color: Color) {
        context.fill(path, with: .color(color.opacity(isActive ? 0.30 : 0.14)))
        context.stroke(path, with: .color(color.opacity(isActive ? 0.95 : 0.55)), lineWidth: isActive ? 2.0 : 1.2)
    }
}
