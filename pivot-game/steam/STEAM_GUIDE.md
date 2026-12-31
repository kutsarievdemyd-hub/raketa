# Як викласти Fragile Movers у Steam

Коротко: реєструєшся в Steamworks, платиш $100, заповнюєш податкові й банківські дані, робиш сторінку гри (тексти, скріншоти, трейлери, капсули з цієї папки), завантажуєш збірку гри й відправляєш на перевірку. Від оплати до релізу мінімум ~30 днів.

## 1. Акаунт Steamworks (1–3 дні + очікування)

1. Зайди на **partner.steamgames.com** зі своїм акаунтом Steam і натисни «Join Steamworks».
2. Заповни:
   - юридичну інформацію (можна як фізична особа / ФОП);
   - **податкову анкету**: для України це форма W-8BEN, без неї Valve утримує 30%;
   - **банківські реквізити**: рахунок у банку, що приймає SWIFT-перекази в доларах.
3. Пройди перевірку особи (паспорт).
4. Оплати **Steam Direct fee: $100 за одну гру**. Ці гроші Valve повертає, коли гра заробить $1000.
5. Після першої оплати **не можна випустити гру раніше, ніж через 30 днів**. Це правило Valve для нових розробників.

## 2. Створити гру (App)

Після оплати в Steamworks з'явиться нова гра з номером **App ID**. Там два розділи:
- **Store Page**: сторінка в магазині;
- **Builds / Depots**: файли гри.

## 3. Сторінка в магазині

Сторінка має бути опублікована як **«Coming Soon»** щонайменше за **2 тижні до релізу**, щоб люди додавали гру в бажане (wishlist). Що заповнити:

