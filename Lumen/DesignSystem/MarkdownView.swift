//
//  MarkdownView.swift
//  Lumen
//
//  A deliberately small Markdown renderer tuned for chat transcripts:
//  paragraphs, headings, lists, quotes, dividers and fenced code blocks.
//  Streaming-safe: an unclosed fence renders as a code block until it closes.
//

import SwiftUI
import UIKit

// MARK: - Model

struct MarkdownBlock: Identifiable, Hashable {
    enum Kind: Hashable {
        case paragraph(String)
        case heading(String, level: Int)
        case bullets([String])
        case numbered(start: Int, items: [String])
        case code(language: String?, text: String)
        case quote(String)
        case divider
    }

    let id: Int
    let kind: Kind
}

// MARK: - Parser

enum MarkdownParser {
    static func parse(_ source: String) -> [MarkdownBlock] {
        let normalized = source.replacingOccurrences(of: "\r\n", with: "\n")
        let lines = normalized.components(separatedBy: "\n")

        var blocks: [MarkdownBlock] = []
        var paragraph: [String] = []
        var nextID = 0
        var index = 0

        func takeID() -> Int {
            defer { nextID += 1 }
            return nextID
        }

        func flushParagraph() {
            let text = paragraph.joined(separator: "\n")
                .trimmingCharacters(in: .whitespacesAndNewlines)
            if !text.isEmpty {
                blocks.append(MarkdownBlock(id: takeID(), kind: .paragraph(text)))
            }
            paragraph.removeAll()
        }

        while index < lines.count {
            let raw = lines[index]
            let line = raw.trimmingCharacters(in: .whitespaces)

            if line.hasPrefix("```") {
                flushParagraph()
                let info = line.dropFirst(3).trimmingCharacters(in: .whitespaces)
                var codeLines: [String] = []
                index += 1
                while index < lines.count,
                      !lines[index].trimmingCharacters(in: .whitespaces).hasPrefix("```") {
                    codeLines.append(lines[index])
                    index += 1
                }
                if index < lines.count { index += 1 }
                blocks.append(
                    MarkdownBlock(
                        id: takeID(),
                        kind: .code(language: info.isEmpty ? nil : info, text: codeLines.joined(separator: "\n"))
                    )
                )
                continue
            }

            if line.isEmpty {
                flushParagraph()
                index += 1
                continue
            }

            if line == "---" || line == "***" || line == "___" {
                flushParagraph()
                blocks.append(MarkdownBlock(id: takeID(), kind: .divider))
                index += 1
                continue
            }

            if let heading = heading(from: line) {
                flushParagraph()
                blocks.append(MarkdownBlock(id: takeID(), kind: .heading(heading.text, level: heading.level)))
                index += 1
                continue
            }

            if line.hasPrefix(">") {
                flushParagraph()
                var quoted: [String] = []
                while index < lines.count {
                    let candidate = lines[index].trimmingCharacters(in: .whitespaces)
                    guard candidate.hasPrefix(">") else { break }
                    quoted.append(String(candidate.dropFirst()).trimmingCharacters(in: .whitespaces))
                    index += 1
                }
                blocks.append(MarkdownBlock(id: takeID(), kind: .quote(quoted.joined(separator: "\n"))))
                continue
            }

            if let first = bulletItem(from: line) {
                flushParagraph()
                var items = [first]
                index += 1
                while index < lines.count,
                      let next = bulletItem(from: lines[index].trimmingCharacters(in: .whitespaces)) {
                    items.append(next)
                    index += 1
                }
                blocks.append(MarkdownBlock(id: takeID(), kind: .bullets(items)))
                continue
            }

            if let first = orderedItem(from: line) {
                flushParagraph()
                var items = [first.text]
                let start = first.number
                index += 1
                while index < lines.count,
                      let next = orderedItem(from: lines[index].trimmingCharacters(in: .whitespaces)) {
                    items.append(next.text)
                    index += 1
                }
                blocks.append(MarkdownBlock(id: takeID(), kind: .numbered(start: start, items: items)))
                continue
            }

            paragraph.append(line)
            index += 1
        }

        flushParagraph()
        return blocks
    }

    private static func heading(from line: String) -> (level: Int, text: String)? {
        var level = 0
        for character in line {
            if character == "#" { level += 1 } else { break }
        }
        guard (1...6).contains(level), line.count > level else { return nil }
        let text = String(line.dropFirst(level)).trimmingCharacters(in: .whitespaces)
        guard !text.isEmpty else { return nil }
        return (level, text)
    }

    private static func bulletItem(from line: String) -> String? {
        for marker in ["- ", "* ", "+ "] where line.hasPrefix(marker) {
            let text = String(line.dropFirst(marker.count)).trimmingCharacters(in: .whitespaces)
            return text.isEmpty ? nil : text
        }
        return nil
    }

    private static func orderedItem(from line: String) -> (number: Int, text: String)? {
        let digits = line.prefix { $0.isNumber }
        guard !digits.isEmpty, digits.count <= 3, let number = Int(digits) else { return nil }
        let rest = line.dropFirst(digits.count)
        guard rest.hasPrefix(". ") || rest.hasPrefix(") ") else { return nil }
        let text = String(rest.dropFirst(2)).trimmingCharacters(in: .whitespaces)
        guard !text.isEmpty else { return nil }
        return (number, text)
    }
}

