import Foundation
import Combine
import OSLog

@MainActor
final class YearData: ObservableObject {
    static let shared = YearData()
    @Published private(set) var labels: [String: [String: String]] = [:]
    private var nextAttempt: [String: Date] = [:]

    init() {
        // 内置年表只提供初始值；已下载的修订和检查时间由用户偏好优先返回。
        let url = Bundle.main.url(forResource: "YearData", withExtension: "plist")!
        UserDefaults.standard.register(defaults: NSDictionary(contentsOf: url)! as! [String: Any])
    }

    func refresh(_ year: Int) {
        if (2007...Calendar(identifier: .gregorian).component(.year, from: Date()) + 1).contains(year) {
            load("holidays", year: year, url: URL(string: "https://raw.githubusercontent.com/NateScarlet/holiday-cn/master/\(year).json")!) { data in
                struct Schedule: Decodable {
                    struct Day: Decodable {
                        let date: String
                        let isOffDay: Bool
                    }
                    let year: Int
                    let days: [Day]
                }
                let schedule = try JSONDecoder().decode(Schedule.self, from: data)
                guard schedule.year == year, !schedule.days.isEmpty else { throw URLError(.cannotParseResponse) }
                var labels: [String: String] = [:]
                for day in schedule.days {
                    labels[day.date] = day.isOffDay ? "休" : "班"
                }
                return labels
            }
        }
        if (1901...2100).contains(year) {
            load("terms", year: year, url: URL(string: "https://www.hko.gov.hk/tc/gts/time/calendar/text/files/T\(year)c.txt")!) { data in
                var labels: [String: String] = [:]
                // 天文台年表每行前三列为公历、农历、星期，只有节气日才有第四列。
                for line in String(decoding: data, as: UTF8.self).split(whereSeparator: { return $0.isNewline }) {
                    let fields = line.split(whereSeparator: { return $0.isWhitespace })
                    guard fields.count == 4, fields[0].hasPrefix("\(year)年") else { continue }
                    let parts = fields[0].split(whereSeparator: { return !$0.isNumber })
                    guard parts.count == 3, let month = Int(parts[1]), let day = Int(parts[2]) else { continue }
                    let key = String(format: "%04d-%02d-%02d", year, month, day)
                    labels[key] = String(fields[3]).applyingTransform(StringTransform("Traditional-Simplified"), reverse: false)
                }
                guard labels.count == 24 else { throw URLError(.cannotParseResponse) }
                return labels
            }
        }
    }

    private func load(_ source: String, year: Int, url: URL, parse: @escaping (Data) throws -> [String: String]) {
        let key = "\(source)-\(year)"
        let defaults = UserDefaults.standard
        if self.labels[key] == nil, let cached = defaults.dictionary(forKey: key) as? [String: String] {
            self.labels[key] = cached
        }
        if source == "terms" && labels[key] != nil { return }
        let interval: TimeInterval = labels[key] == nil ? 7 * 86400 : 30 * 86400
        let checked = defaults.object(forKey: key + "-checked") as? Date ?? .distantPast
        guard Date().timeIntervalSince(checked) >= interval, Date() >= nextAttempt[key, default: .distantPast] else { return }
        nextAttempt[key] = Date().addingTimeInterval(600)
        Task {
            do {
                let (data, response) = try await URLSession.shared.data(from: url)
                let status = (response as? HTTPURLResponse)?.statusCode
                if status == 404 {
                    defaults.set(Date(), forKey: key + "-checked")
                    return
                }
                guard status == 200 else { throw URLError(.badServerResponse) }
                let labels = try parse(data)
                defaults.set(labels, forKey: key)
                defaults.set(Date(), forKey: key + "-checked")
                self.labels[key] = labels
            } catch {
                // 断网或年表格式异常时继续展示上次成功的数据，并允许稍后重试。
                Logger().error("月历更新 \(key, privacy: .public) 失败：\(error.localizedDescription, privacy: .public)")
            }
        }
    }
}
