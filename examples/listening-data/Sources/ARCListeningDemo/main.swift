import ARCListeningData
import Foundation

@main
struct ARCListeningDemo {
    static func main() async throws {
        print(try await ListeningDataDemo.report(), terminator: "")
    }
}
