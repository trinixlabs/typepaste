//
//  TypingSettings.swift
//  TypePaste
//
//  Created by Tim Haselaars on 03/02/2026.
//

import Foundation

enum RepeatedHotkeyAction: String, CaseIterable {
    case stop
    case pauseResume
    case restart

    var title: String {
        switch self {
        case .stop: return "Stop"
        case .pauseResume: return "Pause / Resume"
        case .restart: return "Restart"
        }
    }
}

enum TypingDelayMode: String, CaseIterable {
    case fixed
    case randomized

    var title: String {
        switch self {
        case .fixed: return "Fixed"
        case .randomized: return "Randomized"
        }
    }
}

enum CharacterDelay: Equatable {
    case fixed(TimeInterval)
    case randomized(ClosedRange<TimeInterval>)

    func next(using random: (ClosedRange<TimeInterval>) -> TimeInterval) -> TimeInterval {
        switch self {
        case .fixed(let delay): return delay
        case .randomized(let range): return random(range)
        }
    }
}

enum TypingSettings {
    static let delayModeKey = "typing.delayMode"
    static let minimumDelayMillisecondsKey = "typing.minimumDelayMilliseconds"
    static let maximumDelayMillisecondsKey = "typing.maximumDelayMilliseconds"
    static let defaultMinimumDelayMilliseconds = 80.0
    static let defaultMaximumDelayMilliseconds = 180.0
    static let randomizedDelayBounds = 10.0...500.0

    static func characterDelay(in defaults: UserDefaults = .standard) -> CharacterDelay {
        let mode = defaults.string(forKey: delayModeKey).flatMap(TypingDelayMode.init(rawValue:)) ?? .fixed
        guard mode == .randomized else { return .fixed(delayPerCharacter(in: defaults)) }

        func milliseconds(forKey key: String, fallback: Double) -> Double {
            let value = defaults.double(forKey: key)
            guard value.isFinite, value > 0 else { return fallback }
            return min(max(value, randomizedDelayBounds.lowerBound), randomizedDelayBounds.upperBound)
        }

        let first = milliseconds(forKey: minimumDelayMillisecondsKey, fallback: defaultMinimumDelayMilliseconds)
        let second = milliseconds(forKey: maximumDelayMillisecondsKey, fallback: defaultMaximumDelayMilliseconds)
        let floor = defaults.bool(forKey: recordingModeKey) ? recordingPerCharacterDelay : 0
        let lower = max(min(first, second) / 1000, floor)
        let upper = max(max(first, second) / 1000, floor)
        return .randomized(lower...upper)
    }

    static let repeatedHotkeyActionKey = "typing.repeatedHotkeyAction"

    static var repeatedHotkeyAction: RepeatedHotkeyAction {
        repeatedHotkeyAction(in: .standard)
    }

    static func repeatedHotkeyAction(in defaults: UserDefaults) -> RepeatedHotkeyAction {
        defaults.string(forKey: repeatedHotkeyActionKey).flatMap(RepeatedHotkeyAction.init(rawValue:)) ?? .stop
    }

    static let initialDelayKey = "typing.initialDelay"
    static let perCharacterDelayKey = "typing.perCharacterDelay"
    static let recordingModeKey = "typing.recordingMode"

    private static let recordingInitialDelay: TimeInterval = 0.7
    private static let recordingPerCharacterDelay: TimeInterval = 0.05

    static var initialDelay: TimeInterval {
        let value = UserDefaults.standard.double(forKey: initialDelayKey)
        let base = value > 0 ? value : 0.35
        if isRecordingModeEnabled {
            return max(base, recordingInitialDelay)
        }
        return base
    }

    static var delayPerCharacter: TimeInterval {
        delayPerCharacter(in: .standard)
    }

    private static func delayPerCharacter(in defaults: UserDefaults) -> TimeInterval {
        let value = defaults.double(forKey: perCharacterDelayKey)
        let base = value > 0 ? value : 0.04
        return defaults.bool(forKey: recordingModeKey) ? max(base, recordingPerCharacterDelay) : base
    }

    static var isRecordingModeEnabled: Bool {
        UserDefaults.standard.bool(forKey: recordingModeKey)
    }
}
