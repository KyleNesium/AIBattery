import SwiftUI

struct ProjectUsageSection: View {
    let snapshot: UsageSnapshot
    @AppStorage(UserDefaultsKeys.projectsCollapsed) private var collapsed: Bool = true
    @State private var showAll = false
    @State private var searchText = ""
    @State private var sortMode: ProjectSortMode = .tokensDesc
    @State private var showMoreHovered = false
    @State private var sortHovered = false
    /// Cached sorted list — avoids O(n log n) sort on every body evaluation.
    @State private var cachedSorted: [ProjectTokenSummary] = []

    private static let defaultLimit = 5
    private static let expandedLimit = 10

    /// Column width for compact cost values (e.g. "~$18").
    private let costColumnWidth: CGFloat = Layout.costColumn
    /// Column width for token values (e.g. "1.2M").
    private let tokenColumnWidth: CGFloat = Layout.tokenColumn

    private func recomputeSorted() {
        switch sortMode {
        case .tokensDesc:
            cachedSorted = snapshot.projectTokens // already sorted by totalTokens desc
        // Every branch breaks ties on `id`. The aggregator hands over a deterministic
        // order, but `sorted` is not stable, so re-sorting on a key with duplicates
        // throws that away — and several projects sitting at exactly 0.0 cost, or two
        // worktrees of one repo sharing a display name, are the ordinary cases here,
        // not rare ones. Without it the list reshuffles between polls on its own.
        case .costDesc:
            cachedSorted = snapshot.projectTokens.sorted {
                $0.estimatedCost == $1.estimatedCost ? $0.id < $1.id : $0.estimatedCost > $1.estimatedCost
            }
        case .costAsc:
            cachedSorted = snapshot.projectTokens.sorted {
                $0.estimatedCost == $1.estimatedCost ? $0.id < $1.id : $0.estimatedCost < $1.estimatedCost
            }
        case .name:
            cachedSorted = snapshot.projectTokens.sorted {
                let order = $0.projectName.localizedCaseInsensitiveCompare($1.projectName)
                return order == .orderedSame ? $0.id < $1.id : order == .orderedAscending
            }
        }
    }

    private var displayedProjects: [ProjectTokenSummary] {
        let sorted = cachedSorted

        let limit = showAll ? Self.expandedLimit : Self.defaultLimit

        if showAll && !searchText.isEmpty {
            let query = searchText.lowercased()
            return Array(sorted.filter { $0.projectName.lowercased().contains(query) }.prefix(limit))
        }

        return Array(sorted.prefix(limit))
    }

