package docparse

import (
	"archive/zip"
	"bytes"
	"compress/zlib"
	"errors"
	"strings"
	"testing"
)

func buildTestDocx(t *testing.T, documentXML string) []byte {
	t.Helper()
	var buf bytes.Buffer
	zw := zip.NewWriter(&buf)
	w, err := zw.Create("word/document.xml")
	if err != nil {
		t.Fatalf("create zip entry: %v", err)
	}
	if _, err := w.Write([]byte(documentXML)); err != nil {
		t.Fatalf("write zip entry: %v", err)
	}
	if err := zw.Close(); err != nil {
		t.Fatalf("close zip: %v", err)
	}
	return buf.Bytes()
}

func buildTestPDF(t *testing.T, streamBody string, compress bool) []byte {
	t.Helper()
	payload := []byte(streamBody)
	if compress {
		var zbuf bytes.Buffer
		zw := zlib.NewWriter(&zbuf)
		if _, err := zw.Write(payload); err != nil {
			t.Fatalf("zlib write: %v", err)
		}
		if err := zw.Close(); err != nil {
			t.Fatalf("zlib close: %v", err)
		}
		payload = zbuf.Bytes()
	}
	var pdf bytes.Buffer
	pdf.WriteString("%PDF-1.4\n1 0 obj\n<< /Length 0 >>\nstream\n")
	pdf.Write(payload)
	pdf.WriteString("\nendstream\nendobj\n%%EOF")
	return pdf.Bytes()
}

func TestExtractDocumentMarkdown_Docx(t *testing.T) {
	xml := `<?xml version="1.0" encoding="UTF-8"?>
<w:document xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main">
  <w:body>
    <w:p><w:pPr><w:pStyle w:val="Heading1"/></w:pPr><w:r><w:t>Go Concurrency</w:t></w:r></w:p>
    <w:p><w:pPr><w:numPr/></w:pPr><w:r><w:t>Goroutines are lightweight threads</w:t></w:r></w:p>
    <w:p><w:r><w:t>Channels synchronize memory access.</w:t></w:r></w:p>
  </w:body>
</w:document>`

	md, err := ExtractDocumentMarkdown("notes.docx", buildTestDocx(t, xml))
	if err != nil {
		t.Fatalf("unexpected error: %v", err)
	}
	if !strings.Contains(md, "# Go Concurrency") {
		t.Fatalf("expected markdown heading, got:\n%s", md)
	}
	if !strings.Contains(md, "- Goroutines are lightweight threads") {
		t.Fatalf("expected bullet list item, got:\n%s", md)
	}
	if !strings.Contains(md, "Channels synchronize memory access.") {
		t.Fatalf("expected paragraph text, got:\n%s", md)
	}
}

func TestExtractDocumentMarkdown_CompressedPDF(t *testing.T) {
	pdf := buildTestPDF(t, "BT (1. Introduction) Tj T* (Focus on deep work) Tj ET", true)
	md, err := ExtractDocumentMarkdown("guide.pdf", pdf)
	if err != nil {
		t.Fatalf("unexpected error: %v", err)
	}
	if !strings.Contains(md, "## 1. Introduction") {
		t.Fatalf("expected heading from PDF, got:\n%s", md)
	}
	if !strings.Contains(md, "Focus on deep work") {
		t.Fatalf("expected body text from PDF, got:\n%s", md)
	}
}

func TestExtractDocumentMarkdown_RejectsOversizedAndUnsupported(t *testing.T) {
	oversized := make([]byte, MaxDocumentBytes+1)
	if _, err := ExtractDocumentMarkdown("big.pdf", oversized); !errors.Is(err, ErrFileTooLarge) {
		t.Fatalf("expected ErrFileTooLarge, got %v", err)
	}
	if _, err := ExtractDocumentMarkdown("image.png", []byte("not a doc")); !errors.Is(err, ErrUnsupportedDocType) {
		t.Fatalf("expected ErrUnsupportedDocType, got %v", err)
	}
}
