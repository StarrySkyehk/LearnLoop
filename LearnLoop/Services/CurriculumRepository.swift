import Foundation

final class CurriculumRepository: ObservableObject {
    static let shared = CurriculumRepository()

    @Published private(set) var modules: [MathModule] = []
    @Published private(set) var cheatSheet: CheatSheetBundle = CheatSheetBundle(
        formulaGroups: [],
        calculatorGuides: [],
        examStrategies: []
    )
    @Published private(set) var loadError: String?

    init(bundle: Bundle = .main) {
        loadAll(from: bundle)
    }

    func loadAll(from bundle: Bundle) {
        let decoder = JSONDecoder()

        let curriculumURLs = Self.findJSONURLs(in: bundle)
        var loadedModules: [MathModule] = []
        var loadedCheatSheet: CheatSheetBundle?

        for url in curriculumURLs {
            let fileName = url.lastPathComponent
            do {
                let data = try Data(contentsOf: url)
                if fileName == "cheatsheet.json" {
                    loadedCheatSheet = try decoder.decode(CheatSheetBundle.self, from: data)
                } else if fileName.hasPrefix("module_") {
                    let module = try decoder.decode(MathModule.self, from: data)
                    loadedModules.append(module)
                }
            } catch {
                loadError = "读取课程文件 \(fileName) 失败：\(error.localizedDescription)"
            }
        }

        self.modules = loadedModules.sorted { $0.order < $1.order }
        if let sheet = loadedCheatSheet {
            self.cheatSheet = sheet
        }
    }

    private static func findJSONURLs(in bundle: Bundle) -> [URL] {
        if let urls = bundle.urls(forResourcesWithExtension: "json", subdirectory: "Curriculum"),
           !urls.isEmpty {
            return urls.sorted { $0.lastPathComponent < $1.lastPathComponent }
        }
        if let urls = bundle.urls(forResourcesWithExtension: "json", subdirectory: nil),
           !urls.isEmpty {
            let filtered = urls.filter {
                $0.lastPathComponent.hasPrefix("module_") || $0.lastPathComponent == "cheatsheet.json"
            }
            return filtered.sorted { $0.lastPathComponent < $1.lastPathComponent }
        }
        return []
    }

    var allQuestions: [PracticeQuestion] {
        modules.flatMap { $0.practiceQuestions }
    }

    func modules(in stage: StudyStage) -> [MathModule] {
        modules.filter { $0.stage == stage }
    }

    func question(byId id: String) -> PracticeQuestion? {
        allQuestions.first { $0.id == id }
    }

    func module(forQuestionId questionId: String) -> MathModule? {
        modules.first { module in
            module.practiceQuestions.contains { $0.id == questionId }
        }
    }
}
