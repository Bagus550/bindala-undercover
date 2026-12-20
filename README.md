# Bindala Undercover

**Bindala Undercover** adalah game sosial deduksi (*Pass & Play*) berbasis **Flutter** yang dimainkan secara luring menggunakan satu perangkat secara bergiliran. Proyek ini dibangun dengan pendekatan **Clean Architecture** dan state management **BLoC/Cubit**.

---

## 1. Gambaran Umum Fitur

* **Pass & Play Lobby:**
  * Penambahan dan penghapusan daftar pemain secara dinamis (minimal 3 pemain).
  * **Recent Players Cache:** Riwayat nama pemain disimpan secara lokal menggunakan `shared_preferences` (`RecentPlayersStorage`) dengan deduplikasi *case-insensitive* dan batas 15 nama terakhir.
  * Pengaturan komposisi peran: jumlah **Undercover** dan **Mr. White** dengan perhitungan otomatis jumlah **Civilian** (minimal 1).
  * Toggle **Timer Diskusi** (aktif: `02:00` per ronde, nonaktif: diskusi bebas).
  * **Paket Kata Rahasia Dinamis:** Kategori kata diambil langsung dari aset JSON (`assets/words/classic_id.json`), tidak di-hardcode di UI.
* **Role & Word Reveal (`RevealPage`):**
  * Pembagian kata rahasia secara bergiliran dengan kartu tertutup/terbuka.
  * Badge peran dengan kontras warna berbasis *soft tint* (`withValues(alpha: 0.14)`) dan border tipis agar tetap terbaca jelas pada semua peran.
