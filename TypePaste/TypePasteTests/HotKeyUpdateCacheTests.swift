import Foundation
import Testing
@testable import TypePaste

struct HotKeyUpdateCacheTests {
    private let registration = HotKeyRegistration(id: 1, keyCode: 12, modifiers: 1)
    private let inputs = HotKeyInputs(keyCode: 12, modifiers: 1, snippetsData: nil)

    @Test
    func unchangedInputsSkipDecodingAndRegistration() {
        var cache = HotKeyUpdateCache()
        var decodes = 0
        var attempts = 0
        for _ in 0..<2 {
            cache.update(inputs: inputs, registrations: {
                decodes += 1
                return [registration]
            }, apply: { _ in
                attempts += 1
                return true
            })
        }
        #expect(decodes == 1)
        #expect(attempts == 1)
    }

    @Test
    func snippetEditsSkipRegistrationWhenBindingsStayTheSame() {
        var cache = HotKeyUpdateCache()
        var attempts = 0
        for data in [Data([1]), Data([2])] {
            cache.update(inputs: HotKeyInputs(keyCode: 12, modifiers: 1, snippetsData: data),
                         registrations: { [registration] }, apply: { _ in
                attempts += 1
                return true
            })
        }
        #expect(attempts == 1)
    }

    @Test
    func changedBindingsAreApplied() {
        var cache = HotKeyUpdateCache()
        var applied: [[HotKeyRegistration]] = []
        let snippet = HotKeyRegistration(id: 101, keyCode: 18, modifiers: 2)
        for bindings in [[registration], [registration, snippet], [registration]] {
            let input = HotKeyInputs(keyCode: 12, modifiers: 1, snippetsData: Data([UInt8(bindings.count)]))
            cache.update(inputs: input, registrations: { bindings }, apply: {
                applied.append($0)
                return true
            })
        }
        #expect(applied == [[registration], [registration, snippet], [registration]])
    }

    @Test
    func failedRegistrationIsRetriedForIdenticalInputs() {
        var cache = HotKeyUpdateCache()
        var attempts = 0
        for _ in 0..<3 {
            cache.update(inputs: inputs, registrations: { [registration] }, apply: { _ in
                attempts += 1
                return attempts > 1
            })
        }
        #expect(attempts == 2)
    }

    @Test
    func revertingAfterPartialFailureReappliesPreviousBindings() {
        var cache = HotKeyUpdateCache()
        var attempts = 0
        let changed = HotKeyInputs(keyCode: 13, modifiers: 1, snippetsData: nil)
        for (input, binding, succeeds) in [
            (inputs, registration, true),
            (changed, HotKeyRegistration(id: 1, keyCode: 13, modifiers: 1), false),
            (inputs, registration, true)
        ] {
            cache.update(inputs: input, registrations: { [binding] }, apply: { _ in
                attempts += 1
                return succeeds
            })
        }
        #expect(attempts == 3)
    }

}
