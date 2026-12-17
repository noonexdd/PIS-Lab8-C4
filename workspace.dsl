workspace "ІС управління програмою кінофестивалю та оцінюванням фільмів" "Модель C4: від подання заявки до формування програми показів." {
    !impliedRelationships false

    model {
        // Конкретні ролі з ЛР № 6. Спільний актор «Користувач» їх узагальнює.
        author = person "Автор фільму" "Заявляє фільм на участь у кінофестивалі."
        juror = person "Член журі" "Оцінює призначені йому фільми, не бачачи оцінок колег."
        director = person "Програмний директор" "Відбирає фільми та формує програму показів."

        festival = softwareSystem "ІС управління програмою кінофестивалю та оцінюванням фільмів" "Реєструє заявки, обчислює рейтинг і перевіряє розклад показів на конфлікти."

        // Зовнішні системи: UC-01, UC-02 та UC-11.
        identity = softwareSystem "Служба входу Google" "Підтверджує особу користувача за його обліковим записом." "External"
        video = softwareSystem "Зовнішня відеоплатформа" "Зберігає відеоматеріали та перевіряє доступ до них." "External"
        mail = softwareSystem "Зовнішня поштова служба" "Приймає та доставляє електронні листи авторам." "External"

        author -> festival "Подає заявку з відомостями про фільм і посиланням на відео"
        juror -> festival "Переглядає призначені фільми та виставляє бали за критеріями"
        director -> festival "Розглядає заявки, призначає фільми журі, переглядає рейтинг і планує сеанси"
        festival -> identity "Запитує підтвердження особи під час входу"
        festival -> video "Перевіряє доступ до відео за посиланням із заявки"
        festival -> mail "Передає лист про зміну статусу заявки"
        mail -> author "Доставляє повідомлення про новий статус заявки"

        // C2. Розкриваємо наявну систему, зберігаючи порядок елементів C1.
        !element festival {
            web = container "Вебзастосунок" "Форми подання заявок, оцінювання, перегляду рейтингу та планування сеансів." "React, TypeScript (SPA)" "Browser"
            api = container "Festival API" "Перевіряє права, обробляє заявки й оцінки, обчислює рейтинг і планує покази." "Java, Spring Boot (модульний моноліт)"
            db = container "База даних film_festival" "Користувачі, фільми, заявки, призначення, оцінки, критерії, кінозали та сеанси." "PostgreSQL" "Database"
            backupJob = container "Служба резервного копіювання" "Кожні 12 годин створює резервну копію бази даних з оцінками журі." "cron, pg_dump"
            backupStore = container "Сховище резервних копій" "Зберігає окремі копії бази даних для відновлення." "Файлове сховище, SFTP" "BackupStore"
        }

        author -> web "Заповнює й подає заявку" "HTTPS"
        juror -> web "Переглядає призначення та оцінює фільми" "HTTPS"
        director -> web "Розглядає заявки, призначає журі, переглядає рейтинг і планує сеанси" "HTTPS"
        web -> identity "Спрямовує користувача на вхід" "OIDC/HTTPS"
        web -> api "Надсилає запити з даними користувача та токеном" "JSON/HTTPS"
        api -> identity "Отримує відкриті ключі для перевірки токена" "JWKS/HTTPS"
        api -> video "Перевіряє доступ до скринера" "HTTPS"
        api -> mail "Передає лист після зміни статусу заявки" "SMTP/STARTTLS"
        api -> db "Читає та зберігає дані кінофестивалю" "PostgreSQL/TCP"
        backupJob -> db "Зчитує дані для резервної копії" "PostgreSQL/TCP"
        backupJob -> backupStore "Записує архів із датою та часом" "SFTP/SSH"
    }

    views {
        systemContext festival "Context" "Діаграма системного контексту ІС кінофестивалю" {
            include *
        }

        container festival "Containers" "Діаграма контейнерів ІС кінофестивалю" {
            include *
            exclude relationship==mail->author
        }

        styles {
            element "Person" {
                shape Person
                background #08427b
                color #FFFFFF
            }
            element "Software System" {
                background #438dd5
                color #FFFFFF
            }
            element "External" {
                background #8b8b8b
                color #FFFFFF
            }
            element "Container" {
                background #438dd5
                color #ffffff
            }
            element "Browser" {
                shape WebBrowser
            }
            element "Database" {
                shape Cylinder
            }
            element "BackupStore" {
                shape Folder
            }
            relationship "Relationship" {
                style dashed
            }
        }
    }
}
