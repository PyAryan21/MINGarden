// MindGarden — WatchComplications.swift
// ClockKit complications for Apple Watch face integration

import ClockKit
import SwiftUI

// MARK: - Complication Data Source

class MindGardenComplicationDataSource: NSObject, CLKComplicationDataSource {

    // MARK: - Complication Descriptors

    func getComplicationDescriptors(handler: @escaping ([CLKComplicationDescriptor]) -> Void) {
        let descriptors = [
            CLKComplicationDescriptor(
                identifier: "MindGardenMood",
                displayName: "MindGarden",
                supportedFamilies: [
                    .modularSmall, .modularLarge,
                    .utilitarianSmall, .utilitarianLarge,
                    .circularSmall, .extraLarge,
                    .graphicCorner, .graphicBezel,
                    .graphicCircular, .graphicRectangular,
                    .graphicExtraLarge
                ]
            )
        ]
        handler(descriptors)
    }

    // MARK: - Current Timeline Entry

    func getCurrentTimelineEntry(for complication: CLKComplication,
                                 withHandler handler: @escaping (CLKComplicationTimelineEntry?) -> Void) {
        handler(makeEntry(for: complication))
    }

    func getTimelineEntries(for complication: CLKComplication,
                            after date: Date,
                            limit: Int,
                            withHandler handler: @escaping ([CLKComplicationTimelineEntry]?) -> Void) {
        handler([makeEntry(for: complication)].compactMap { $0 })
    }

    // MARK: - Build Templates

    private func makeEntry(for complication: CLKComplication) -> CLKComplicationTimelineEntry? {
        let cache = PersistenceService.shared.loadWidgetCache()
        let template = makeTemplate(family: complication.family, cache: cache)
        guard let t = template else { return nil }
        return CLKComplicationTimelineEntry(date: Date(), complicationTemplate: t)
    }

    private func makeTemplate(family: CLKComplicationFamily, cache: WidgetStateCache) -> CLKComplicationTemplate? {
        let moodName = cache.mood.displayName
        let balanceStr = "\(Int(cache.balanceIndex * 100))%"
        let streakStr = "\(cache.streakDays)d"
        let moodColor = CLKColor(red: 0.53, green: 0.81, blue: 0.47, alpha: 1.0)  // green default

        switch family {
        case .graphicCircular:
            let template = CLKComplicationTemplateGraphicCircularStackText()
            template.line1TextProvider = CLKSimpleTextProvider(text: "🌿")
            template.line2TextProvider = CLKSimpleTextProvider(text: balanceStr)
            return template

        case .graphicRectangular:
            let template = CLKComplicationTemplateGraphicRectangularStandardBody()
            template.headerTextProvider = CLKSimpleTextProvider(text: "MindGarden")
            template.body1TextProvider = CLKSimpleTextProvider(text: moodName)
            template.body2TextProvider = CLKSimpleTextProvider(text: "Balance \(balanceStr) · \(streakStr) streak")
            return template

        case .graphicCorner:
            let template = CLKComplicationTemplateGraphicCornerStackText()
            template.outerTextProvider = CLKSimpleTextProvider(text: moodName)
            template.innerTextProvider = CLKSimpleTextProvider(text: balanceStr)
            return template

        case .graphicBezel:
            let circularTemplate = CLKComplicationTemplateGraphicCircularStackText()
            circularTemplate.line1TextProvider = CLKSimpleTextProvider(text: "🌿")
            circularTemplate.line2TextProvider = CLKSimpleTextProvider(text: balanceStr)
            let template = CLKComplicationTemplateGraphicBezelCircularText()
            template.circularTemplate = circularTemplate
            template.textProvider = CLKSimpleTextProvider(text: "MindGarden · \(moodName)")
            return template

        case .modularSmall:
            let template = CLKComplicationTemplateModularSmallStackText()
            template.line1TextProvider = CLKSimpleTextProvider(text: "🌿")
            template.line2TextProvider = CLKSimpleTextProvider(text: balanceStr)
            return template

        case .modularLarge:
            let template = CLKComplicationTemplateModularLargeStandardBody()
            template.headerTextProvider = CLKSimpleTextProvider(text: "MindGarden")
            template.body1TextProvider = CLKSimpleTextProvider(text: "Feeling \(moodName)")
            template.body2TextProvider = CLKSimpleTextProvider(text: "Balance \(balanceStr) · \(streakStr) streak")
            return template

        case .utilitarianSmall:
            let template = CLKComplicationTemplateUtilitarianSmallFlat()
            template.textProvider = CLKSimpleTextProvider(text: "🌿 \(balanceStr)")
            return template

        case .utilitarianLarge:
            let template = CLKComplicationTemplateUtilitarianLargeFlat()
            template.textProvider = CLKSimpleTextProvider(text: "MindGarden: \(moodName) · \(balanceStr)")
            return template

        case .circularSmall:
            let template = CLKComplicationTemplateCircularSmallStackText()
            template.line1TextProvider = CLKSimpleTextProvider(text: "🌿")
            template.line2TextProvider = CLKSimpleTextProvider(text: balanceStr)
            return template

        default:
            return nil
        }
    }

    // MARK: - Reload Policy

    func getReloadPolicy(withHandler handler: @escaping (CLKComplicationReloadPolicy) -> Void) {
        handler(.atEndOfDay)
    }
}

// MARK: - SwiftUI Complication View (watchOS 7+)

@available(watchOS 7.0, *)
struct MindGardenComplicationView: View {
    @Environment(\.complicationRenderingMode) var renderingMode
    let cache: WidgetStateCache

    var body: some View {
        ZStack {
            if renderingMode == .fullColor {
                Circle()
                    .fill(Color(hex: cache.mood.colorHex).opacity(0.3))
            }
            VStack(spacing: 1) {
                Image(systemName: "leaf.fill")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Color(hex: cache.mood.colorHex))
                Text("\(Int(cache.balanceIndex * 100))%")
                    .font(.system(size: 10, weight: .bold, design: .rounded))
                    .foregroundStyle(.primary)
            }
        }
    }
}
