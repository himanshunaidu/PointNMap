//
//  AnnotationFeatureInlineViewBase.swift
//  PointNMapShared
//

import SwiftUI

func annotationFeatureInlineNumericEstimate(
    _ calculatedValue: AccessibilityFeatureAttribute.Value?,
    using preferences: MeasurementUnitPreferences = .default
) -> Double? {
    guard let estimate = calculatedValue?.displayNumericValue(using: preferences),
          estimate.isFinite else {
        return nil
    }
    return estimate
}

func annotationFeatureInlineValue(
    _ numericValue: Double,
    for attribute: AccessibilityFeatureAttribute,
    using preferences: MeasurementUnitPreferences
) -> AccessibilityFeatureAttribute.Value? {
    attribute.value(from: numericValue, using: preferences)
}

func annotationFeatureInlineCanUseEstimate(
    attribute: AccessibilityFeatureAttribute,
    currentValue: AccessibilityFeatureAttribute.Value?,
    calculatedValue: AccessibilityFeatureAttribute.Value?
) -> Bool {
    guard let calculatedValue,
          annotationFeatureInlineNumericEstimate(calculatedValue) != nil,
          (try? attribute.validate(calculatedValue)) != nil else {
        return false
    }

    return currentValue?.roundedForFinalAttribute()
        != calculatedValue.roundedForFinalAttribute()
}

private enum AnnotationFeatureInlineViewBaseConstants {
    static let invalidText = "Invalid"
    static let errorImageName = "exclamationmark.triangle.fill"
}

public struct AnnotationFeatureInlineViewBase<
    Feature: EditableAccessibilityFeatureProtocol,
    LocationContent: View
>: View {
    public let accessibilityFeature: Feature
    public let measurementUnitPreferences: MeasurementUnitPreferences

    private let locationContent: (Feature) -> LocationContent

    @State private var attributeErrors: [AccessibilityFeatureAttribute: String] = [:]
    @State private var pickerRefreshTrigger = 0
    @State private var numericRefreshTrigger = 0
    @FocusState private var focusedField: AccessibilityFeatureAttribute?

    public init(
        accessibilityFeature: Feature,
        measurementUnitPreferences: MeasurementUnitPreferences = .default,
        @ViewBuilder locationContent: @escaping (Feature) -> LocationContent
    ) {
        self.accessibilityFeature = accessibilityFeature
        self.measurementUnitPreferences = measurementUnitPreferences
        self.locationContent = locationContent
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
//            inlineSection(title: AnnotationViewBaseConstants.Texts.featureDetailViewIdKey) {
//                Text(accessibilityFeature.id.uuidString)
//                    .foregroundStyle(.secondary)
//                    .textSelection(.enabled)
//            }

            locationContent(accessibilityFeature)

            ForEach(editableAttributes, id: \.self) { attribute in
                attributeSection(for: attribute)
            }

            ForEach(experimentalAttributes, id: \.self) { attribute in
                inlineSection(
                    title: attribute.displayName(using: measurementUnitPreferences)
                ) {
                    experimentalValueView(attribute: attribute)
                }
            }
        }
        .onAppear {
            resetTransientState()
        }
        .onChange(of: accessibilityFeature.id) { _ in
            resetTransientState()
        }
    }

    private var editableAttributes: [AccessibilityFeatureAttribute] {
        let orderedAttributes: [AccessibilityFeatureAttribute] = [
            .width,
            .runningSlope,
            .crossSlope,
            .surfaceIntegrity,
            .surfaceDisruption,
            .heightFromGround,
            .surfaceDisruptionLength,
            .widthLegacy,
            .runningSlopeLegacy,
            .crossSlopeLegacy,
            .widthFromImage,
            .runningSlopeFromImage,
            .crossSlopeFromImage,
            .rampWidth,
            .rampLength,
            .rampRunningSlope,
            .rampCrossSlope,
            .leftFlareSlope,
            .rightFlareSlope,
            .counterSlope,
            .turningSpaceWidth,
            .turningSpaceLength,
            .turningSpaceRunningSlope,
            .turningSpaceCrossSlope
        ]

        return orderedAttributes.filter {
            accessibilityFeature.accessibilityFeatureClass.kind.attributes.contains($0)
        }
    }

    private var experimentalAttributes: [AccessibilityFeatureAttribute] {
        let orderedAttributes: [AccessibilityFeatureAttribute] = [
            .lidarDepth,
            .latitudeDelta,
            .longitudeDelta
        ]

        return orderedAttributes.filter {
            accessibilityFeature.accessibilityFeatureClass.kind.experimentalAttributes.contains($0)
        }
    }

    @ViewBuilder
    private func attributeSection(
        for attribute: AccessibilityFeatureAttribute
    ) -> some View {
        if attribute == .surfaceIntegrity {
            inlineSection(title: attribute.displayName(using: measurementUnitPreferences)) {
                pickerView(attribute: attribute)
                    .focused($focusedField, equals: attribute)
                    .id(pickerRefreshTrigger)
            }
        } else {
            numberTextFieldView(attribute: attribute)
        }
    }

    private func inlineSection<Content: View>(
        title: String,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)
                .accessibilityAddTraits(.isHeader)

            content()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(.background)
        )
        .overlay {
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.secondary.opacity(0.25), lineWidth: 1)
        }
    }

    @ViewBuilder
    private func numberTextFieldView(
        attribute: AccessibilityFeatureAttribute
    ) -> some View {
        let currentValue = accessibilityFeature.attributeValues[attribute] ?? nil
        let calculatedValue = accessibilityFeature.calculatedAttributeValues[attribute] ?? nil
        let appEstimate = annotationFeatureInlineNumericEstimate(
            calculatedValue,
            using: measurementUnitPreferences
        )
        let canUseAppEstimate = annotationFeatureInlineCanUseEstimate(
            attribute: attribute,
            currentValue: currentValue,
            calculatedValue: calculatedValue
        )
        let _ = numericRefreshTrigger

        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .center, spacing: 8) {
                Text(attribute.displayName(using: measurementUnitPreferences))
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)

                numberTextField(attribute: attribute)
                    .frame(minWidth: 72, idealWidth: 96, maxWidth: 120)