| Поле | Що є в цій папці |
|---|---|
| Header Capsule 920×430 | `store/header_capsule_920x430.png` |
| Small Capsule 462×174 | `store/small_capsule_462x174.png` |
| Main Capsule 1232×706 | `store/main_capsule_1232x706.png` |
| Vertical Capsule 748×896 | `store/vertical_capsule_748x896.png` |
| Page Background 1438×810 (необов'язково) | `store/page_background_1438x810.png` |
| Library Capsule 600×900 | `store/library_capsule_600x900.png` |
| Library Hero 3840×1240 (без тексту) | `store/library_hero_3840x1240.png` |
| Library Logo 1280×720 (прозорий PNG) | `store/library_logo_1280x720.png` |
| Community Icon 184×184 | `store/community_icon_184x184.png` |
| Скріншоти (мінімум 5, 1920×1080) | `screenshots/01…15` |
| Трейлери (MP4, 1920×1080) | `../trailer/trailer_islands.mp4` (першим), `../trailer/trailer_moving_day.mp4`, `../trailer/trailer_career.mp4` |

Ще треба:
- **Опис**: короткий (до 300 символів) і довгий. Чорновик короткого:
  > Carry a couch up nine flights of stairs with your friends. The elevator is broken. The client is watching. The truck tips over if you take corners too fast. Co-op physics chaos for 1–4 movers, 43 jobs by truck, boat, train and plane, zero training.
- **Теги**: Co-op, Online Co-Op, Physics, Funny, Comedy, First-Person, Casual, Simulation, Driving, Multiplayer.
- **Системні вимоги**:
  - Windows 10/11, 64-bit;
  - відеокарта з **Vulkan 1.2+**: це вимога рендера Forward+;
  - 4 ГБ RAM, 500 МБ на диску.
- **Анкета про контент** (Content Survey): насильства немає, мультяшні падіння.
- **Ціна**: для такої гри зазвичай $4.99–$9.99. Valve сама запропонує регіональні ціни.
- Натисни **«Submit for Review»**. Перевірка сторінки триває 3–5 робочих днів.

## 4. Збірка гри (Godot → .exe)

1. У Godot: **Editor → Manage Export Templates → Download and Install** (версія 4.8).
2. **Project → Export → Add… → Windows Desktop**:
   - Export Path: `build/windows/FragileMovers.exe`;
   - вимкни «Export With Debug»;
   - в «Application» задай іконку, назву компанії та версію.
3. **Export Project**. Вийде `FragileMovers.exe` і `FragileMovers.pck`, обидва файли потрібні.
4. Так само можна додати **Linux** (Steam Deck теж працює під Linux) і **macOS**. Для macOS потрібен підпис Apple, тому спочатку краще тільки Windows + Linux.

### Онлайн через Steam (дуже бажано)

Зараз друзі з'єднуються за IP. У Steam люди чекають кнопку **«Запросити друга»**. Для цього є безкоштовний плагін **GodotSteam** (godotsteam.com): він дає Steam-лобі, запрошення, досягнення й зв'язок без IP і без відкриття портів. Це окрема робота в коді (замінити ENet на Steam Networking у `net.gd`). Можу це зробити, коли буде App ID.

### Досягнення Steam

У грі вже є 36 трофеїв (`godot/scripts/achievements.gd`). У Steamworks → **Stats & Achievements** створи досягнення з тими самими API-назвами (`hired`, `banana`, `flip`, `modern_art`, `public_enemy`, `fired`, `five_star`, `not_a_scratch`, `speed`, `night_owl`, `regular`, `higgins_out`, `star_collector`, `small_business`, `career_mover`, `post_round`, `ghosts`, `swan`, `hot_stuff`, `world_tour`, `sea_legs`, `all_aboard`, `frequent_flyer`, `glug`, `window_shopping`, `grand_theft`, `busted`, `getaway`, `holy_cow`, `goose_chase`, `extra_seating`, `overqualified`, `sorry_granny`, `drive_through`, `deep_end`, `granny_claps`). Назви й описи бери з того ж файлу. Картинки 256×256 (кольорова й сіра) вже готові в `steam/achievements/` (`<id>.png` і `<id>_locked.png`, генерує `tools/make_achievement_icons.py`). Тоді з GodotSteam залишиться в `Achievements.unlock()` дописати один рядок `Steam.setAchievement(id)`.

## 5. Завантажити збірку (SteamPipe)

1. У Steamworks: **SteamPipe → Depots**. Там уже є depot з номером App ID + 1.
2. Завантаж **Steamworks SDK** (partner.steamgames.com → Downloads). У ньому є `tools/ContentBuilder`.
3. Поклади збірку в `ContentBuilder/content/windows/`.
4. Відредагуй `scripts/app_build_<AppID>.vdf` (App ID, depot, шлях до content). У depot-скрипті достатньо `"FileMapping" { "LocalPath" "*" "DepotPath" "." "recursive" "1" }`.
5. Запусти `builder/steamcmd.exe +login <логін> +run_app_build ..\scripts\app_build_<AppID>.vdf +quit`.
6. У Steamworks: **Builds →** вибери нову збірку **→ Set build live on branch: default**.
7. **Installation → General**: Launch Option `FragileMovers.exe`, OS Windows.

## 6. Перевірка збірки й реліз

1. **Release → Submit build for review**. Valve запускає гру й перевіряє, що вона стартує і відповідає сторінці. Це 3–5 робочих днів.
2. Коли обидві перевірки пройдені, минуло 30 днів від оплати, а сторінка «Coming Soon» висить 2+ тижні, натискаєш **Release**.
3. Корисно до релізу:
   - **Steam Next Fest**: безкоштовна демо-версія на тиждень, дає багато вішлістів;
   - кілька коротких кліпів у TikTok/Shorts з трейлерів (смішні моменти найкраще працюють);
   - сторінка в Discord для пошуку напарників.

## 7. Перед відправкою перевір

- [ ] Назва «Fragile Movers» досі вільна в Steam (пошук у магазині перед публікацією).
- [ ] Шрифти Lilita One, Fredoka (SIL OFL) і DejaVu дозволяють комерційне використання (вже в `godot/assets/fonts/OFL.txt`).
- [ ] Godot (MIT): у грі або в README згадати «Made with Godot Engine» і ліцензію.
- [ ] Збірка запускається на чистому Windows-комп'ютері (без Godot).
- [ ] Є Vulkan. На старих ноутбуках гра може не запуститися: можна додати запасний рендер «Compatibility».
