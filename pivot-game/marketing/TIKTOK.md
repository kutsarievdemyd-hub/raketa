# Fragile Movers у TikTok — план просування

Готові ролики лежать у `marketing/tiktok/`. Вони вертикальні (1080×1920) і тривають 15–30 секунд, тож підходять для TikTok, YouTube Shorts та Instagram Reels. Їх збирає `tools/make_tiktok.py` із записаного геймплею, а сценарій кожного ролика описано у `marketing/tiktok_spec.json`.

## Профіль

**Ім'я акаунта:** `Fragile Movers` · **нік:** `@fragilemovers` (або `@fragile.movers`, `@fragilemoversgame`, якщо зайнято)

**Аватарка:** логотип (`steam/store/community_icon_184x184.png`) або обрізаний `steam/logo.png`.

**Біо** (TikTok дає до 80 символів; є три варіанти на вибір):

1. `Co-op moving sim. 4 movers. 1 couch. 0 training. 🛋️📦 Wishlist on Steam 👇`
2. `We move your stuff. Mostly in one piece. 🛋️💥 Co-op chaos game · Steam soon`
3. `Professional movers (not really) 📦 1–4 player physics chaos · Steam 👇`

**Посилання в біо:** сторінка гри в Steam, як тільки з'явиться «Coming Soon». До того можна давати посилання на Discord.

## Три перші ролики

| # | Файл | Хук (перші 2 секунди) | Опис до відео | Хештеги |
|---|------|-----------------------|---------------|---------|
| 1 | `tt1_cheapest_movers.mp4` | **POV: you hired the cheapest movers** | `5 stars. would not hire again 💀 #fragilemovers` | `#indiegame #gaming #coop #funnygames #gamingontiktok #physicsgame #movers` |
| 2 | `tt2_grandmas_vase.mp4` | **Grandma: "be careful with the vase"** | `the vase had 80 years of history. had.` | `#indiedev #gamedev #funny #coopgames #grandma #fail` |
| 3 | `tt3_night_shift.mp4` | **Moving company night shift be like** | `the fish are fine. the fish are FINE.` | `#indiegame #friends #gamingclips #steam #chaos #fyp` |

## Як викладати, щоб залетіло

- **Хук у першу секунду.** Підпис вгорі вже вшитий у відео. Не додавай поверх нього ще й текст TikTok.
- **Час.** 18:00–21:00 за часом цільової аудиторії. Для США це ранок за Києвом (≈ 01:00–04:00), тож став відкладену публікацію.
- **Частота.** 1 ролик на день протягом перших 2 тижнів. Зі 3 готових плюс тих, що зробиш кнопкою фото/запису в грі, вистачить на старт.
- **Звук.** У роликах грає власна музика гри. Можна в редакторі TikTok підкласти трендовий звук на 5–10 % гучності, це трохи допомагає просуванню.
- **Коментарі.** Відповідай на кожен у перші 2 години. Найкраще працюють відповіді відео: «Reply to @user: so we tried moving a PIANO».
- **Серії.** Формат «Day 1 of trying to deliver grandma's vase without breaking it» дає людям причину підписатись і чекати наступну частину.
- **Wishlist.** Наприкінці опису завжди пиши «Wishlist on Steam» і став закріплений коментар з посиланням. Для Steam вішлисти — головна метрика.
- **Не видаляй ролики, які «не зайшли».** TikTok іноді підхоплює відео через кілька днів.

## Ідеї для наступних роликів

- «Rating every way to carry a couch up 9 floors» — рейтинг 1–10 за кожну спробу.
- «My friend said he can drive» — вантажівка перекидається на першому повороті.
- «Things you can't say at a moving job»: «I'll lift with my back», «it's not fragile».
- «Speedrunning Mrs. Higgins any%» — таймер і повний хаос.
- «When the client is watching vs when the client leaves».
- «The banana has claimed another mover».

## Як зробити новий ролик з гри

1. Запиши геймплей: `GODOT=... bash tools/make_trailer.sh 1 OUT`. Можна й своїм OBS у звичайній грі — підійде будь-який 16:9 файл.
2. Додай кліп у `marketing/tiktok_spec.json`. Для кожного шматка вкажи файл (`src`), тривалість (`d`), сповільнення (`speed`, наприклад 0.4) і підпис (`cap`). Початок задається або секундою запису (`t`), або сценою трейлера: `"mark": "A11b", "dt": 1.2` означає «1,2 с від початку сцени 11b першого трейлера». Сцени позначені в `godot/scripts/autotest.gd` рядками `# 11b. ...`. Так нарізка не з'їде, якщо трейлер перезаписати.
3. Запусти з теки `pivot-game/`: `python3 tools/make_tiktok.py marketing/tiktok_spec.json marketing/tiktok all OUT`, де `OUT` — тека з кроку 1 із сирими записами `*.raw.avi` і їхніми `*.log`. Можна вказати назву одного ролика замість `all`. Сирі записи в репозиторій не входять, бо важать сотні МБ.
