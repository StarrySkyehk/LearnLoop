import SwiftUI

@main
struct LearnLoopApp: App {
    @StateObject private var repository = CurriculumRepository.shared
    @StateObject private var progressStore = UserProgressStore()
    @StateObject private var aiTutorService = AITutorService()

    var body: some Scene {
        WindowGroup {
            RootTabView()
                .environmentObject(repository)
                .environmentObject(progressStore)
                .environmentObject(aiTutorService)
        }
    }
}
