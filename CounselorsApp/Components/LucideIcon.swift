import SwiftUI
import LucideIcons

// Custom Lucide icon loader that reads PDFs directly from the xcassets bundle
// since SPM doesn't compile xcassets for library dependencies properly.
@MainActor
private enum LucideLoader {
    private static var cache: [String: NSImage] = [:]

    static func load(_ name: String) -> NSImage {
        if let cached = cache[name] { return cached }

        // Try the LucideIcons bundle's uncompiled xcassets
        let bundle = Bundle.lucideIcons
        let xcassetsPath = bundle.path(forResource: "icons", ofType: "xcassets")

        if let xcassetsPath {
            let pdfPath = "\(xcassetsPath)/\(name).imageset/\(name).pdf"
            if let image = NSImage(contentsOfFile: pdfPath) {
                image.isTemplate = true
                cache[name] = image
                return image
            }
        }

        // Fallback: try standard NSImage loading from the bundle
        if let image = bundle.image(forResource: name) {
            image.isTemplate = true
            cache[name] = image
            return image
        }

        // Return empty image as last resort
        return NSImage()
    }
}

extension Bundle {
    static let lucideIcons: Bundle = {
        let bundleName = "LucideIcons_LucideIcons"

        // App bundle: .app/Contents/Resources/LucideIcons_LucideIcons.bundle
        if let url = Bundle.main.url(forResource: bundleName, withExtension: "bundle"),
           let bundle = Bundle(url: url) {
            return bundle
        }

        // Debug/SPM: alongside the executable
        if let execURL = Bundle.main.executableURL?.deletingLastPathComponent() {
            let url = execURL.appendingPathComponent("\(bundleName).bundle")
            if let bundle = Bundle(url: url) {
                return bundle
            }
        }

        // Fallback: search in all known bundle paths
        for b in Bundle.allBundles {
            if b.bundlePath.hasSuffix("\(bundleName).bundle") {
                return b
            }
        }

        return Bundle.main
    }()
}

struct LucideIcon: View {
    let nsImage: NSImage
    var size: CGFloat = 18
    var color: Color? = nil

    var body: some View {
        let img = Image(nsImage: nsImage)
            .resizable()
            .aspectRatio(contentMode: .fit)
            .frame(width: size, height: size)
        if let color {
            img.foregroundStyle(color)
        } else {
            img
        }
    }

    // MARK: - Sidebar / Navigation
    static func dashboard(size: CGFloat = 18) -> LucideIcon { LucideIcon(nsImage: LucideLoader.load("layout-dashboard"), size: size) }
    static func play(size: CGFloat = 18) -> LucideIcon { LucideIcon(nsImage: LucideLoader.load("play"), size: size) }
    static func history(size: CGFloat = 18) -> LucideIcon { LucideIcon(nsImage: LucideLoader.load("history"), size: size) }
    static func wrench(size: CGFloat = 18) -> LucideIcon { LucideIcon(nsImage: LucideLoader.load("wrench"), size: size) }
    static func settings(size: CGFloat = 18) -> LucideIcon { LucideIcon(nsImage: LucideLoader.load("settings"), size: size) }

    // MARK: - Run
    static func messageCircle(size: CGFloat = 18) -> LucideIcon { LucideIcon(nsImage: LucideLoader.load("message-circle"), size: size) }
    static func folder(size: CGFloat = 18) -> LucideIcon { LucideIcon(nsImage: LucideLoader.load("folder"), size: size) }
    static func cpu(size: CGFloat = 18) -> LucideIcon { LucideIcon(nsImage: LucideLoader.load("cpu"), size: size) }
    static func slidersHorizontal(size: CGFloat = 18) -> LucideIcon { LucideIcon(nsImage: LucideLoader.load("sliders-horizontal"), size: size) }
    static func gitBranch(size: CGFloat = 18) -> LucideIcon { LucideIcon(nsImage: LucideLoader.load("git-branch"), size: size) }
    static func eye(size: CGFloat = 18) -> LucideIcon { LucideIcon(nsImage: LucideLoader.load("eye"), size: size) }
    static func group(size: CGFloat = 18) -> LucideIcon { LucideIcon(nsImage: LucideLoader.load("group"), size: size) }

    // MARK: - Actions
    static func copy(size: CGFloat = 18) -> LucideIcon { LucideIcon(nsImage: LucideLoader.load("copy"), size: size) }
    static func fileText(size: CGFloat = 18) -> LucideIcon { LucideIcon(nsImage: LucideLoader.load("file-text"), size: size) }
    static func code(size: CGFloat = 18) -> LucideIcon { LucideIcon(nsImage: LucideLoader.load("code"), size: size) }
    static func refreshCw(size: CGFloat = 18) -> LucideIcon { LucideIcon(nsImage: LucideLoader.load("refresh-cw"), size: size) }
    static func undo(size: CGFloat = 18) -> LucideIcon { LucideIcon(nsImage: LucideLoader.load("undo"), size: size) }
    static func trash(size: CGFloat = 18) -> LucideIcon { LucideIcon(nsImage: LucideLoader.load("trash-2"), size: size) }
    static func pencil(size: CGFloat = 18) -> LucideIcon { LucideIcon(nsImage: LucideLoader.load("pencil"), size: size) }
    static func shieldCheck(size: CGFloat = 18) -> LucideIcon { LucideIcon(nsImage: LucideLoader.load("shield-check"), size: size) }
    static func search(size: CGFloat = 18) -> LucideIcon { LucideIcon(nsImage: LucideLoader.load("search"), size: size) }

