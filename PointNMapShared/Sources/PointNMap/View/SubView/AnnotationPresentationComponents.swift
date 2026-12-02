//
//  AnnotationPresentationComponents.swift
//  PointNMapShared
//

import SwiftUI
import TipKit

enum AnnotationDecisionSource: Equatable {
    case group
    case individual
}

struct AnnotationDecisionControlState: Equatable {
    let selectedDecision: AnnotationDecision?
    let source: AnnotationDecisionSource?
    let showsUseGroupDecision: Bool

    init(
        groupDecision: AnnotationDecision?,
        individualDecision: AnnotationDecision?
    ) {
        selectedDecision = individualDecision ?? groupDecision
        source = individualDecision == nil ? .group : .individual
        showsUseGroupDecision = individualDecision != nil
    }
}

public enum AnnotationPresentationComponents {
    @ViewBuilder
    public static func loadingView() -> some View {
        VStack {
            Spacer()
            Text("Loading. Please wait...")
            SpinnerView()
            Spacer()
        }
    }

    @ViewBuilder
    public static func classHeader(
        featureClass: AccessibilityFeatureClass,
        onShowHelp: @escaping () -> Void
    ) -> some View {
        HStack {
            Spacer()
            Text("Selected class: \(featureClass.name)")
                .font(.headline)
            Spacer()
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 30)
        .overlay(
            HStack {
                Spacer()
                Button(action: onShowHelp) {
                    Image(systemName: "info.circle")
                        .resizable()
                        .frame(width: 20, height: 20)
                        .frame(minWidth: 44, minHeight: 44)
                }
                .accessibilityLabel("Annotation help")
                .accessibilityHint("Explains annotation controls and review choices")
                .padding(.trailing, 10)
            }
        )

        if #available(iOS 17.0, *) {
            TipView(
                AnnotationReviewInfoTip(
                    isUniquePerCapture: featureClass.kind.isUniquePerCapture
                ),
                arrowEdge: .top
            ) { action in
                if action.id == AnnotationReviewInfoTip.viewHelpActionID {
                    onShowHelp()
                }
            }
        }
    }

    @ViewBuilder
    public static func emptyInstancesView(
        featureClass: AccessibilityFeatureClass
    ) -> some View {
        VStack(spacing: 12) {
            Image(systemName: "square.dashed")
                .font(.largeTitle)
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)

            Text("No instances of \(featureClass.name.capitalized) were present.")
                .font(.headline)
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 24)
    }

    @ViewBuilder
    public static func surfaceDisruptionModePicker(
        reviewMode: Binding<SurfaceDisruptionReviewMode>
    ) -> some View {
        Picker(
            "Sidewalk review mode",
            selection: reviewMode
        ) {
            Text("Sidewalk", bundle: #bundle)
                .tag(SurfaceDisruptionReviewMode.sidewalk)
            Text("Surface Disruptions", bundle: #bundle)
                .tag(SurfaceDisruptionReviewMode.disruptions)
        }
        .pickerStyle(.segmented)
        .accessibilityLabel("Sidewalk review mode")
        .accessibilityHint("Switch between reviewing the sidewalk and detected surface disruptions")
    }

    @ViewBuilder
    public static func reviewScopePicker(
        instanceCount: Int,
        reviewScope: Binding<AnnotationReviewScope>
    ) -> some View {
        Picker(
            "Select an object",
            selection: reviewScope
        ) {
            Text("Assess All (\(instanceCount))")
                .tag(AnnotationReviewScope.all)
            Text("Assess By Item")
                .tag(AnnotationReviewScope.individual)
        }
        .pickerStyle(.segmented)
    }

    @ViewBuilder
    public static func individualSelectionView(
        featureClass: AccessibilityFeatureClass,
        instanceCount: Int,
        currentIndex: Binding<Int?>
    ) -> some View {
        if featureClass.kind.isUniquePerCapture {
            Text(instanceDisplayName(for: featureClass, index: 0))
                .frame(maxWidth: .infinity, alignment: .leading)
        } else {
            Picker(
                "Select an object",
                selection: currentIndex
            ) {
                ForEach(0..<instanceCount, id: \.self) { featureIndex in
                    Text(instanceDisplayName(for: featureClass, index: featureIndex))
                        .tag(featureIndex as Int?)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    @ViewBuilder
    public static func decisionControls(
        selectedDecision: AnnotationDecision?,
        isGroupAction: Bool,
        isIndividualChoice: Bool? = nil,
        onKeep: @escaping () -> Void,
        onDiscard: @escaping () -> Void
    ) -> some View {
        HStack(spacing: 8) {
            decisionButton(
                title: isGroupAction ? "Keep All" : "Keep",
                systemImage: "checkmark",
                decision: .keep,
                selectedDecision: selectedDecision,
                isIndividualChoice: isIndividualChoice,
                action: onKeep
            )
            decisionButton(
                title: isGroupAction ? "Discard All" : "Discard",
                systemImage: "trash",
                decision: .discard,
                selectedDecision: selectedDecision,
                isIndividualChoice: isIndividualChoice,
                action: onDiscard
            )
        }
    }

    @ViewBuilder
    public static func effectiveDecisionView(
        decision: AnnotationDecision,
        isOverride: Bool,
        onClearOverride: @escaping () -> Void
    ) -> some View {
        let decisionColor: Color = decision == .keep ? .green : .red
        let sourceText = isOverride ? "Override" : "Group"

        HStack(spacing: 12) {
            Label {
                HStack(spacing: 4) {
                    Text(decision == .keep ? "Keep" : "Discard")
                        .fontWeight(.semibold)
                    Text("(\(sourceText))")
                        .foregroundStyle(.secondary)
                }
            } icon: {
                Image(systemName: decision == .keep ? "checkmark" : "trash")
            }
            .foregroundStyle(decisionColor)

            Spacer(minLength: 0)

            Button("Use group choice", action: onClearOverride)
                .buttonStyle(.bordered)
                .disabled(!isOverride)
        }
        .font(.subheadline)
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 10)
                .fill(decisionColor.opacity(0.1))
        )
    }

    @ViewBuilder
    public static func decisionSummaryView(
        summary: AnnotationDecisionSummary,
        showsExceptions: Bool
    ) -> some View {
        HStack(spacing: 8) {
            Text("\(summary.keptCount) kept")
                .foregroundStyle(.green)
            Text("·")
                .accessibilityHidden(true)
            Text("\(summary.discardedCount) discarded")
                .foregroundStyle(.red)
            if showsExceptions {
                Text("·")
                    .accessibilityHidden(true)
                Text("\(summary.exceptionCount) exceptions")
                    .foregroundStyle(.secondary)
            }
        }
        .font(.subheadline.weight(.semibold))
    }

    @ViewBuilder
    public static func confirmationButton(
        isLastClass: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 8) {
                Text(isLastClass ? "Finish" : "Next")
                Image(systemName: isLastClass ? "checkmark.seal.fill" : "arrow.right")
            }
            .font(.headline.weight(.semibold))
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity, minHeight: 52)
            .background(.tint, in: RoundedRectangle(cornerRadius: 12))
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
    }

    private static func decisionButton(
        title: String,
        systemImage: String,
        decision: AnnotationDecision,
        selectedDecision: AnnotationDecision?,
        isIndividualChoice: Bool?,
        action: @escaping () -> Void
    ) -> some View {
        let isSelected = selectedDecision == decision
        let decisionColor: Color = decision == .keep ? .green : .red

        return Button(action: action) {
            HStack(spacing: 8) {
                Image(systemName: systemImage)

                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                    if isSelected, let isIndividualChoice {
                        Text(isIndividualChoice ? "Item choice" : "Group choice")
                            .font(.caption)
//                            .foregroundStyle(.secondary)
                    }
                }

                Spacer(minLength: 0)

                if isSelected {
                    Image(systemName: "checkmark.circle.fill")
                        .accessibilityHidden(true)
                }
            }
                .font(.subheadline)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .padding(.horizontal, 12)
                .foregroundStyle(decisionColor)
                .background(
                    RoundedRectangle(cornerRadius: 10)
                        .fill(decisionColor.opacity(isSelected ? 0.05 : 0))
                )
                .overlay {
                    RoundedRectangle(cornerRadius: 10)
                        .stroke(
                            decisionColor.opacity(isSelected ? 1 : 0.3),
                            lineWidth: isSelected ? 2 : 1
                        )
                }
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? [.isSelected] : [])
        .accessibilityValue(
            isSelected
                ? (isIndividualChoice == true ? "Selected, individual choice" : "Selected, from group")
                : "Not selected"
        )
    }

    private static func instanceDisplayName(
        for featureClass: AccessibilityFeatureClass,
        index: Int
    ) -> String {
        "\(featureClass.name.capitalized) #\(index + 1)"
    }
}
