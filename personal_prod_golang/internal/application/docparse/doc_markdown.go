package docparse

import (
	"archive/zip"
	"bytes"
	"compress/zlib"
	"encoding/xml"
	"errors"
	"io"
	"path/filepath"
	"regexp"
	"strconv"
	"strings"
	"unicode"
)

const (
	// MaxDocumentBytes caps uploaded PDF/DOCX files at 10 MB.
	MaxDocumentBytes = 10 * 1024 * 1024
	// MaxExtractedMarkdownChars keeps LLM prompts compact and token-efficient.
	MaxExtractedMarkdownChars = 12000
)

var (
	ErrFileTooLarge       = errors.New("file exceeds the 10 MB limit")
	ErrUnsupportedDocType = errors.New("only PDF (.pdf) and Word (.docx) files are supported")
	ErrEmptyDocumentText  = errors.New("could not extract readable text from the uploaded file")
)

// ExtractDocumentMarkdown validates a PDF or DOCX upload (<= 10 MB) and converts
// its readable content into compact, token-efficient Markdown for an LLM.
func ExtractDocumentMarkdown(filename string, data []byte) (string, error) {
	if len(data) == 0 {
		return "", ErrEmptyDocumentText
	}
	if len(data) > MaxDocumentBytes {
		return "", ErrFileTooLarge
	}

	ext := strings.ToLower(filepath.Ext(strings.TrimSpace(filename)))
	var (
		raw string
		err error
	)
	switch ext {
	case ".docx":
		if !bytes.HasPrefix(data, []byte("PK\x03\x04")) {
			return "", ErrUnsupportedDocType
		}
		raw, err = extractDocxMarkdown(data)
	case ".pdf":
		if !bytes.Contains(data[:min(len(data), 1024)], []byte("%PDF-")) {
			return "", ErrUnsupportedDocType
		}
		raw, err = extractPDFMarkdown(data)
	default:
		return "", ErrUnsupportedDocType
	}
	if err != nil {
		return "", err
	}

	compact := compactMarkdown(raw, MaxExtractedMarkdownChars)
	if strings.TrimSpace(compact) == "" {
		return "", ErrEmptyDocumentText
	}
	return compact, nil
}

// extractDocxMarkdown reads word/document.xml from a DOCX zip archive and emits
// clean Markdown headings, bullet lists, and paragraphs.
func extractDocxMarkdown(data []byte) (string, error) {
	zr, err := zip.NewReader(bytes.NewReader(data), int64(len(data)))
	if err != nil {
		return "", ErrUnsupportedDocType
	}

	var docFile *zip.File
	for _, f := range zr.File {
		if f.Name == "word/document.xml" {
			docFile = f
			break
		}
	}
	if docFile == nil {
		return "", ErrEmptyDocumentText
	}

	rc, err := docFile.Open()
	if err != nil {
		return "", err
	}
	defer rc.Close()

	// Cap XML read to guard against zip bombs.
	limited := io.LimitReader(rc, MaxDocumentBytes*4)
	decoder := xml.NewDecoder(limited)

	var out strings.Builder
	var inParagraph bool
	var isListItem bool
	var headingLevel int
	var paraBuf strings.Builder

	flushParagraph := func() {
		text := normalizeInlineWhitespace(paraBuf.String())
		paraBuf.Reset()
		if text == "" {
			return
		}
		if headingLevel > 0 {
			if headingLevel > 3 {
				headingLevel = 3
			}
			out.WriteString(strings.Repeat("#", headingLevel))
			out.WriteByte(' ')
			out.WriteString(text)
			out.WriteString("\n\n")
		} else if isListItem {
			out.WriteString("- ")
			out.WriteString(text)
			out.WriteByte('\n')
		} else {
			out.WriteString(text)
			out.WriteString("\n\n")
		}
	}

	for {
		tok, err := decoder.Token()
		if errors.Is(err, io.EOF) {
			break
		}
		if err != nil {
			return "", err
		}

		switch t := tok.(type) {
		case xml.StartElement:
			switch t.Name.Local {
			case "p":
				inParagraph = true
				isListItem = false
				headingLevel = 0
				paraBuf.Reset()
			case "pStyle":
				if inParagraph {
					for _, attr := range t.Attr {
						if attr.Name.Local == "val" {
							headingLevel = parseHeadingLevel(attr.Value)
						}
					}
				}
			case "numPr":
				if inParagraph {
					isListItem = true
				}
			case "tab":
				if inParagraph {
					paraBuf.WriteByte(' ')
				}
			case "br":
				if inParagraph {
					paraBuf.WriteByte('\n')
				}
			case "t":
				if inParagraph {
					var text string
					if err := decoder.DecodeElement(&text, &t); err == nil {
						paraBuf.WriteString(text)
					}
				}
			}
		case xml.EndElement:
			if t.Name.Local == "p" && inParagraph {
				flushParagraph()
				inParagraph = false
			}
		}
	}

	return out.String(), nil
}

