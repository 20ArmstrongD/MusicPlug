import Foundation

private final class MockGitHub: URLProtocol {
    static var status = 200
    static var body = Data()
    static var failure: Error?
    static var lastRequest: URLRequest?

    override class func canInit(with request:URLRequest) -> Bool { true }
    override class func canonicalRequest(for request:URLRequest) -> URLRequest { request }
    override func startLoading() {
        Self.lastRequest = request
        if let error = Self.failure {
            client?.urlProtocol(self,didFailWithError:error)
            return
        }
        let response = HTTPURLResponse(url:request.url!,statusCode:Self.status,httpVersion:nil,headerFields:nil)!
        client?.urlProtocol(self,didReceive:response,cacheStoragePolicy:.notAllowed)
        client?.urlProtocol(self,didLoad:Self.body)
        client?.urlProtocolDidFinishLoading(self)
    }
    override func stopLoading() {}
}

@main private struct ReleaseUpdatesTests {
    static func payload(tag:String = "v1.1.0", draft:Bool = false, prerelease:Bool = false,
                        page:String? = nil, download:String? = nil, asset:Bool = true) -> Data {
        let version = tag.hasPrefix("v") ? String(tag.dropFirst()) : tag
        let filename = "MusicPlug-\(version)-universal.zip"
        return try! JSONSerialization.data(withJSONObject:[
            "tag_name":tag, "html_url":page ?? "https://github.com/20ArmstrongD/MusicPlug/releases/tag/\(tag)",
            "draft":draft, "prerelease":prerelease,
            "assets":asset ? [["name":filename,"browser_download_url":download ?? "https://github.com/20ArmstrongD/MusicPlug/releases/download/\(tag)/\(filename)"]] : [],
        ])
    }

    static func main() async throws {
        assert(ReleaseVersion("1.9.9")! < ReleaseVersion("v1.10.0")!)
        assert(ReleaseVersion("2.0.0")! > ReleaseVersion("1.999.999")!)
        assert(ReleaseVersion("v1.0.0") == ReleaseVersion("1.0.0"))
        for bad in ["", "1", "1.0", "01.0.0", "1.0.0-beta", "1.0.0+preview", "1.0.-1", "1.0.0\n", "999999999999999999999.0.0"] {
            assert(ReleaseVersion(bad) == nil,"Accepted invalid version \(bad)")
        }
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [MockGitHub.self]
        let session = URLSession(configuration:config)
        defer { session.invalidateAndCancel() }
        MockGitHub.body = payload()
        let available = try await ProductionUpdates.lookup(currentVersion:"1.0.0",session:session)
        assert(available == .available(version:"1.1.0",pageURL:URL(string:"https://github.com/20ArmstrongD/MusicPlug/releases/tag/v1.1.0")!))
        assert(MockGitHub.lastRequest?.url == ProductionUpdates.latestURL)
        assert(MockGitHub.lastRequest?.value(forHTTPHeaderField:"Authorization") == nil)
        assert(MockGitHub.lastRequest?.value(forHTTPHeaderField:"User-Agent") == "MusicPlug/1.0.0")
        for current in ["1.1.0","1.2.0"] {
            let result = try await ProductionUpdates.lookup(currentVersion:current,session:session)
            assert(result == .upToDate,"Offered a downgrade or equal version")
        }
        for body in [payload(draft:true),payload(prerelease:true),payload(tag:"v2.0.0-beta"),
                     payload(page:"https://evil.example/release"),
                     payload(page:"https://github.com/another/project/releases/tag/v1.1.0"),
                     payload(download:"http://github.com/20ArmstrongD/MusicPlug/releases/download/v1.1.0/MusicPlug-1.1.0-universal.zip"),
                     payload(download:"https://evil.example/MusicPlug-1.1.0-universal.zip"),
                     payload(asset:false),Data("not JSON".utf8)] {
            MockGitHub.body = body
            do {
                _ = try await ProductionUpdates.lookup(currentVersion:"1.0.0",session:session)
                fatalError("Accepted invalid release")
            } catch ReleaseCheckError.invalidResponse { }
        }
        MockGitHub.status = 404
        let missing = try await ProductionUpdates.lookup(currentVersion:"1.0.0",session:session)
        assert(missing == .noProductionRelease)
        for status in [403,429,500] {
            MockGitHub.status = status
            do {
                _ = try await ProductionUpdates.lookup(currentVersion:"1.0.0",session:session)
                fatalError("HTTP \(status) reported as success")
            } catch let error as ReleaseCheckError {
                switch (status,error) {
                case (403,.rateLimited),(429,.rateLimited),(500,.server(500)): break
                default: fatalError("Wrong error for HTTP \(status)")
                }
            }
        }
        MockGitHub.failure = URLError(.notConnectedToInternet)
        do {
            _ = try await ProductionUpdates.lookup(currentVersion:"1.0.0",session:session)
            fatalError("Network failure reported as success")
        } catch is URLError { }
        print("PASS: stable version ordering, production filtering, trusted release/asset URLs, asset presence, current/newer versions, 404, rate limits, malformed JSON, and offline failure.")
    }
}
