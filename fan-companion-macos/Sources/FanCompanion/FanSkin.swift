import AppKit
import SwiftUI

enum FanSkin: String, CaseIterable, Identifiable {
    case cream, silver, pixel, felt

    var id: Self { self }
    static let preferenceKey = "companion.skin"

    static func restored(from defaults: UserDefaults = .standard) -> Self {
        defaults.string(forKey: preferenceKey).flatMap(Self.init(rawValue:)) ?? .cream
    }

    var name: String {
        switch self {
        case .cream: "奶油风扇精灵"
        case .silver: "银蓝小机灵"
        case .pixel: "像素打工仔"
        case .felt: "羊毛毡小暖风"
        }
    }

    func asset(_ name: String) -> String {
        self == .cream ? name : "skins/\(rawValue)/\(name)"
    }

    var center: CGPoint {
        switch self {
        case .cream: CGPoint(x: 0.4944, y: 0.4681)
        case .felt: CGPoint(x: 0.4904, y: 0.4697)
        case .silver: CGPoint(x: 0.4928, y: 0.4872)
        case .pixel: CGPoint(x: 0.5163, y: 0.4414)
        }
    }
    var rotorSize: CGFloat {
        switch self {
        case .cream: 0.67
        case .silver: 0.72
        case .pixel: 0.535
        case .felt: 0.535
        }
    }
    var rotorAnchor: CGPoint {
        switch self {
        case .cream: CGPoint(x: 0.5008, y: 0.5183)
        case .silver: CGPoint(x: 0.496, y: 0.518)
        case .pixel: CGPoint(x: 0.4996, y: 0.5028)
        case .felt: CGPoint(x: 0.4952, y: 0.5152)
        }
    }
    var faceSize: CGFloat {
        switch self {
        case .cream: 0.3528
        case .silver: 0.255
        case .pixel: 0.255
        case .felt: 0.267
        }
    }
    var isPixel: Bool { self == .pixel }

    var palette: SkinPalette {
        switch self {
        case .cream:
            SkinPalette(surface: Color(red: 1, green: 0.985, blue: 0.956),
                ink: Color(red: 0.22, green: 0.17, blue: 0.13),
                accent: Color(red: 0.40, green: 0.48, blue: 0.27),
                muted: Color(red: 0.45, green: 0.39, blue: 0.31), buttonInk: .white)
        case .silver:
            SkinPalette(surface: Color(red: 0.94, green: 0.96, blue: 0.99),
                ink: Color(red: 0.15, green: 0.19, blue: 0.25),
                accent: Color(red: 0.19, green: 0.40, blue: 0.62),
                muted: Color(red: 0.39, green: 0.44, blue: 0.52), buttonInk: .white)
        case .pixel:
            SkinPalette(surface: Color(red: 0.08, green: 0.13, blue: 0.21),
                ink: Color(red: 1, green: 0.94, blue: 0.82),
                accent: Color(red: 1, green: 0.75, blue: 0.34),
                muted: Color(red: 0.67, green: 0.75, blue: 0.79),
                buttonInk: Color(red: 0.08, green: 0.13, blue: 0.21))
        case .felt:
            SkinPalette(surface: Color(red: 0.99, green: 0.975, blue: 0.945),
                ink: Color(red: 0.22, green: 0.28, blue: 0.31),
                accent: Color(red: 0.28, green: 0.40, blue: 0.49),
                muted: Color(red: 0.40, green: 0.43, blue: 0.43), buttonInk: .white)
        }
    }
}

struct SkinPalette {
    let surface: Color
    let ink: Color
    let accent: Color
    let muted: Color
    let buttonInk: Color
}