func parseHeadingLevel(style string) int {
	lower := strings.ToLower(strings.TrimSpace(style))
	if lower == "title" {
		return 1
	}
	if strings.HasPrefix(lower, "heading") {
		rest := strings.TrimSpace(strings.TrimPrefix(lower, "heading"))
		if n, err := strconv.Atoi(rest); err == nil && n >= 1 {
			return n
		}
		return 2
	}
	return 0
}

var streamPattern = regexp.MustCompile(`(?s)stream\r?\n(.*?)\r?\nendstream`)

// extractPDFMarkdown extracts readable text from uncompressed and FlateDecode
// PDF content streams and formats it as compact Markdown.
func extractPDFMarkdown(data []byte) (string, error) {
	matches := streamPattern.FindAllSubmatch(data, -1)
	var out strings.Builder

	for _, match := range matches {
		if len(match) < 2 {
			continue
		}
		rawStream := match[1]
		content := rawStream
		if inflated, ok := tryInflate(rawStream); ok {
			content = inflated
		}
		if !bytes.Contains(content, []byte("BT")) {
			continue
		}
		text := extractTextOperators(content)
		if text != "" {
			out.WriteString(text)
			out.WriteString("\n\n")
		}
	}

	// Fallback: some simple PDFs have uncompressed BT..ET outside standard stream delimiters.
	if out.Len() == 0 && bytes.Contains(data, []byte("BT")) {
		out.WriteString(extractTextOperators(data))
	}

	return formatPlainTextAsMarkdown(out.String()), nil
}

func tryInflate(raw []byte) ([]byte, bool) {
	r, err := zlib.NewReader(bytes.NewReader(raw))
	if err != nil {
		return nil, false
	}
	defer r.Close()
	inflated, err := io.ReadAll(io.LimitReader(r, MaxDocumentBytes*2))
	if err != nil || len(inflated) == 0 {
		return nil, false
	}
	return inflated, true
}

// extractTextOperators scans PDF BT..ET blocks for Tj, TJ, ' and " text
// operators and decodes literal (...) and hex <...> PDF strings.
func extractTextOperators(content []byte) string {
	var out strings.Builder
	n := len(content)
	i := 0
	inText := false

	for i < n {
		// Detect BT / ET boundaries.
		if !inText {
			idx := bytes.Index(content[i:], []byte("BT"))
			if idx < 0 {
				break
			}
			pos := i + idx
			if isPDFTokenBoundary(content, pos, 2) {
				inText = true
				i = pos + 2
				continue
			}
			i = pos + 2
			continue
		}

		if content[i] == 'E' && i+1 < n && content[i+1] == 'T' && isPDFTokenBoundary(content, i, 2) {
			inText = false
			out.WriteByte('\n')
			i += 2
			continue
		}

		// Line movement operators: T*, Td, TD -> newline separation.
		if content[i] == 'T' && i+1 < n && (content[i+1] == '*' || content[i+1] == 'd' || content[i+1] == 'D') && isPDFTokenBoundary(content, i, 2) {
			out.WriteByte('\n')
			i += 2
			continue
		}

		switch content[i] {
		case '(':
			s, next := readPDFLiteralString(content, i)
			if s != "" {
				out.WriteString(s)
			}
			i = next
		case '<':
			if i+1 < n && content[i+1] == '<' {
				i += 2
				continue
			}
			s, next := readPDFHexString(content, i)
			if s != "" {
				out.WriteString(s)
			}
			i = next
		case '[':
			s, next := readPDFTextArray(content, i)
			if s != "" {
				out.WriteString(s)
			}
			i = next
		default:
			i++
		}
	}

	return out.String()
}

func isPDFTokenBoundary(b []byte, pos, length int) bool {
	if pos > 0 && !isPDFDelimiter(b[pos-1]) {
		return false
	}
	end := pos + length
	if end < len(b) && !isPDFDelimiter(b[end]) {
		return false
	}
	return true
}

func isPDFDelimiter(c byte) bool {
	switch c {
	case ' ', '\t', '\r', '\n', '\f', 0, '(', ')', '<', '>', '[', ']', '{', '}', '/', '%':
		return true
	default:
		return false
	}
}

func readPDFLiteralString(b []byte, start int) (string, int) {
	var buf strings.Builder
	depth := 1
	i := start + 1
	for i < len(b) && depth > 0 {
		c := b[i]
		if c == '\\' && i+1 < len(b) {
			i++
			switch b[i] {
			case 'n':
				buf.WriteByte('\n')
			case 'r':
				buf.WriteByte('\r')
			case 't':
				buf.WriteByte('\t')
			case 'b', 'f':
				buf.WriteByte(' ')
			case '(', ')', '\\':
				buf.WriteByte(b[i])
			case '\r', '\n':
				// Line continuation.
			default:
				if b[i] >= '0' && b[i] <= '7' {
					val := int(b[i] - '0')
					for k := 0; k < 2 && i+1 < len(b) && b[i+1] >= '0' && b[i+1] <= '7'; k++ {
						i++
						val = val*8 + int(b[i]-'0')
					}
					if val >= 32 && val <= 126 {
						buf.WriteByte(byte(val))
					}
				} else {
					buf.WriteByte(b[i])
				}
			}
			i++
			continue
		}
		if c == '(' {
			depth++
			buf.WriteByte(c)
		} else if c == ')' {
			depth--
			if depth > 0 {
				buf.WriteByte(c)
			}
		} else if c >= 32 && c <= 126 || c == '\t' || c == '\n' {
			buf.WriteByte(c)
		}
		i++
	}
	return buf.String(), i
}

