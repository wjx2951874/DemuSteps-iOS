import SwiftUI

/// 复刻安卓端 DemuIcons 的三个自绘图标（跑步 / 积分 / 空心对勾）。

struct RunGlyph: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        // 头部
        p.move(to: CGPoint(x: 13.49, y: 5.48))
        p.addCurve(to: CGPoint(x: 15.49, y: 3.48),
                   control1: CGPoint(x: 14.59, y: 5.48),
                   control2: CGPoint(x: 15.49, y: 4.58))
        p.addCurve(to: CGPoint(x: 13.49, y: 1.48),
                   control1: CGPoint(x: 15.49, y: 2.38),
                   control2: CGPoint(x: 14.59, y: 1.48))
        p.addCurve(to: CGPoint(x: 11.49, y: 3.48),
                   control1: CGPoint(x: 12.39, y: 1.48),
                   control2: CGPoint(x: 11.49, y: 2.38))
        p.addCurve(to: CGPoint(x: 13.49, y: 5.48),
                   control1: CGPoint(x: 11.49, y: 4.58),
                   control2: CGPoint(x: 12.39, y: 5.48))
        p.closeSubpath()
        // 身体
        p.move(to: CGPoint(x: 9.89, y: 19.38))
        p.addLine(to: CGPoint(x: 10.89, y: 14.98))
        p.addLine(to: CGPoint(x: 12.99, y: 16.98))
        p.addLine(to: CGPoint(x: 12.99, y: 22.98))
        p.addLine(to: CGPoint(x: 14.99, y: 22.98))
        p.addLine(to: CGPoint(x: 14.99, y: 15.48))
        p.addLine(to: CGPoint(x: 12.89, y: 13.48))
        p.addLine(to: CGPoint(x: 13.49, y: 10.48))
        p.addCurve(to: CGPoint(x: 18.99, y: 12.98),
                   control1: CGPoint(x: 14.79, y: 11.98),
                   control2: CGPoint(x: 16.79, y: 12.98))
        p.addLine(to: CGPoint(x: 18.99, y: 10.98))
        p.addCurve(to: CGPoint(x: 14.69, y: 8.58),
                   control1: CGPoint(x: 17.09, y: 10.98),
                   control2: CGPoint(x: 15.49, y: 9.98))
        p.addLine(to: CGPoint(x: 13.69, y: 6.98))
        p.addCurve(to: CGPoint(x: 11.99, y: 5.98),
                   control1: CGPoint(x: 13.29, y: 6.38),
                   control2: CGPoint(x: 12.69, y: 5.98))
        p.addCurve(to: CGPoint(x: 11.19, y: 6.08),
                   control1: CGPoint(x: 11.69, y: 5.98),
                   control2: CGPoint(x: 11.49, y: 6.08))
        p.addLine(to: CGPoint(x: 5.99, y: 8.28))
        p.addLine(to: CGPoint(x: 5.99, y: 12.98))
        p.addLine(to: CGPoint(x: 7.99, y: 12.98))
        p.addLine(to: CGPoint(x: 7.99, y: 9.58))
        p.addLine(to: CGPoint(x: 9.79, y: 8.88))
        p.addLine(to: CGPoint(x: 8.19, y: 16.98))
        p.addLine(to: CGPoint(x: 3.29, y: 15.98))
        p.addLine(to: CGPoint(x: 2.89, y: 17.98))
        p.addLine(to: CGPoint(x: 9.89, y: 19.38))
        p.closeSubpath()

        let scale = min(rect.width, rect.height) / 24.0
        return p.applying(CGAffineTransform(scaleX: scale, y: scale)
            .concatenating(CGAffineTransform(translationX: rect.minX, y: rect.minY)))
    }
}

struct RunIcon: View {
    var body: some View {
        RunGlyph()
            .fill(Color.primary)
            .frame(width: 24, height: 24)
    }
}

/// 积分：外圈 + S 形符号 + 竖线
struct PaidIcon: View {
    var color: Color = .primary

    var body: some View {
        ZStack {
            Circle()
                .stroke(color, lineWidth: 1.6)
            Circle()
                .stroke(color, lineWidth: 1.6)
                .opacity(0)
            Path { p in
                p.move(to: CGPoint(x: 14.6, y: 8.4))
                p.addLine(to: CGPoint(x: 11.0, y: 8.4))
                p.addLine(to: CGPoint(x: 9.6, y: 11.4))
                p.addLine(to: CGPoint(x: 14.2, y: 12.6))
                p.addLine(to: CGPoint(x: 12.6, y: 15.8))
                p.addLine(to: CGPoint(x: 9.4, y: 15.8))
            }
            .stroke(color, style: StrokeStyle(lineWidth: 1.8, lineCap: .round))
            .scaleEffect(1)
            Path { p in
                p.move(to: CGPoint(x: 12.6, y: 6.2))
                p.addLine(to: CGPoint(x: 12.6, y: 17.8))
            }
            .stroke(color, style: StrokeStyle(lineWidth: 1.8, lineCap: .round))
        }
        .frame(width: 24, height: 24)
        .padding(2)
    }
}

/// 空心对勾
struct OkCircleIcon: View {
    var color: Color = Theme.success

    var body: some View {
        ZStack {
            Circle().stroke(color, lineWidth: 1.6)
            Path { p in
                p.move(to: CGPoint(x: 7.6, y: 12.4))
                p.addLine(to: CGPoint(x: 10.8, y: 15.6))
                p.addLine(to: CGPoint(x: 16.6, y: 8.8))
            }
            .stroke(color, style: StrokeStyle(lineWidth: 2.0, lineCap: .round))
            .scaleEffect(0.92)
        }
        .frame(width: 26, height: 26)
    }
}

// MARK: - Tab 栏位图（复用安卓同款路径）

#if canImport(UIKit)
import UIKit

enum GlyphImage {
    /// 把 RunGlyph 渲染成 25pt 的模板 UIImage，供 TabView 底栏使用。
    static func run(_ size: CGFloat = 25) -> UIImage {
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: size, height: size))
        let image = renderer.image { context in
            UIColor.label.setFill()
            let path = RunGlyph().path(in: CGRect(x: 1, y: 1, width: size - 2, height: size - 2))
            context.cgContext.addPath(path.cgPath)
            context.cgContext.fillPath()
        }
        return image.withRenderingMode(.alwaysTemplate)
    }
}
#endif

extension Bundle {
    var appVersion: String {
        let version = infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0"
        let build = infoDictionary?["CFBundleVersion"] as? String ?? "1"
        return "\(version) (\(build))"
    }
}
