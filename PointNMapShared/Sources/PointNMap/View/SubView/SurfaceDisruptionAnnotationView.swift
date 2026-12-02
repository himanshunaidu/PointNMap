//
//  SurfaceDisruptionAnnotationView.swift
//  PointNMapShared
//

import Foundation
import SwiftUI

public struct SurfaceDisruptionAreaDisplay: Equatable, Sendable {
    public let value: Double
    public let symbol: String
    public let unitName: String
}

public func makeSurfaceDisruptionAreaDisplay(
    areaSquareMeters: Double,
    areaUnitChoice: AreaUnitChoice
) -> SurfaceDisruptionAreaDisplay {
    let convertedArea = Measurement(
        value: areaSquareMeters,
        unit: UnitArea.squareMeters
    ).converted(to: areaUnitChoice.unit)
    return SurfaceDisruptionAreaDisplay(
        value: convertedArea.value,
        symbol: areaUnitChoice.symbol,
        unitName: areaUnitChoice.displayName
    )
}

public func makeSurfaceDisruptionTotalAreaDisplay(
    acceptedAreaSquareMeters: Double,
    areaUnitChoice: AreaUnitChoice
) -> SurfaceDisruptionAreaDisplay {
    makeSurfaceDisruptionAreaDisplay(
        areaSquareMeters: acceptedAreaSquareMeters,
        areaUnitChoice: areaUnitChoice
    )
}

public struct SurfaceDisruptionAnnotationView: View {
    @ObservedObject private var model: SurfaceDisruptionAnnotationViewModel
    private let measurementUnitPreferences: MeasurementUnitPreferences

    public init(
        model: SurfaceDisruptionAnnotationViewModel,
        measurementUnitPreferences: MeasurementUnitPreferences = .default
    ) {
        self.model = model
        self.measurementUnitPreferences = measurementUnitPreferences
    }

    public var body: some View {
        VStack(spacing: 16) {
            SurfaceDisruptionScopePicker(model: model)

            if model.regions.isEmpty {
                SurfaceDisruptionEmptyState()
            } else {
                switch model.reviewScope {
                case .all:
                    SurfaceDisruptionGroupControls(model: model)
                case .individual:
                    SurfaceDisruptionIndividualControls(
                        model: model,
                        areaUnitChoice: measurementUnitPreferences.area
                    )
                }

                SurfaceDisruptionDecisionSummaryView(
                    summary: model.decisionSummary,
                    acceptedAreaSquareMeters: model.acceptedAreaSquareMeters,
                    areaUnitChoice: measurementUnitPreferences.area,
                    showsExceptions: model.reviewScope == .all
                )
            }
        }
    }
}

private struct SurfaceDisruptionScopePicker: View {
    @ObservedObject var model: SurfaceDisruptionAnnotationViewModel