//                Text("Calc", bundle: #bundle)
//                    .foregroundStyle(.secondary)
//                    .fixedSize()
//
//                calculatedValueView(appEstimate)
//                    .foregroundStyle(.secondary)
//                    .fixedSize(horizontal: false, vertical: true)
//                    .frame(minWidth: 44, idealWidth: 64, maxWidth: 88, alignment: .leading)

                useAppEstimateButton(
                    attribute: attribute,
                    calculatedValue: calculatedValue,
                    canUseAppEstimate: canUseAppEstimate
                )
            }

            if let errorMessage = attributeErrors[attribute] {
                Label(errorMessage, systemImage: AnnotationFeatureInlineViewBaseConstants.errorImageName)
                    .foregroundStyle(.red)
                    .font(.caption)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(.background)
        )
        .overlay {
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.secondary.opacity(0.25), lineWidth: 1)
        }
    }

    private func numberTextField(
        attribute: AccessibilityFeatureAttribute
    ) -> some View {
        TextField(
            attribute.displayName(using: measurementUnitPreferences),
            value: Binding(
                get: {
                    guard let attributeValue = accessibilityFeature.attributeValues[attribute],
                          let attributeValue,
                          let displayValue = attributeValue.displayNumericValue(
                            using: measurementUnitPreferences
                          ) else {
                        return 0
                    }
                    return displayValue
                },
                set: { newValue in
                    do {
                        guard let attributeValue = annotationFeatureInlineValue(
                            newValue,
                            for: attribute,
                            using: measurementUnitPreferences
                        ) else {
                            return
                        }

                        try accessibilityFeature.setAttributeValue(
                            attributeValue,
                            for: attribute
                        )
                        attributeErrors[attribute] = nil
                        numericRefreshTrigger += 1
                    } catch {
                        setAttributeError(error.localizedDescription, for: attribute)
                        numericRefreshTrigger += 1
                    }
                }
            ),
            format: .number.precision(
                .fractionLength(0...PointNMapConstants.finalAttributePrecision)
            )
        )
        .focused($focusedField, equals: attribute)
        .textFieldStyle(.roundedBorder)
        .keyboardType(.numbersAndPunctuation)
        .submitLabel(.done)
        .onSubmit {
            focusedField = nil
        }
        .accessibilityLabel(
            Text(attribute.displayName(using: measurementUnitPreferences))
        )
    }

    @ViewBuilder
    private func calculatedValueView(_ appEstimate: Double?) -> some View {
        if let appEstimate {
            Text(
                appEstimate,
                format: .number.precision(
                    .fractionLength(0...PointNMapConstants.finalAttributePrecision)
                )
            )
        } else {
            Text("Unavailable", bundle: #bundle)
        }
    }

    private func useAppEstimateButton(
        attribute: AccessibilityFeatureAttribute,
        calculatedValue: AccessibilityFeatureAttribute.Value?,
        canUseAppEstimate: Bool
    ) -> some View {
        Button {
            guard let calculatedValue else {
                return
            }

            do {
                try accessibilityFeature.setAttributeValue(
                    calculatedValue,
                    for: attribute
                )
                attributeErrors[attribute] = nil
                numericRefreshTrigger += 1
            } catch {
                setAttributeError(error.localizedDescription, for: attribute)
            }
        } label: {
            Image(systemName: "arrow.counterclockwise.circle")
                .font(.title2)
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .foregroundStyle(.tint)
        .disabled(!canUseAppEstimate)
        .accessibilityLabel(Text("Use app estimate", bundle: #bundle))
        .accessibilityHint(
            Text(
                "Replaces the edited value with the value estimated by the app",
                bundle: #bundle
            )
        )
    }

    @ViewBuilder
    private func experimentalValueView(
        attribute: AccessibilityFeatureAttribute
    ) -> some View {
        let valueToDisplay: String = {
            guard let attributeValue = accessibilityFeature.experimentalAttributeValues[attribute],
                  let attributeValue,
                  let numericValue = attributeValue.displayNumericValue(
                    using: measurementUnitPreferences
                  ) else {
                return AnnotationFeatureInlineViewBaseConstants.invalidText
            }
            return numericValue.formatted(
                .number.precision(
                    .fractionLength(0...PointNMapConstants.finalAttributePrecision)
                )
            )
        }()

        Text(valueToDisplay)
            .foregroundStyle(.secondary)
    }

    private func pickerView(
        attribute: AccessibilityFeatureAttribute
    ) -> some View {
        Picker(
            attribute.displayName(using: measurementUnitPreferences),
            selection: Binding<AnyCategoricalValue?>(
                get: {
                    guard case .categorical(let category) =
                            accessibilityFeature.attributeValues[attribute] else {
                        return attribute.categoricalOptions().first
                    }
                    return category
                },
                set: { newValue in
                    guard let newValue else {
                        return
                    }

                    do {
                        try accessibilityFeature.setAttributeValue(
                            .categorical(newValue),
                            for: attribute
                        )
                        attributeErrors[attribute] = nil
                        pickerRefreshTrigger += 1
                    } catch {
                        setAttributeError(error.localizedDescription, for: attribute)
                    }
                }
            )
        ) {
            ForEach(attribute.categoricalOptions(), id: \.self) { option in
                Text(option.rawValue)
                    .tag(option)
            }
        }
        .pickerStyle(.menu)
    }

    private func resetTransientState() {
        attributeErrors = [:]
        focusedField = nil
        pickerRefreshTrigger = 0
        numericRefreshTrigger = 0
    }

    private func setAttributeError(
        _ message: String,
        for attribute: AccessibilityFeatureAttribute
    ) {
        attributeErrors[attribute] = message

        Task {
            do {
                try await Task.sleep(for: .seconds(2))
                attributeErrors[attribute] = nil
            } catch {
                return
            }
        }
    }
}