// MARK: - Inline styling

enum MarkdownInline {
    /// Parses inline emphasis, code spans and links, then applies fonts.
    static func attributed(
        _ source: String,
        baseFont: Font,
        codeColor: Color,
        linkColor: Color = .accentColor
    ) -> AttributedString {
        var attributed = (try? AttributedString(
            markdown: source,
            options: .init(interpretedSyntax: .inlineOnlyPreservingWhitespace)
        )) ?? AttributedString(source)

        let runs = attributed.runs.map { run in
            (range: run.range, intent: run.inlinePresentationIntent, link: run.link)
        }

        for run in runs {
            let intents = run.intent ?? []
            var font = baseFont

            if intents.contains(.code) {
                font = .system(.subheadline, design: .monospaced)
                attributed[run.range].foregroundColor = codeColor
            } else {
                if intents.contains(.stronglyEmphasized) { font = font.bold() }
                if intents.contains(.emphasized) { font = font.italic() }
            }

            attributed[run.range].font = font
            if intents.contains(.strikethrough) {
                attributed[run.range].strikethroughStyle = .single
            }
            if run.link != nil {
                attributed[run.range].foregroundColor = linkColor
                attributed[run.range].underlineStyle = .single
            }
        }

        return attributed
    }
}

// MARK: - Rendering

struct MarkdownText: View {
    let text: String
    var baseFont: Font = .body
    var codeColor: Color = .accentColor

    private var blocks: [MarkdownBlock] {
        MarkdownParser.parse(text)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            ForEach(blocks) { block in
                content(for: block)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func inline(_ source: String, font: Font) -> AttributedString {
        MarkdownInline.attributed(source, baseFont: font, codeColor: codeColor)
    }

    @ViewBuilder
    private func content(for block: MarkdownBlock) -> some View {
        switch block.kind {
        case .paragraph(let text):
            Text(inline(text, font: baseFont))
                .lineSpacing(4)
                .textSelection(.enabled)

        case .heading(let text, let level):
            Text(inline(text, font: headingFont(level)))
                .padding(.top, 2)

        case .bullets(let items):
            VStack(alignment: .leading, spacing: 6) {
                ForEach(items.indices, id: \.self) { index in
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Text("•")
                            .font(baseFont)
                            .foregroundStyle(.secondary)
                        Text(inline(items[index], font: baseFont))
                            .lineSpacing(3)
                    }
                }
            }

        case .numbered(let start, let items):
            VStack(alignment: .leading, spacing: 6) {
                ForEach(items.indices, id: \.self) { index in
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Text("\(start + index).")
                            .font(baseFont.monospacedDigit())
                            .foregroundStyle(.secondary)
                        Text(inline(items[index], font: baseFont))
                            .lineSpacing(3)
                    }
                }
            }

        case .code(let language, let code):
            CodeBlockView(language: language, code: code)

        case .quote(let text):
            HStack(alignment: .top, spacing: 10) {
                RoundedRectangle(cornerRadius: 2, style: .continuous)
                    .fill(Color.accentColor.opacity(0.55))
                    .frame(width: 3)
                Text(inline(text, font: baseFont))
                    .foregroundStyle(.secondary)
                    .lineSpacing(3)
            }
            .fixedSize(horizontal: false, vertical: true)

        case .divider:
            Divider().opacity(0.5)
        }
    }

    private func headingFont(_ level: Int) -> Font {
        switch level {
        case 1: .system(.title2, design: .rounded).weight(.bold)
        case 2: .system(.title3, design: .rounded).weight(.semibold)
        default: .system(.headline, design: .rounded).weight(.semibold)
        }
    }
}

struct CodeBlockView: View {
    let language: String?
    let code: String

    @State private var didCopy = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 8) {
                Text(language?.uppercased() ?? "CODE")
                    .font(.system(.caption2, design: .monospaced).weight(.semibold))
                    .foregroundStyle(.secondary)
                Spacer(minLength: 0)
                Button(action: copy) {
                    Image(systemName: didCopy ? "checkmark" : "doc.on.doc")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(.secondary)
                        .frame(width: 28, height: 28)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(didCopy ? "已复制代码" : "复制代码")
            }
            .padding(.horizontal, 12)
            .padding(.top, 8)

            ScrollView(.horizontal, showsIndicators: false) {
                Text(code)
                    .font(.system(.footnote, design: .monospaced))
                    .textSelection(.enabled)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 10)
            }
        }
        .background {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(Color.adaptive(light: 0xF1F2F7, dark: 0x0D1018))
        }
        .overlay {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(Color.primary.opacity(0.06), lineWidth: 0.8)
        }
    }

    private func copy() {
        UIPasteboard.general.string = code
        withAnimation(.snappy(duration: 0.2)) { didCopy = true }
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(1.6))
            withAnimation(.snappy(duration: 0.2)) { didCopy = false }
        }
    }
}
