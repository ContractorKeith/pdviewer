import AppKit
import Observation
import PDFKit

@MainActor
@Observable
final class SearchController {
    private(set) weak var pdfView: PDFView?

    var query = "" {
        didSet { if query != oldValue { scheduleSearch() } }
    }
    var caseSensitive = false {
        didSet { if caseSensitive != oldValue { search() } }
    }
    private(set) var results: [PDFSelection] = []
    private(set) var currentIndex: Int?
    private(set) var isSearching = false
    private(set) var focusRequest = 0

    @ObservationIgnored private var debounceTask: Task<Void, Never>?
    @ObservationIgnored private var flushTask: Task<Void, Never>?
    @ObservationIgnored private var highlightsDirty = false
    @ObservationIgnored private var resultsCleared = true
    @ObservationIgnored private(set) var endEventCount = 0
    @ObservationIgnored private var pendingScans = 0
    @ObservationIgnored private weak var searchedDocument: PDFDocument?
    @ObservationIgnored private let delegateProxy = DelegateProxy()

    private static let matchColor = NSColor.systemYellow.withAlphaComponent(0.5)
    private static let currentColor = NSColor.systemOrange

    init() { delegateProxy.owner = self }

    var statusText: String {
        if query.isEmpty { return "" }
        if let index = currentIndex { return "\(index + 1) of \(results.count)" + (isSearching ? "…" : "") }
        return isSearching ? "Searching…" : "No results"
    }

    func attach(_ view: PDFView) {
        detach()
        pdfView = view
    }

    func detach() {
        clear()
        pdfView = nil
    }

    func requestFocus() {
        if resultsCleared, !query.isEmpty { search() }
        focusRequest += 1
    }

    private func scheduleSearch() {
        debounceTask?.cancel()
        guard !query.isEmpty else { search(); return }
        debounceTask = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(200))
            guard !Task.isCancelled else { return }
            self?.search()
        }
    }

    func search(for text: String) {
        query = text
        search()
    }

    func search() {
        debounceTask?.cancel()
        stopScan()
        resetResults()
        guard let doc = pdfView?.document, !query.isEmpty else { return }
        resultsCleared = false
        searchedDocument = doc
        doc.delegate = delegateProxy
        isSearching = true
        pendingScans += 1
        let options: NSString.CompareOptions = caseSensitive ? [] : [.caseInsensitive]
        doc.beginFindString(query, withOptions: options)
    }

    private func stopScan() {
        searchedDocument?.cancelFindString()
        if searchedDocument?.delegate === delegateProxy { searchedDocument?.delegate = nil }
        searchedDocument = nil
        isSearching = false
    }

    private func resetResults() {
        flushTask?.cancel()
        flushTask = nil
        highlightsDirty = false
        results = []
        currentIndex = nil
        pdfView?.highlightedSelections = nil
        pdfView?.setCurrentSelection(nil, animate: false)
    }

    func clear() {
        resultsCleared = true
        debounceTask?.cancel()
        stopScan()
        resetResults()
    }

    func next() { step(by: 1) }
    func previous() { step(by: -1) }

    private func step(by delta: Int) {
        guard !results.isEmpty else { return }
        let count = results.count
        let start = currentIndex ?? (delta > 0 ? -1 : 0)
        select(((start + delta) % count + count) % count)
    }

    private func select(_ index: Int) {
        guard let view = pdfView, results.indices.contains(index) else { return }
        if let old = currentIndex, results.indices.contains(old) { results[old].color = Self.matchColor }
        currentIndex = index
        let selection = results[index]
        selection.color = Self.currentColor
        view.setCurrentSelection(selection, animate: true)
        view.go(to: selection)
        applyHighlights()
    }

    fileprivate func didMatch(_ selection: PDFSelection) {
        guard isSearching, matchesQuery(selection) else { return }
        selection.color = Self.matchColor
        results.append(selection)
        if currentIndex == nil { select(0) }
        scheduleHighlightFlush()
    }

    private func matchesQuery(_ selection: PDFSelection) -> Bool {
        guard let text = selection.string?.precomposedStringWithCompatibilityMapping else { return false }
        var options: String.CompareOptions = [.diacriticInsensitive, .widthInsensitive]
        if !caseSensitive { options.insert(.caseInsensitive) }
        return text.compare(query.precomposedStringWithCompatibilityMapping, options: options) == .orderedSame
    }

    fileprivate func didEndFind() {
        endEventCount += 1
        pendingScans = max(0, pendingScans - 1)
        guard isSearching, pendingScans == 0 else { return }
        isSearching = false
        applyHighlights()
    }

    private func scheduleHighlightFlush() {
        highlightsDirty = true
        guard flushTask == nil else { return }
        flushTask = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(150))
            guard !Task.isCancelled, let self else { return }
            self.flushTask = nil
            if self.highlightsDirty { self.applyHighlights() }
        }
    }

    private func applyHighlights() {
        highlightsDirty = false
        pdfView?.highlightedSelections = results.isEmpty ? nil : results
    }

    @MainActor
    private final class DelegateProxy: NSObject, @preconcurrency PDFDocumentDelegate {
        weak var owner: SearchController?

        func didMatchString(_ instance: PDFSelection) { owner?.didMatch(instance) }

        func documentDidEndDocumentFind(_ notification: Notification) { owner?.didEndFind() }
    }
}
