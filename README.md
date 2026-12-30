# Siapa Ingin Jadi Milyarder

Game kuis Godot 4.8 berbahasa Indonesia dengan 50 bank soal (mudah, sedang, sulit, sangat sulit), 10 soal acak per permainan, timer, lifeline (50:50, Tanya Penonton, Telepon Teman), checkpoint hadiah, dan jackpot Rp 1.000.000.000.

## Main di Browser

https://ade-ridwan.github.io/siapa-ingin-jadi-jutawan/

Bisa dimainkan di HP maupun desktop. Gunakan tombol **FULLSCREEN** di pojok kanan atas menu / atas area permainan. Di HP, mode lanskap disarankan.

> **Sekali saja saat repo baru:** buka **Settings → Pages**, lalu pada **Build and deployment → Source** pilih **GitHub Actions**. Setelah itu setiap push ke `main` otomatis deploy lewat workflow.

## Menjalankan Lokal

- Buka `project.godot` dengan Godot 4.8, tekan F5.
- Atau jalankan langsung: `godot --path .`

## Export Web (HTML5)

Prasyarat: Godot 4.8 + export templates 4.8 (`web_nothreads_release.zip`).

```bash
godot --headless --path . --import
godot --headless --path . --export-release "Web" build/web/index.html
```

Hasil ada di `build/web/`. Jalankan server lokal untuk mencoba:

```bash
python3 -m http.server 8080 --directory build/web
```

Lalu buka `http://localhost:8080`.

## Deploy GitHub Pages

Workflow `.github/workflows/deploy-pages.yml` otomatis mengunduh Godot 4.8 + template web, meng-export preset **Web**, lalu deploy ke GitHub Pages setiap push ke branch `main`. Di repo GitHub, pastikan **Settings → Pages → Source** memakai **GitHub Actions**.

## Kontrol

- Pilih jawaban dengan klik/sentuh.
- Timer 15 detik per soal; waktu habis = kalah dan hadiah turun ke checkpoint terakhir.
- Setelah jawaban benar: pilih **LANJUT** atau **BERHENTI** (ambil hadiah saat ini).
- Checkpoint aman: soal 3 (Rp 10 jt), soal 6 (Rp 100 jt), soal 9 (Rp 500 jt).
- Lifeline: 50:50, Tanya Penonton, Telepon Teman — masing-masing sekali per permainan.
- Setelah selesai (menang/kalah/berhenti) klik **MAIN LAGI** untuk ronde acak baru.