    var body: some View {
        Picker(
            "Surface disruption review scope",
            selection: Binding(
                get: { model.reviewScope },
                set: model.setReviewScope
            )
        ) {
            Text("Assess All (\(model.regions.count))", bundle: #bundle)
                .tag(AnnotationReviewScope.all)
            Text("Assess By Item", bundle: #bundle)
                .tag(AnnotationReviewScope.individual)
        }
        .pickerStyle(.segmented)
        .accessibilityLabel("Surface disruption review scope")
        .accessibilityHint("Choose whether decisions apply to every region or one region")
    }
}

private struct SurfaceDisruptionGroupControls: View {
    @ObservedObject var model: SurfaceDisruptionAnnotationViewModel

    var body: some View {
        HStack(spacing: 8) {
            SurfaceDisruptionDecisionButton(
                decision: .keep,
                isGroupAction: true,
                isSelected: model.groupDecision == .keep,
                action: { model.setGroupDecision(.keep) }
            )
            SurfaceDisruptionDecisionButton(
                decision: .discard,
                isGroupAction: true,
                isSelected: model.groupDecision == .discard,
                action: { model.setGroupDecision(.discard) }
            )
        }
    }
}

private struct SurfaceDisruptionIndividualControls: View {
    @ObservedObject var model: SurfaceDisruptionAnnotationViewModel
    let areaUnitChoice: AreaUnitChoice

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Picker(
                    "Surface disruption region",
                    selection: Binding(
                        get: { model.currentRegionID },
                        set: { regionID in
                            if let regionID {
                                model.selectRegion(id: regionID)
                            }
                        }
                    )
                ) {
                    ForEach(model.regions) { region in
                        Text("Surface Disruption #\(regionNumber(for: region))", bundle: #bundle)
                            .tag(Optional(region.id))
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityLabel("Surface disruption region")
                .accessibilityHint("Select a detected surface disruption to review")

                if let region = model.currentRegion {
                    let areaDisplay = makeSurfaceDisruptionAreaDisplay(
                        areaSquareMeters: region.areaSquareMeters,
                        areaUnitChoice: areaUnitChoice
                    )
                    Text(
                        "Area: \(areaDisplay.value, format: .number.precision(.fractionLength(0...3))) \(areaDisplay.symbol)",
                        bundle: #bundle
                    )
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize()
                    .accessibilityLabel("Area")
                    .accessibilityValue(
                        "\(areaDisplay.value, format: .number.precision(.fractionLength(0...3))) \(areaDisplay.unitName)"
                    )
                }
            }

            if model.currentRegion != nil {
                let decisionState = AnnotationDecisionControlState(
                    groupDecision: model.groupDecision,
                    individualDecision: model.currentIndividualDecision
                )
                /*
                if let region = model.currentRegion {
                    SurfaceDisruptionEffectiveDecisionView(
                        decision: model.effectiveDecision(for: region),
                        isOverride: model.currentIndividualDecision != nil,
                        clearOverride: model.clearIndividualDecision
                    )
                }
                */

                HStack {
                    Text("This disruption.", bundle: #bundle)
                        .font(.subheadline.weight(.semibold))

                    Spacer(minLength: 0)

                    if decisionState.showsUseGroupDecision {
                        Button {
                            model.clearIndividualDecision()
                        } label: {
                            Text("Use group choice", bundle: #bundle)
                        }
                        .font(.subheadline)
                        .buttonStyle(.plain)
                        .foregroundStyle(.tint)
                        .accessibilityHint("Removes the individual choice and applies the disruption group decision")
                    }
                }

                HStack(spacing: 8) {
                    SurfaceDisruptionDecisionButton(
                        decision: .keep,
                        isGroupAction: false,
                        isSelected: decisionState.selectedDecision == .keep,
                        isIndividualChoice: decisionState.source == .individual,
                        action: { model.setIndividualDecision(.keep) }
                    )
                    SurfaceDisruptionDecisionButton(
                        decision: .discard,
                        isGroupAction: false,
                        isSelected: decisionState.selectedDecision == .discard,
                        isIndividualChoice: decisionState.source == .individual,
                        action: { model.setIndividualDecision(.discard) }
                    )
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func regionNumber(for region: SurfaceDisruptionRegion) -> Int {
        let index = model.regions.firstIndex(where: { $0.id == region.id }) ?? 0
        return index + 1
    }
}

private struct SurfaceDisruptionEffectiveDecisionView: View {
    let decision: AnnotationDecision
    let isOverride: Bool
    let clearOverride: () -> Void

    var body: some View {
        let decisionColor: Color = decision == .keep ? .green : .red

        HStack(spacing: 12) {
            Label {
                HStack(spacing: 4) {
                    Text(decision == .keep ? "Keep" : "Discard", bundle: #bundle)
                        .fontWeight(.semibold)
                    Text(isOverride ? "(Override)" : "(Group)", bundle: #bundle)
                        .foregroundStyle(.secondary)
                }
            } icon: {
                Image(systemName: decision == .keep ? "checkmark" : "trash")
            }
            .foregroundStyle(decisionColor)

            Spacer(minLength: 0)

            Button(action: clearOverride) {
                Text("Use Group choice", bundle: #bundle)
            }
            .buttonStyle(.bordered)
            .disabled(!isOverride)
            .accessibilityHint("Removes the individual override for this region")
        }
        .font(.subheadline)
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 10)
                .fill(decisionColor.opacity(0.1))
        )
    }
}

private struct SurfaceDisruptionDecisionButton: View {
    let decision: AnnotationDecision
    let isGroupAction: Bool
    let isSelected: Bool
    var isIndividualChoice: Bool? = nil
    let action: () -> Void

    var body: some View {
        let decisionColor: Color = decision == .keep ? .green : .red

        Button(action: action) {
            HStack(spacing: 8) {
                Image(systemName: decision == .keep ? "checkmark" : "trash")

                VStack(alignment: .leading, spacing: 2) {
                    if isGroupAction {
                        if decision == .keep {
                            Text("Keep All", bundle: #bundle)
                        } else {
                            Text("Discard All", bundle: #bundle)
                        }
                    } else if decision == .keep {
                        Text("Keep", bundle: #bundle)
                    } else {
                        Text("Discard", bundle: #bundle)
                    }

                    if isSelected, let isIndividualChoice {
                        Text(
                            isIndividualChoice ? "Item choice" : "Group choice",
                            bundle: #bundle
                        )
                        .font(.caption)
//                        .foregroundStyle(.secondary)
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
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .accessibilityValue(
            isSelected
                ? (isIndividualChoice == true ? "Selected, individual choice" : "Selected, from group")
                : "Not selected"
        )
        .accessibilityHint(
            isGroupAction
                ? "Applies this decision to every surface disruption"
                : "Overrides the group decision for the selected surface disruption"
        )
    }
}

private struct SurfaceDisruptionDecisionSummaryView: View {
    let summary: AnnotationDecisionSummary
    let acceptedAreaSquareMeters: Double
    let areaUnitChoice: AreaUnitChoice
    let showsExceptions: Bool

    var body: some View {
        let areaDisplay = makeSurfaceDisruptionTotalAreaDisplay(
            acceptedAreaSquareMeters: acceptedAreaSquareMeters,
            areaUnitChoice: areaUnitChoice
        )

        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 8) {
                Text("\(summary.keptCount) kept", bundle: #bundle)
                    .foregroundStyle(.green)
                Text("·")
                    .accessibilityHidden(true)
                Text("\(summary.discardedCount) discarded", bundle: #bundle)
                    .foregroundStyle(.red)
                if showsExceptions {
                    Text("·")
                        .accessibilityHidden(true)
                    Text("\(summary.exceptionCount) exceptions", bundle: #bundle)
                        .foregroundStyle(.secondary)
                }
            }
            .accessibilityElement(children: .combine)
            .accessibilityLabel("Surface disruption decision summary")
            .accessibilityValue(summaryAccessibilityValue)

            Text(
                "Total selected area: \(areaDisplay.value, format: .number.precision(.fractionLength(0...3))) \(areaDisplay.symbol)",
                bundle: #bundle
            )
            .foregroundStyle(.secondary)
            .accessibilityLabel("Total selected area")
            .accessibilityValue(
                "\(areaDisplay.value, format: .number.precision(.fractionLength(0...3))) \(areaDisplay.unitName)"
            )
        }
        .font(.subheadline.weight(.semibold))
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var summaryAccessibilityValue: String {
        if showsExceptions {
            return "\(summary.keptCount) kept, \(summary.discardedCount) discarded, \(summary.exceptionCount) exceptions"
        }
        return "\(summary.keptCount) kept, \(summary.discardedCount) discarded"
    }
}

private struct SurfaceDisruptionEmptyState: View {
    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: "checkmark.circle")
                .font(.largeTitle)
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
            Text("No surface disruptions to review", bundle: #bundle)
                .font(.headline)
                .multilineTextAlignment(.center)
            Text("The completed analysis did not produce any valid disruption regions.", bundle: #bundle)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 24)
        .accessibilityElement(children: .combine)
    }
}
