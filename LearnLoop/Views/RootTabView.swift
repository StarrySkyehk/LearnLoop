import SwiftUI

struct RootTabView: View {
    @EnvironmentObject private var progressStore: UserProgressStore
    @State private var selectedTab: Int = 0

    var body: some View {
        TabView(selection: $selectedTab) {
            RoadmapView()
                .tabItem {
                    Label("路线图", systemImage: "map.fill")
                }
                .tag(0)

            ModuleListView()
                .tabItem {
                    Label("专题教程", systemImage: "book.fill")
                }
                .tag(1)

            PracticeHubView()
                .tabItem {
                    Label("刷题复习", systemImage: "checkmark.circle.fill")
                }
                .tag(2)

            ToolboxView()
                .tabItem {
                    Label("救命手册", systemImage: "wrench.and.screwdriver.fill")
                }
                .tag(3)
        }
        .tint(AppTheme.primaryBlue)
        .dynamicTypeSize(progressStore.largeTextMode ? .xxLarge : .large)
    }
}
