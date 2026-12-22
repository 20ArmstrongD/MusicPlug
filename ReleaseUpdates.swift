import Foundation

// Release numbers deliberately exclude prereleases; preview builds never become
// production update offers, even if a release has been labelled incorrectly.
struct ReleaseVersion: Comparable, Equatable {
    let major: Int
    let minor: Int
    let patch: Int

    init?(_ value: String) {
        let text = value.hasPrefix("v") ? String(value.dropFirst()) : value
        let components = text.split(separator:".",omittingEmptySubsequences:false)
        guard components.count == 3 else { return nil }
        var numbers: [Int] = []
        for component in components {
            guard !component.isEmpty, component.allSatisfy({ $0.isASCII && $0.isNumber }),
                  component.count == 1 || component.first != "0", let number = Int(component) else { return nil }
            numbers.append(number)
        }
        major = numbers[0]; minor = numbers[1]; patch = numbers[2]
    }

    static func < (lhs: Self, rhs: Self) -> Bool {
        (lhs.major,lhs.minor,lhs.patch) < (rhs.major,rhs.minor,rhs.patch)
    }
}

struct ProductionRelease: Decodable {
    struct Asset: Decodable {
        let name: String
        let browserDownloadURL: URL
        enum CodingKeys: String, CodingKey {
            case name
            case browserDownloadURL = "browser_download_url"
        }
    }
    let tag: String
    let pageURL: URL
    let draft: Bool
    let prerelease: Bool
    let assets: [Asset]
    enum CodingKeys: String, CodingKey {
        case tag = "tag_name"
        case pageURL = "html_url"
        case draft, prerelease, assets
    }

    var version: ReleaseVersion? { ReleaseVersion(tag) }
    var versionText: String { tag.hasPrefix("v") ? String(tag.dropFirst()) : tag }

    var isInstallableProductionRelease: Bool {
        guard !draft, !prerelease, version != nil,
              pageURL.scheme == "https", pageURL.host == "github.com",
              pageURL.user == nil, pageURL.password == nil,
              pageURL.port == nil || pageURL.port == 443,
              pageURL.path == "/20ArmstrongD/MusicPlug/releases/tag/\(tag)" else { return false }
        let filename = "MusicPlug-\(versionText)-universal.zip"
        return assets.contains {
            $0.name == filename && $0.browserDownloadURL.scheme == "https" &&
            $0.browserDownloadURL.host == "github.com" &&
            $0.browserDownloadURL.user == nil && $0.browserDownloadURL.password == nil &&
            ($0.browserDownloadURL.port == nil || $0.browserDownloadURL.port == 443) &&
            $0.browserDownloadURL.path == "/20ArmstrongD/MusicPlug/releases/download/\(tag)/\(filename)"
        }
    }
}

enum ReleaseLookup: Equatable {
    case noProductionRelease
    case upToDate
    case available(version:String,pageURL:URL)
}

enum ReleaseCheckError: LocalizedError {
    case invalidInstalledVersion, invalidResponse, rateLimited, server(Int)
    var errorDescription: String? {
        switch self {
        case .invalidInstalledVersion: return "This build has no valid release version."
        case .invalidResponse: return "GitHub returned release information that could not be verified."
        case .rateLimited: return "GitHub’s request limit was reached. Please try again later."
        case .server(let status): return "GitHub could not complete the check (HTTP \(status)). Please try again later."
        }
    }
}

enum ProductionUpdates {
    static let releasesURL = URL(string:"https://github.com/20ArmstrongD/MusicPlug/releases")!
    static let latestURL = URL(string:"https://api.github.com/repos/20ArmstrongD/MusicPlug/releases/latest")!

    static func lookup(currentVersion:String,session:URLSession = .shared) async throws -> ReleaseLookup {
        guard let installed = ReleaseVersion(currentVersion) else { throw ReleaseCheckError.invalidInstalledVersion }
        var request = URLRequest(url:latestURL,cachePolicy:.reloadIgnoringLocalCacheData,timeoutInterval:20)
        request.setValue("application/vnd.github+json",forHTTPHeaderField:"Accept")
        request.setValue("MusicPlug/\(currentVersion)",forHTTPHeaderField:"User-Agent")
        let (data,response) = try await session.data(for:request)
        guard let http = response as? HTTPURLResponse else { throw ReleaseCheckError.invalidResponse }
        switch http.statusCode {
        case 404: return .noProductionRelease
        case 403,429: throw ReleaseCheckError.rateLimited
        case 200: break
        default: throw ReleaseCheckError.server(http.statusCode)
        }
        guard data.count <= 2_000_000,
              let release = try? JSONDecoder().decode(ProductionRelease.self,from:data) else {
            throw ReleaseCheckError.invalidResponse
        }
        guard release.isInstallableProductionRelease, let latest = release.version else {
            throw ReleaseCheckError.invalidResponse
        }
        return latest > installed ? .available(version:release.versionText,pageURL:release.pageURL) : .upToDate
    }
}
