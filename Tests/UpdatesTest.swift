import Foundation

/// Checks how versions compare. With --online, also asks GitHub for the latest one.
@main
enum UpdatesTest {
    static func main() async {
        var failures = 0
        for (latest, current, expected) in [
            ("1.4", "1.3", true), ("1.4", "1.4", false), ("1.3", "1.4", false),
            ("1.10", "1.9", true), ("2.0", "1.10", true), ("1.4.1", "1.4", true),
        ] {
            let passed = Updates.isNewer(latest, than: current) == expected
            if !passed { failures += 1 }
            print(passed ? "ok  " : "FAIL", latest, expected ? "is newer than" : "is not newer than", current)
        }
        if CommandLine.arguments.contains("--online") {
            let version = await Updates.latestVersion()
            if version == nil { failures += 1 }
            print(version == nil ? "FAIL" : "ok  ", "latest on GitHub:", version ?? "no answer")
        }
        exit(failures == 0 ? 0 : 1)
    }
}
