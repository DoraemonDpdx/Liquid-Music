import Foundation

/// The settings YouTube Music keeps for an account, in the service's own words and order.
public struct SettingsGroup: Identifiable, Hashable, Sendable {
    public let id: String
    public let title: String
    public var items: [ServiceSetting]
}

public struct ServiceSetting: Identifiable, Hashable, Sendable {
    public enum Control: Hashable, Sendable {
        case toggle(isOn: Bool, on: SettingChange, off: SettingChange)
        case menu(selected: String?, options: [Option])
        case action(SettingChange)
        case link(URL)
    }

    public struct Option: Hashable, Sendable {
        public let title: String
        public let value: String
        public let change: SettingChange
    }

    public let id: String
    public let title: String
    public let detail: String?
    public var control: Control
    public let isLocked: Bool
}

/// One change, with the question the service wants asked first.
public struct SettingChange: Hashable, Sendable {
    public struct Question: Hashable, Sendable {
        public let title: String
        public let message: String
        public let confirm: String
    }

    enum Target: Hashable, Sendable {
        case flag(item: String, Bool)
        case choice(item: String, String)
        case feedback(token: String)
        /// Kept by the app that shows it, not by the account.
        case local(item: String, String)
    }

    let target: Target
    public let question: Question?

    /// Set for a setting this app has to keep itself.
    public var local: (item: String, value: String)? {
        if case .local(let item, let value) = target { (item, value) } else { nil }
    }
}

extension Parser {
    static func settings(_ response: JSON) -> [SettingsGroup] {
        response["items"].array.compactMap { item in
            let group = item["settingCategoryCollectionRenderer"]
            guard let title = group["title"].text else { return nil }
            let items = group["items"].array.enumerated().compactMap { setting($1, position: $0) }
            return items.isEmpty ? nil : SettingsGroup(id: group["categoryId"].string ?? title, title: title, items: items)
        }
    }

    private static func setting(_ item: JSON, position: Int) -> ServiceSetting? {
        guard let (name, body) = item.renderer, let title = body["title"].text else { return nil }
        let control: ServiceSetting.Control
        switch name {
        case "settingBooleanRenderer":
            guard let on = change(body["enableServiceEndpoint"], asking: body["confirmEnableDialog"]),
                  let off = change(body["disableServiceEndpoint"], asking: body["confirmDisableDialog"]) else { return nil }
            control = .toggle(isOn: body["enabled"].bool ?? false, on: on, off: off)
        case "settingSingleOptionMenuRenderer":
            let entries = body["items"].array.map { $0["settingMenuItemRenderer"] }
            let options = entries.compactMap { entry -> ServiceSetting.Option? in
                guard let title = entry["name"].text ?? entry["name"].string, let change = change(entry["updateServiceEndpoint"]) else { return nil }
                return .init(title: title, value: entry["value"].string ?? title, change: change)
            }
            guard !options.isEmpty else { return nil }
            let selected = entries.first { $0["selected"].bool == true }
            control = .menu(selected: selected?["value"].string ?? selected?["name"].text, options: options)
        case "settingActionRenderer", "settingReadOnlyItemRenderer":
            let endpoint = body["serviceEndpoint"].exists ? body["serviceEndpoint"] : body["navigationEndpoint"]
            if let url = (endpoint["urlEndpoint"]["url"].string ?? body["actionLabel"]["runs"][0]["navigationEndpoint"]["urlEndpoint"]["url"].string)
                .flatMap({ URL(string: $0, relativeTo: URL(string: "https://www.youtube.com"))?.absoluteURL }), url.scheme == "https" {
                control = .link(url)
            } else if let change = change(endpoint, asking: body["confirmDialog"]) {
                control = .action(change)
            } else {
                return nil
            }
        default: return nil
        }
        return ServiceSetting(
            id: body["itemId"].string ?? "\(position)-\(title)", title: title, detail: body["summary"].text,
            control: control, isLocked: body["isLocked"].bool ?? false
        )
    }

    private static func change(_ endpoint: JSON, asking dialog: JSON = JSON(nil)) -> SettingChange? {
        let target: SettingChange.Target
        let account = endpoint["setSettingEndpoint"]
        let local = endpoint["setClientSettingEndpoint"]["settingDatas"][0]
        if let item = account["settingItemId"].string {
            if let value = account["boolValue"].bool { target = .flag(item: item, value) }
            else if let value = account["stringValue"].string { target = .choice(item: item, value) }
            else { return nil }
        } else if let token = endpoint["feedbackEndpoint"]["feedbackToken"].string {
            target = .feedback(token: token)
        } else if let item = local["clientSettingEnum"]["item"].string {
            guard let value = local["stringValue"].string ?? local["boolValue"].bool.map({ $0 ? "1" : "" }) else { return nil }
            target = .local(item: item, value)
        } else {
            return nil
        }
        let body = dialog["confirmDialogRenderer"]
        let question = body["title"].text.map {
            SettingChange.Question(
                title: $0, message: body["dialogMessages"].array.compactMap(\.text).joined(separator: "\n\n"),
                confirm: body["confirmButton"]["buttonRenderer"]["text"].text ?? "Continue"
            )
        }
        return SettingChange(target: target, question: question)
    }
}
