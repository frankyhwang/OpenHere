import Foundation

public enum OpenHereAction: Equatable, Sendable {
    case launch(launcherID: String, path: String)
    case newFile(directory: String)
    case openParent(directory: String)
    case copyPath(path: String)
    case copyName(path: String)
    case openSettings
    case refresh

    public func toURL() -> URL? {
        var components = URLComponents()
        components.scheme = OpenHereConstants.urlScheme

        switch self {
        case let .launch(launcherID, path):
            components.host = "launch"
            components.queryItems = [
                URLQueryItem(name: "id", value: launcherID),
                URLQueryItem(name: "path", value: path)
            ]
        case let .newFile(directory):
            components.host = "new-file"
            components.queryItems = [
                URLQueryItem(name: "dir", value: directory)
            ]
        case let .openParent(directory):
            components.host = "open-parent"
            components.queryItems = [
                URLQueryItem(name: "dir", value: directory)
            ]
        case let .copyPath(path):
            components.host = "copy-path"
            components.queryItems = [
                URLQueryItem(name: "path", value: path)
            ]
        case let .copyName(path):
            components.host = "copy-name"
            components.queryItems = [
                URLQueryItem(name: "path", value: path)
            ]
        case .openSettings:
            components.host = "settings"
        case .refresh:
            components.host = "refresh"
        }

        return components.url
    }

    public static func from(url: URL) -> OpenHereAction? {
        guard url.scheme == OpenHereConstants.urlScheme,
              let components = URLComponents(url: url, resolvingAgainstBaseURL: false),
              let host = components.host else {
            return nil
        }

        let query = Dictionary(
            (components.queryItems ?? []).compactMap { item -> (String, String)? in
                guard let value = item.value else { return nil }
                return (item.name, value)
            },
            uniquingKeysWith: { _, latest in latest }
        )

        switch host {
        case "launch":
            guard let id = query["id"], !id.isEmpty,
                  let path = query["path"], !path.isEmpty else { return nil }
            return .launch(launcherID: id, path: path)
        case "new-file":
            guard let dir = query["dir"], !dir.isEmpty else { return nil }
            return .newFile(directory: dir)
        case "open-parent":
            guard let dir = query["dir"], !dir.isEmpty else { return nil }
            return .openParent(directory: dir)
        case "copy-path":
            guard let path = query["path"], !path.isEmpty else { return nil }
            return .copyPath(path: path)
        case "copy-name":
            guard let path = query["path"], !path.isEmpty else { return nil }
            return .copyName(path: path)
        case "settings":
            return .openSettings
        case "refresh":
            return .refresh
        default:
            return nil
        }
    }
}
