# Diff Viewer

Aplikasi macOS native (SwiftUI) untuk membandingkan dua teks secara berdampingan, dengan highlight perbedaan di dalam baris. Tanpa dependency: hanya Swift dan framework bawaan macOS.

![Diff Viewer](docs/screenshot.png)

## Fitur

- Tampilan side-by-side dengan nomor baris untuk kedua sisi.
- Highlight perbedaan dalam baris per **kata** atau per **karakter**.
- Tombol **Tukar A/B** dan penghitung jumlah baris yang berbeda.
- Baris yang hanya ada di satu sisi ditandai dengan area abu-abu di sisi lainnya.
- Teks yang di-paste tidak diubah macOS (smart quotes, dash, dan autocorrect dimatikan).
- File CRLF dan LF dianggap sama.
- Pintasan: `⌘↩` untuk Bandingkan.

## Kebutuhan

- macOS 13 atau lebih baru
- Xcode atau Command Line Tools (`xcode-select --install`)

## Build dan jalankan

Langsung dari source:

```sh
swift run
```

Atau bangun `DiffViewer.app` yang bisa diklik dua kali:

```sh
./make-app.sh
open DiffViewer.app
```

## Struktur

| File | Isi |
|---|---|
| `Sources/DiffViewer/Diff.swift` | Algoritma diff LCS, tokenizer kata/karakter, dan pembuat baris |
| `Sources/DiffViewer/App.swift` | UI SwiftUI dan editor teks berbasis `NSTextView` |
| `make-app.sh` | Build release dan bungkus menjadi `DiffViewer.app` |

## Batasan

- Diff memakai LCS dengan tabel `n × m`. Jika bagian yang berbeda lebih dari 16 juta sel, bagian itu ditampilkan sebagai hapus semua dan tambah semua, tanpa pencocokan baris per baris.
- Tema selalu terang.