    private var hasMore: Bool {
        snapshot.projectTokens.count > Self.defaultLimit
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.gap) {
            headerRow

            if !collapsed && !snapshot.projectTokens.isEmpty {
                VStack(alignment: .leading, spacing: Spacing.gap) {
                    // Search field when expanded
                    if showAll {
                        searchField
                    }

                    ForEach(Array(displayedProjects.enumerated()), id: \.element.id) { index, project in
                        projectRow(project, index: index)
                    }

                    // Combined controls row: show more/less + sort
                    if hasMore || snapshot.projectTokens.count > 1 {
                        controlsRow
                    }
                }
                .transition(MotionConstants.expandTransition)
            }
        }
        .padding(.horizontal, Spacing.sectionHorizontal)
        .padding(.vertical, Spacing.section)
        .onAppear { recomputeSorted() }
        .onChange(of: sortMode) { _ in recomputeSorted() }
        .onChange(of: snapshot.projectTokens) { _ in recomputeSorted() }
        .onChange(of: collapsed) { isCollapsed in
            if isCollapsed {
                showAll = false
                searchText = ""
            }
        }
        .onDisappear {
            showAll = false
            searchText = ""
        }
    }

    // MARK: - Header

    private var headerRow: some View {
        let totalTokensText = TokenFormatter.format(snapshot.totalProjectTokens)
        let costText = "\(snapshot.costIsBilled ? "" : "~")\(ModelPricing.formatCompactCost(snapshot.totalProjectCost))"
        return HStack {
            CollapsibleSectionHeader(
                title: "Projects",
                collapsed: $collapsed,
                tooltip: "Token usage grouped by project directory (recent sessions)"
            )
            // The badge stays, but not because the grouping is unfinished — rows now
            // resolve symlinks and fold a git worktree into its parent repo. What keeps
            // these totals indicative is structural: local logs are machine-wide per
            // provider (so they cannot be split per account), and the CLI prunes its own
            // session logs, so only what is still on disk is counted.
            BetaBadge(
                tooltip: "Grouped by the folder each session ran in. Local logs are machine-wide per provider, so with more than one account these totals cover all of them — and only sessions still on disk are counted."
            )
            Spacer()
            Text(costText)
                .font(Typography.monoCaption)
                .foregroundStyle(ThemeColors.secondaryLabel)
                .frame(width: costColumnWidth, alignment: .trailing)
                .copyable(costText)
            Text(totalTokensText)
                .font(Typography.monoValueMedium)
                .frame(width: tokenColumnWidth, alignment: .trailing)
                .copyable(totalTokensText, bleed: .trailing)
        }
    }

    // MARK: - Controls row (show more/less + sort on same line)

    private var controlsRow: some View {
        HStack {
            if hasMore {
                Button(action: {
                    withAnimation(MotionConstants.standard) {
                        showAll.toggle()
                        if !showAll {
                            searchText = ""
                        }
                    }
                }) {
                    Text(showAll ? "Show less" : "Show more")
                        .font(Typography.tinyLabel)
                        .underline(showMoreHovered)
                }
                .buttonStyle(.plain)
                .foregroundStyle(ThemeColors.action)
                .onHover { showMoreHovered = $0 }
                .accessibilityLabel(showAll ? "Show fewer projects" : "Show more projects")
                .accessibilityHint(showAll ? "Collapses to the top projects" : "Expands to show all projects")
            }

            Spacer()

            if snapshot.projectTokens.count > 1 {
                Button(action: { sortMode = sortMode.next }) {
                    HStack(spacing: Spacing.xsmall) {
                        Image(systemName: sortMode.icon)
                            .font(Typography.decorativeIcon)
                        Text(sortMode.label)
                            .font(Typography.tinyLabel)
                            .underline(sortHovered)
                    }
                }
                .buttonStyle(.plain)
                .fixedSize()
                .foregroundStyle(sortHovered ? ThemeColors.secondaryLabel : ThemeColors.tertiaryLabel)
                .onHover { sortHovered = $0 }
                .help("Sort by \(sortMode.next.label) (click to cycle)")
                .accessibilityLabel("Sort by \(sortMode.label)")
                .accessibilityHint("Cycles the sort order")
            }
        }
    }

    // MARK: - Project row

    private func projectRow(_ project: ProjectTokenSummary, index: Int) -> some View {
        let tokensText = TokenFormatter.format(project.totalTokens)
        let costText = "\(snapshot.costIsBilled ? "" : "~")\(ModelPricing.formatCompactCost(project.estimatedCost))"
        let copyText = "\(project.projectName) \u{00B7} \(costText) \u{00B7} \(tokensText)"
        return HStack(spacing: Spacing.gap) {
            Text("\(index + 1)")
                .font(Typography.monoCaptionSmall)
                .foregroundStyle(ThemeColors.tertiaryLabel)
                .frame(width: Layout.indexColumn, alignment: .trailing)

            Text(project.projectName)
                .font(Typography.caption)
                .lineLimit(1)
                .truncationMode(.middle)
                // The row shows the folder's name, which two different checkouts can
                // share; the tooltip says which one this is.
                .help(project.id)

            Spacer()

            Text(costText)
                .font(Typography.monoCaptionSmall)
                .foregroundStyle(ThemeColors.tertiaryLabel)
                .frame(width: costColumnWidth, alignment: .trailing)

            Text(tokensText)
                .font(Typography.monoCaption)
                .foregroundStyle(ThemeColors.secondaryLabel)
                .frame(width: tokenColumnWidth, alignment: .trailing)
        }
        .copyable(copyText, bleed: .horizontal)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(project.projectName), \(tokensText) tokens")
        // `.help` does not reach VoiceOver, so the full path goes in the hint.
        .accessibilityHint(project.id == "Other" ? "" : project.id)
    }

    // MARK: - Search field

    private var searchField: some View {
        HStack(spacing: Spacing.inner) {
            Image(systemName: "magnifyingglass")
                .font(Typography.monoTiny)
                .foregroundStyle(ThemeColors.tertiaryLabel)
                .accessibilityHidden(true)
            TextField("Filter projects", text: $searchText)
                .font(Typography.caption)
                .textFieldStyle(.plain)
            if !searchText.isEmpty {
                Button(action: { searchText = "" }) {
                    Image(systemName: "xmark.circle.fill")
                        .font(Typography.tinyLabel)
                        .foregroundStyle(ThemeColors.tertiaryLabel)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Clear search")
                .accessibilityHint("Clears the search field")
            }
        }
        .padding(.horizontal, Spacing.gap)
        .padding(.vertical, Spacing.xsmall)
        .background(
            RoundedRectangle(cornerRadius: Layout.smallCornerRadius)
                .fill(ThemeColors.badgeFill)
        )
    }
}

// MARK: - Sort mode

private enum ProjectSortMode: CaseIterable {
    case tokensDesc
    case costDesc
    case costAsc
    case name

    var label: String {
        switch self {
        case .tokensDesc: "tokens"
        case .costDesc: "cost ↓"
        case .costAsc: "cost ↑"
        case .name: "name"
        }
    }

    var icon: String {
        switch self {
        case .tokensDesc: "arrow.down"
        case .costDesc: "arrow.down"
        case .costAsc: "arrow.up"
        case .name: "textformat.abc"
        }
    }

    var next: ProjectSortMode {
        let all = Self.allCases
        guard let idx = all.firstIndex(of: self) else { return .tokensDesc }
        return all[(idx + 1) % all.count]
    }
}
