# All Scripts — Instalasi Package

Kumpulan skrip *one-shot* untuk memasang aplikasi/tool secara otomatis di berbagai
versi Ubuntu (20.04 / 22.04 / 24.04 / 24.10+, termasuk turunan Debian).

Skrip dibuat agar bisa dijalankan langsung dengan satu perintah (`curl … | bash`)
maupun setelah clone repo ini.

## Isi

| Skrip | Fungsi |
|-------|--------|
| `scripts/install-hermes.sh` | Memasang **Hermes Agent** (Nous Research) — AI agent framework. |
| `scripts/install-hotclip.sh` | Memasang **HotClip** — tool AI lokal untuk memotong video panjang / rekaman live jadi klip vertikal 9:16. |

## Dokumentasi

- [`docs/hotclip-ai-lokal-vs-provider.md`](docs/hotclip-ai-lokal-vs-provider.md) — cara
  memakai HotClip dengan **AI lokal (Ollama)** atau **provider cloud** (OpenAI/DeepSeek/
  OpenRouter/Gemini), lengkap dengan rekomendasi model untuk tiap skenario.

---

## Cara pakai (umum)

### Opsi A — langsung via curl (tanpa clone)

```bash
# Hermes Agent
curl -fsSL https://raw.githubusercontent.com/MochamadAbdulRouf/-all-scripts-installasi-package/main/scripts/install-hermes.sh | bash

# HotClip
curl -fsSL https://raw.githubusercontent.com/MochamadAbdulRouf/-all-scripts-installasi-package/main/scripts/install-hotclip.sh | bash
```

### Opsi B — clone repo dulu

```bash
git clone https://github.com/MochamadAbdulRouf/-all-scripts-installasi-package.git
cd all-scripts-installasi-package
chmod +x scripts/*.sh
./scripts/install-hermes.sh
./scripts/install-hotclip.sh
```

> Jalankan sebagai user biasa (bukan root). Skrip akan memakai `sudo` saat perlu.

---

## 1. Hermes Agent (`install-hermes.sh`)

Memasang Hermes Agent di Ubuntu/Debian: mendeteksi versi OS, memasang prasyarat
(`curl`, `git`, `build-essential`), lalu menjalankan installer resmi Nous Research
(bootstrap uv + Python, dependensi, dan launcher `hermes`).

### Konfigurasi opsional (env var)

| Variabel | Default | Keterangan |
|----------|---------|------------|
| `HERMES_INSTALL_CHANNEL` | `stable` | `stable` (rilis terbaru) atau `main` (tiap commit). |
| `HERMES_HOME` | `~/.hermes` | Lokasi data Hermes. |
| `SKIP_PREREQS` | `0` | Set `1` untuk melewati pemasangan paket apt. |

### Contoh

```bash
HERMES_INSTALL_CHANNEL=main ./scripts/install-hermes.sh
```

### Setelah instalasi

```bash
hermes            # mulai chat interaktif (run pertama membuka setup)
hermes setup      # pilih model + provider
hermes doctor     # cek kesehatan instalasi
hermes chat -q "hello"
```

Dokumentasi resmi: https://hermes-agent.nousresearch.com/docs/

---

## 2. HotClip (`install-hotclip.sh`)

Memasang HotClip (https://github.com/xixihhhh/hotclip.git) di Ubuntu/Debian:

1. Prasyarat dasar (`git`, `curl`, `build-essential`).
2. **Node.js** (NodeSource) + **pnpm** (via corepack).
3. Clone / update repo HotClip.
4. `pnpm install` untuk dependensi JS.
5. **Approve build scripts** (`ffmpeg-static`, `ffprobe`, `onnxruntime`, `esbuild`) —
   pnpm 12 memblokir postinstall secara default; tanpa langkah ini ffmpeg/ffprobe tidak terpasang.
6. `pnpm cli doctor` untuk verifikasi ffmpeg / model / LLM / disk.

### Konfigurasi opsional (env var)

| Variabel | Default | Keterangan |
|----------|---------|------------|
| `HOTCLIP_DIR` | `~/hotclip` | Lokasi clone repo. |
| `HOTCLIP_BRANCH` | `main` | Branch yang dipakai. |
| `NODE_MAJOR` | `22` | Versi mayor NodeSource. |
| `SKIP_PREREQS` | `0` | Set `1` untuk melewati apt. |
| `HOTCLIP_SKIP_DOCTOR` | `0` | Set `1` untuk melewati `doctor`. |

### Konfigurasi LLM (wajib untuk `highlights` & `clip`)

Transkrip (`transcribe`) jalan tanpa LLM. Untuk deteksi爆点 dan produksi klip,
set endpoint OpenAI-compatible:

```bash
export HOTCLIP_LLM_BASE_URL=http://localhost:11434/v1   # Ollama lokal, tanpa key
export HOTCLIP_LLM_MODEL=qwen3:8b
# endpoint cloud juga butuh:
export HOTCLIP_LLM_API_KEY=sk-...
```

### Cara pakai HotClip

```bash
cd ~/hotclip

pnpm cli transcribe <video>                 # transkripsi lokal per-kata (di-cache)
pnpm cli highlights <video> --json          # kandidat爆点 dari AI (review dulu)
pnpm cli clip <video> --out <dir> --json    # full: transkripsi -> deteksi -> ekspor + QA
pnpm cli doctor [--download]                # cek env; --download pra-unduh model
```

Output per klip: satu `.mp4` + cover `.jpg` + `.post.txt` (teks publish) + `clips.json`
(berisi `render` dan `qa`: pass/warn — black frame, silence, loudness, kata berisiko platform).

> Catatan disk: model inti ~1.5GB. Pastikan ruang disk cukup sebelum `doctor --download`.

---

## Prasyarat sistem

- Ubuntu 20.04+ / Debian (64-bit).
- User dengan akses `sudo`.
- Koneksi internet.

## Lisensi

Skrip: bebas dipakai. Aplikasi yang dipasang mengikuti lisensi masing-masing
(Hermes Agent: MIT; HotClip: AGPL-3.0).