    // MARK: - Status
    static func circleCheck(size: CGFloat = 18) -> LucideIcon { LucideIcon(nsImage: LucideLoader.load("circle-check"), size: size) }
    static func circleX(size: CGFloat = 18) -> LucideIcon { LucideIcon(nsImage: LucideLoader.load("circle-x"), size: size) }
    static func clock(size: CGFloat = 18) -> LucideIcon { LucideIcon(nsImage: LucideLoader.load("clock"), size: size) }
    static func clockAlert(size: CGFloat = 18) -> LucideIcon { LucideIcon(nsImage: LucideLoader.load("clock-alert"), size: size) }

    // MARK: - Dashboard
    static func users(size: CGFloat = 18) -> LucideIcon { LucideIcon(nsImage: LucideLoader.load("users"), size: size) }
    static func building(size: CGFloat = 18) -> LucideIcon { LucideIcon(nsImage: LucideLoader.load("building-2"), size: size) }
    static func dollarSign(size: CGFloat = 18) -> LucideIcon { LucideIcon(nsImage: LucideLoader.load("dollar-sign"), size: size) }
    static func type(size: CGFloat = 18) -> LucideIcon { LucideIcon(nsImage: LucideLoader.load("type"), size: size) }

    // MARK: - Theme
    static func sun(size: CGFloat = 18) -> LucideIcon { LucideIcon(nsImage: LucideLoader.load("sun"), size: size) }
    static func moon(size: CGFloat = 18) -> LucideIcon { LucideIcon(nsImage: LucideLoader.load("moon"), size: size) }
    static func sunMoon(size: CGFloat = 18) -> LucideIcon { LucideIcon(nsImage: LucideLoader.load("sun-moon"), size: size) }

    // MARK: - Settings
    static func stethoscope(size: CGFloat = 18) -> LucideIcon { LucideIcon(nsImage: LucideLoader.load("stethoscope"), size: size) }
    static func paintbrush(size: CGFloat = 18) -> LucideIcon { LucideIcon(nsImage: LucideLoader.load("paintbrush"), size: size) }
    static func cog(size: CGFloat = 18) -> LucideIcon { LucideIcon(nsImage: LucideLoader.load("cog"), size: size) }

    // MARK: - Shapes
    static func circle(size: CGFloat = 18) -> LucideIcon { LucideIcon(nsImage: LucideLoader.load("circle"), size: size) }

    // MARK: - Onboarding
    static func download(size: CGFloat = 18) -> LucideIcon { LucideIcon(nsImage: LucideLoader.load("download"), size: size) }
    static func packageIcon(size: CGFloat = 18) -> LucideIcon { LucideIcon(nsImage: LucideLoader.load("package"), size: size) }
    static func checkCircle2(size: CGFloat = 18) -> LucideIcon { LucideIcon(nsImage: LucideLoader.load("check-circle-2"), size: size) }
    static func alertTriangle(size: CGFloat = 18) -> LucideIcon { LucideIcon(nsImage: LucideLoader.load("alert-triangle"), size: size) }
    static func globe(size: CGFloat = 18) -> LucideIcon { LucideIcon(nsImage: LucideLoader.load("globe"), size: size) }

    // MARK: - Misc
    static func chevronUp(size: CGFloat = 18) -> LucideIcon { LucideIcon(nsImage: LucideLoader.load("chevron-up"), size: size) }
    static func chevronDown(size: CGFloat = 18) -> LucideIcon { LucideIcon(nsImage: LucideLoader.load("chevron-down"), size: size) }
    static func chevronRight(size: CGFloat = 18) -> LucideIcon { LucideIcon(nsImage: LucideLoader.load("chevron-right"), size: size) }
    static func bolt(size: CGFloat = 18) -> LucideIcon { LucideIcon(nsImage: LucideLoader.load("zap"), size: size) }
    static func doc(size: CGFloat = 18) -> LucideIcon { LucideIcon(nsImage: LucideLoader.load("file-text"), size: size) }
    static func externalLink(size: CGFloat = 18) -> LucideIcon { LucideIcon(nsImage: LucideLoader.load("external-link"), size: size) }
    static func terminal(size: CGFloat = 18) -> LucideIcon { LucideIcon(nsImage: LucideLoader.load("terminal"), size: size) }
}