* **Diskusi & Giliran (`DiscussionPage`):**
  * Animasi transisi saat berpindah giliran pemain (`AnimatedSwitcher` dengan `ValueKey` unik per ronde, urutan giliran, dan ID pemain).
  * Timer otomatis berjalan saat memasuki ronde jika mode timer aktif, tetap dapat di-*pause*/*resume*, dan disembunyikan sepenuhnya jika mode timer nonaktif.
* **Voting & Eliminasi (`VotingPage` & `EliminationRevealPage`):**
  * Voting pemain dengan dukungan *tie/skip* maupun eliminasi langsung.
  * Layar pengungkapan peran bergaya *Among Us* (`EliminationRevealPage`) dengan animasi *fade*, *scale*, dan *slide* sebelum melanjutkan ke fase berikutnya.
* **Tebakan Mr. White (`MrWhiteGuessPage`):**
  * Jika Mr. White tereliminasi, pemain mendapat kesempatan terakhir untuk menebak kata rahasia Civilian.
* **Laporan Akhir (`RoundReportPage`):**
  * Menampilkan pemenang, peran seluruh pemain, serta opsi *rematch* atau kembali ke lobby.

---

## 2. Arsitektur & Struktur Proyek

```text
lib/
├── core/
│   ├── error/
│   │   └── failures.dart
│   ├── theme/
│   │   ├── app_colors.dart
│   │   ├── app_motion.dart
│   │   ├── app_radii.dart
│   │   ├── app_spacing.dart
│   │   ├── app_theme.dart
│   │   └── app_typography.dart
│   └── usecase/
│       └── usecase.dart
├── features/
│   └── game/
│       ├── data/
│       │   ├── datasources/
│       │   │   ├── local_word_datasource.dart
│       │   │   └── recent_players_storage.dart
│       │   ├── models/
│       │   │   └── word_pair_model.dart
│       │   └── repositories/
│       │       └── word_repository_impl.dart
│       ├── domain/
│       │   ├── entities/
│       │   │   ├── player.dart
│       │   │   ├── role_type.dart
│       │   │   ├── round_phase.dart
│       │   │   ├── vote_result.dart
│       │   │   └── word_pair.dart
│       │   ├── repositories/
│       │   │   └── word_repository.dart
│       │   ├── rules/
│       │   │   ├── classic_mode_rule.dart
│       │   │   └── game_mode_rule.dart
│       │   └── usecases/
│       │       ├── eliminate_player_usecase.dart
│       │       ├── resolve_mr_white_guess_usecase.dart
│       │       ├── start_game_usecase.dart
│       │       └── submit_votes_usecase.dart
│       └── presentation/
│           ├── bloc/
│           │   ├── game_cubit.dart
│           │   └── game_state.dart
│           ├── pages/
│           │   ├── discussion_page.dart
│           │   ├── elimination_reveal_page.dart
│           │   ├── how_to_play_page.dart
│           │   ├── lobby_page.dart
│           │   ├── mr_white_guess_page.dart
│           │   ├── reveal_page.dart
│           │   ├── round_report_page.dart
│           │   └── voting_page.dart
│           └── widgets/
│               ├── game_page_header.dart
│               ├── player_avatar.dart
│               ├── role_badge.dart
│               └── sticky_action_bar.dart
└── main.dart
```

---

## 3. Alur State (`RoundPhase`)

Transisi antar-halaman dikelola terpusat di `GameFlowHost` (`lib/main.dart`) menggunakan `AnimatedSwitcher`:

1. `lobby` → `LobbyPage`
2. `reveal` → `RevealPage`
3. `discussion` → `DiscussionPage`
4. `voting` → `VotingPage`
5. `eliminationReveal` → `EliminationRevealPage`
6. `mrWhiteGuess` → `MrWhiteGuessPage` *(hanya jika pemain yang tereliminasi adalah Mr. White)*
7. `gameOver` → `RoundReportPage`

---

## 4. Manajemen Paket Kata (JSON)

Sumber data utama kata berada di `assets/words/classic_id.json` (saat ini berisi **156 pasangan kata** dalam **8 kategori**):

* Makanan & Minuman
* Tempat Populer
* Profesi & Hobi
* Benda Sehari-hari
* Hewan & Alam
* Transportasi & Teknologi
* Olahraga & Hiburan
* Pendidikan & Kehidupan

### Format JSON

```json
{
  "pairs": [
    {
      "id": "pair_001",
      "category": "Makanan & Minuman",
      "civilian": "Kopi Tubruk",
      "undercover": "Es Kopi Susu"
    }
  ]
}
```

### Menambah Kata atau Kategori Baru

1. Tambahkan objek baru ke array `"pairs"` di `assets/words/classic_id.json` dengan `id` yang unik.
2. `WordRepositoryImpl.getCategories()` akan otomatis membaca, mem-trim, dan mendeduplikasi nama kategori.
3. `GameCubit.loadCategories()` memperbarui `availableCategories` di `GameState`, sehingga `ChoiceChip` di `LobbyPage` otomatis ikut tanpa mengubah kode UI.

---

## 5. Dependensi & Konfigurasi Utama

* **State Management:** `flutter_bloc`
* **Local Cache:** `shared_preferences` (untuk `RecentPlayersStorage`)
* **UI Package:** `package:material_ui/material_ui.dart`
* **Launcher Icon:** `flutter_launcher_icons` *(opsional di `dev_dependencies`)*

### Catatan Build & Troubleshooting

* **Hot Reload vs Full Restart:** Setelah mengubah field pada `GameState` atau menambahkan plugin native (seperti `shared_preferences`), lakukan *full restart* (`flutter clean && flutter pub get && flutter run`), bukan sekadar *Hot Reload*.
* **Error AAPT2 / `appcompat-1.1.0` saat Release Build:** Hentikan Gradle daemon (`gradlew.bat --stop`), bersihkan folder `android/.gradle` dan cache transform yang bermasalah di `.gradle/caches/`, lalu jalankan `flutter clean && flutter pub get && flutter build apk --release`.
* **Konvensi Nama File:** Gunakan `lower_case_with_underscores` (contoh: `elimination_reveal_page.dart`).

---

## 6. Perintah Pengembangan

```bash
# Install dependensi
flutter pub get

# Jalankan aplikasi (debug)
flutter run

# Generate icon aplikasi (jika menggunakan flutter_launcher_icons)
dart run flutter_launcher_icons

# Build APK release
flutter build apk --release
```