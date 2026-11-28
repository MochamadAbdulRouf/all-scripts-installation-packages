# Panduan HotClip — AI Lokal vs Provider Cloud

HotClip adalah tool AI lokal untuk memotong video panjang / rekaman live menjadi
klip pendek vertikal 9:16: transkripsi per-kata, deteksi爆点 (highlight) oleh LLM,
reframe otomatis, caption karaoke, sampai laporan QA render.

Bagian yang butuh LLM hanya **`highlights`** dan **`clip`**. Transkripsi
(`transcribe`) sepenuhnya lokal dan tidak butuh LLM.

LLM diatur lewat 3 environment variable (endpoint OpenAI-compatible):

| Variabel | Wajib | Contoh |
|----------|-------|--------|
| `HOTCLIP_LLM_BASE_URL` | ya | `http://localhost:11434/v1` (Ollama) atau `https://api.openai.com/v1` |
| `HOTCLIP_LLM_MODEL` | ya | `qwen3:8b`, `gpt-4o-mini`, `deepseek-chat`, … |
| `HOTCLIP_LLM_API_KEY` | hanya cloud | `sk-...` (kosongkan untuk Ollama lokal) |

> LLM hanya menerima **teks transkrip**, tidak pernah menerima media/video.

---

## Opsi A — AI Lokal (Ollama, gratis & offline)

Paling direkomendasikan untuk privasi & biaya nol. Butuh GPU/CPU yang cukup.

### 1. Pasang Ollama

```bash
curl -fsSL https://ollama.com/install.sh | sh
ollama serve &          # jalankan server (background)
```

### 2. Unduh model (rekomendasi di bawah)

```bash
ollama pull qwen3:8b
```

### 3. Set environment & jalankan

```bash
export HOTCLIP_LLM_BASE_URL=http://localhost:11434/v1
export HOTCLIP_LLM_MODEL=qwen3:8b
# HOTCLIP_LLM_API_KEY tidak perlu untuk Ollama

cd ~/hotclip
pnpm cli doctor          # pastikan LLM tersambung
pnpm cli highlights video.mp4 --json
```

### Rekomendasi model lokal (Ollama)

| Model | Ukuran | Kegunaan | Catatan |
|-------|--------|----------|---------|
| `qwen3:8b` | ~5GB | **Default terbaik** — dipakai contoh resmi HotClip | Keseimbangan kualitas & kecepatan; mendukung thinking-mode (sudah ditangani HotClip). |
| `qwen3:4b` / `qwen3.5:4b` | ~2.5GB | Mesin hemat / GPU kecil | `qwen3.5:4b` juga dipakai sebagai model **vision** bawaan (teks + contact sheet). |
| `qwen2.5:7b` | ~4.5GB | Alternatif ringan & cepat | Bahasa Indonesia cukup baik. |
| `llama3.1:8b` | ~5GB | Umum / multibahasa | Solid tapi sedikit di bawah qwen3 untuk tugas ranking. |

Rekomendasi: **qwen3:8b** untuk kualitas; turun ke **qwen3:4b** bila RAM/VRAM terbatas
(<8GB). Model vision opsional (untuk sinyal visual) bisa pakai `qwen3.5:4b` yang sama.

---

## Opsi B — Provider Cloud (OpenAI-compatible)

Pakai endpoint cloud mana pun yang kompatibel OpenAI. Kualitas tertinggi, tanpa beban
lokal, tapi berbayar & mengirim teks transkrip ke provider.

### OpenAI

```bash
export HOTCLIP_LLM_BASE_URL=https://api.openai.com/v1
export HOTCLIP_LLM_MODEL=gpt-4o-mini
export HOTCLIP_LLM_API_KEY=sk-...
```

### DeepSeek (hemat, kuat untuk ranking)

```bash
export HOTCLIP_LLM_BASE_URL=https://api.deepseek.com/v1
export HOTCLIP_LLM_MODEL=deepseek-chat
export HOTCLIP_LLM_API_KEY=sk-...
```

### OpenRouter (satu key, banyak model)

```bash
export HOTCLIP_LLM_BASE_URL=https://openrouter.ai/api/v1
export HOTCLIP_LLM_MODEL=deepseek/deepseek-chat   # atau anthropic/claude-3.5-haiku, dll.
export HOTCLIP_LLM_API_KEY=sk-or-...
```

### Gemini (Google, OpenAI-compat endpoint)

```bash
export HOTCLIP_LLM_BASE_URL=https://generativelanguage.googleapis.com/v1beta/openai
export HOTCLIP_LLM_MODEL=gemini-2.0-flash
export HOTCLIP_LLM_API_KEY=...
```

### Rekomendasi model cloud

| Model | Provider | Kegunaan | Catatan |
|-------|----------|----------|---------|
| `gpt-4o-mini` | OpenAI | **Seimbang / default awan** | Murah, cepat, cukup untuk deteksi爆点. |
| `deepseek-chat` | DeepSeek / OpenRouter | **Paling hemat** | Kualitas ranking bagus, biaya rendah. |
| `gemini-2.0-flash` | Google | Cepat & murah | Context besar, cocok transkrip panjang. |
| `anthropic/claude-3.5-haiku` | OpenRouter | Ringan & andal | Alternatif hemat via OpenRouter. |
| `gpt-4o` | OpenAI | Kualitas tertinggi | Lebih mahal; untuk hasil terbaik. |

---

## Model Vision (opsional — sinyal visual)

Selain LLM teks, HotClip bisa memakai model **vision** untuk: (1) menemukan momen
visual yang tak terlihat di transkrip (ekspresi, aksi, tontonan), (2) mereview frame
kandidat terpilih. Bawaan fresh-install memakai Ollama `qwen3.5:4b` (satu model untuk
teks + contact sheet). Endpoint yang tidak tersedia akan dilewati otomatis tanpa
memblokir deteksi teks.

- Lokal: cukup `ollama pull qwen3.5:4b` (gratis).
- Cloud: isi API key vision di setelan (desktop) — key tidak pernah disimpan ke cache.

---

## Verifikasi & alur kerja

```bash
cd ~/hotclip
pnpm cli doctor                       # cek ffmpeg, model, koneksi LLM, disk
pnpm cli transcribe video.mp4         # transkripsi lokal (di-cache)
pnpm cli highlights video.mp4 --json  # kandidat爆点 (review dulu)
pnpm cli clip video.mp4 --out ./out   # full: transkripsi → deteksi → ekspor + QA
```

Output tiap klip: `.mp4` + cover `.jpg` + `.post.txt` (teks publish) + `clips.json`
(`render` + `qa`: pass/warn — black frame, silence, loudness, kata berisiko platform).

### Tips memilih
- **Privasi / offline / gratis** → Ollama `qwen3:8b`.
- **Kualitas tertinggi** → cloud `gpt-4o` atau `deepseek-chat`.
- **Hemat biaya** → `deepseek-chat` atau `gpt-4o-mini`.
- **Transkrip sangat panjang** → model context besar (`gemini-2.0-flash`).

### Catatan
- `transcribe` tidak butuh LLM sama sekali.
- Model inti (ASR/vision) diunduh otomatis saat pertama dipakai (~1.5GB); pastikan
  ruang disk cukup (`pnpm cli doctor` menampilkan sisa disk).
- Jangan pernah commit API key ke repo — simpan di environment variabel saja.