func readPDFHexString(b []byte, start int) (string, int) {
	end := bytes.IndexByte(b[start+1:], '>')
	if end < 0 {
		return "", len(b)
	}
	hexBytes := b[start+1 : start+1+end]
	next := start + 1 + end + 1

	var clean strings.Builder
	for _, c := range hexBytes {
		if (c >= '0' && c <= '9') || (c >= 'a' && c <= 'f') || (c >= 'A' && c <= 'F') {
			clean.WriteByte(c)
		}
	}
	s := clean.String()
	if len(s)%2 == 1 {
		s += "0"
	}

	var out strings.Builder
	for j := 0; j+1 < len(s); j += 2 {
		v, err := strconv.ParseUint(s[j:j+2], 16, 8)
		if err == nil && (v >= 32 && v <= 126 || v == '\n' || v == '\t') {
			out.WriteByte(byte(v))
		}
	}
	return out.String(), next
}

func readPDFTextArray(b []byte, start int) (string, int) {
	var out strings.Builder
	i := start + 1
	for i < len(b) && b[i] != ']' {
		switch b[i] {
		case '(':
			s, next := readPDFLiteralString(b, i)
			out.WriteString(s)
			i = next
		case '<':
			s, next := readPDFHexString(b, i)
			out.WriteString(s)
			i = next
		case '-', '0', '1', '2', '3', '4', '5', '6', '7', '8', '9':
			numStart := i
			i++
			for i < len(b) && ((b[i] >= '0' && b[i] <= '9') || b[i] == '.') {
				i++
			}
			// Large negative kerning in TJ arrays represents a word space.
			if v, err := strconv.ParseFloat(string(b[numStart:i]), 64); err == nil && v <= -180 {
				out.WriteByte(' ')
			}
		default:
			i++
		}
	}
	if i < len(b) && b[i] == ']' {
		i++
	}
	return out.String(), i
}

var numberedHeadingPattern = regexp.MustCompile(`^\d+(\.\d+)*\.?\s+\S`)

func formatPlainTextAsMarkdown(text string) string {
	lines := strings.Split(strings.ReplaceAll(text, "\r\n", "\n"), "\n")
	var out strings.Builder
	for _, raw := range lines {
		line := normalizeInlineWhitespace(raw)
		if line == "" {
			continue
		}
		// Skip isolated page numbers.
		if _, err := strconv.Atoi(line); err == nil && len(line) <= 4 {
			continue
		}
		// Convert common bullet glyphs into Markdown list items.
		if strings.HasPrefix(line, "• ") || strings.HasPrefix(line, "▪ ") || strings.HasPrefix(line, "◦ ") {
			trimmed := strings.TrimSpace(line[len("• "):])
			out.WriteString("- ")
			out.WriteString(trimmed)
			out.WriteByte('\n')
			continue
		}
		if numberedHeadingPattern.MatchString(line) && len(line) <= 80 {
			out.WriteString("## ")
			out.WriteString(line)
			out.WriteString("\n\n")
			continue
		}
		out.WriteString(line)
		out.WriteByte('\n')
	}
	return out.String()
}

func normalizeInlineWhitespace(s string) string {
	var buf strings.Builder
	prevSpace := false
	for _, r := range s {
		if !unicode.IsPrint(r) && r != '\t' && r != '\n' {
			continue
		}
		if unicode.IsSpace(r) {
			if !prevSpace {
				buf.WriteByte(' ')
				prevSpace = true
			}
			continue
		}
		buf.WriteRune(r)
		prevSpace = false
	}
	return strings.TrimSpace(buf.String())
}

// compactMarkdown collapses extra blank lines, strips noise, and caps total
// length cleanly at a line boundary so LLM token usage stays low.
func compactMarkdown(md string, maxChars int) string {
	lines := strings.Split(strings.ReplaceAll(md, "\r\n", "\n"), "\n")
	var cleaned []string
	prevBlank := true
	for _, line := range lines {
		trimmed := strings.TrimSpace(line)
		if trimmed == "" {
			if !prevBlank {
				cleaned = append(cleaned, "")
				prevBlank = true
			}
			continue
		}
		cleaned = append(cleaned, trimmed)
		prevBlank = false
	}
	joined := strings.TrimSpace(strings.Join(cleaned, "\n"))
	if len(joined) <= maxChars {
		return joined
	}
	cut := joined[:maxChars]
	if nl := strings.LastIndex(cut, "\n"); nl > maxChars/2 {
		cut = cut[:nl]
	}
	return strings.TrimSpace(cut) + "\n\n[Truncated for token efficiency]"
}
