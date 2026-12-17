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

        // C3. Усі компоненти працюють в одному процесі Festival API.
        !element api {
            group "Шар представлення" {
                security = component "Фільтр доступу" "Перевіряє право на запит за роллю (UC-01)." "Spring Security"
                reviewCtl = component "Контролер оцінювання" "Приймає запити журі й директора (UC-05–UC-08)." "Spring MVC"
                entryCtl = component "Контролер заявок" "Приймає заявку або рішення про допуск (UC-02–UC-04)." "Spring MVC"
                showCtl = component "Контролер розкладу" "Приймає параметри сеансу (UC-09)." "Spring MVC"
            }
            group "Шар застосунку й домену" {
                accounts = component "Ідентифікація користувача" "Зіставляє особу Google з місцевою роллю (UC-01)." "Java, Spring"
                reviews = component "Керування оцінюванням" "Розподіляє фільми, обробляє бали й формує рейтинг (UC-05–UC-08)." "Java, Spring"
                entries = component "Керування заявками" "Перевіряє заявки й фіксує рішення директора (UC-02–UC-04)." "Java, Spring"
                shows = component "Планування сеансів" "Зберігає сеанс і зміну статусу в одній транзакції (UC-09)." "Java, Spring"
                availability = component "Перевірка доступності залу" "Шукає перетин інтервалів із технічним вікном (UC-10)." "Java"
            }
            group "Шар інфраструктури" {
                googleKeys = component "Адаптер Google" "Отримує ключі й перевіряє токен (UC-01)." "Spring Security, JOSE"
                repos = component "Репозиторії PostgreSQL" "Читають і зберігають дані фестивалю (UC-01–UC-10)." "Spring Data JPA"
                screeners = component "Адаптер відеоплатформи" "Перевіряє посилання й пароль за наявності (UC-02, UC-03)." "Spring RestClient"
                letters = component "Адаптер SMTP" "Надсилає автору новий статус заявки (UC-11)." "JavaMailSender"
            }
        }

        web -> security "Надсилає запит із токеном" "JSON/HTTPS"
        security -> accounts "Визначає особу й роль"
        accounts -> googleKeys "Перевіряє токен Google"
        accounts -> repos "Знаходить користувача"
        googleKeys -> identity "Отримує відкриті ключі" "JWKS/HTTPS"

        security -> reviewCtl "Дозволяє запит журі або директора"
        security -> entryCtl "Дозволяє запит автора або директора"
        security -> showCtl "Дозволяє запит директора"
        reviewCtl -> reviews "Передає запит щодо оцінювання"
        entryCtl -> entries "Передає заявку або рішення"
        showCtl -> shows "Передає параметри сеансу"

        reviews -> repos "Читає призначення й критерії, записує призначення та бали"
        entries -> screeners "Перевіряє доступ до відео"
        screeners -> video "Запитує доступ до скринера" "HTTPS"
        entries -> repos "Зберігає фільм і заявку"
        entries -> letters "Сповіщає після рішення"
        shows -> availability "Перевіряє інтервал показу"
        availability -> repos "Читає сеанси залу"
        shows -> repos "Записує сеанс і статус заявки"
        shows -> letters "Сповіщає після зміни статусу"
        letters -> mail "Передає лист автору" "SMTP/STARTTLS"
        repos -> db "Читає й записує дані" "PostgreSQL/TCP"

                prod = deploymentEnvironment "Production" {
            deploymentNode "Пристрій користувача" "" "ПК або смартфон, веббраузер" {
                webInst = containerInstance web
            }
            deploymentNode "Дата-центр кінофестивалю" "" "Приватна мережа TCP/IP" {
                deploymentNode "Сервер застосунків" "" "Ubuntu Server 24.04 LTS, Docker Engine" {
                    proxy = infrastructureNode "Зворотний проксі" "Завершує TLS, роздає файли SPA та спрямовує /api до Festival API." "Nginx"
                    apiInst = containerInstance api
                    jobInst = containerInstance backupJob
                }
                deploymentNode "Сервер бази даних" "" "Ubuntu Server 24.04 LTS" {
                    deploymentNode "СКБД" "" "PostgreSQL 16" {
                        dbInst = containerInstance db
                    }
                }
                deploymentNode "Сервер резервних копій" "" "Ubuntu Server 24.04 LTS, OpenSSH/SFTP" {
                    storeInst = containerInstance backupStore
                }
            }
        }
        webInst -> proxy "Завантажує SPA й надсилає запити до API" "HTTPS, порт 443"
        proxy -> apiInst "Передає запити /api" "HTTP, порт 8080"

    }

    views {
        systemContext festival "Context" "Діаграма системного контексту ІС кінофестивалю" {
            include *
        }

        container festival "Containers" "Діаграма контейнерів ІС кінофестивалю" {
            include *
            exclude relationship==mail->author
        }

        component api "Components" "Діаграма компонентів контейнера Festival API" {
            include *
            exclude relationship==web->identity
        }

        dynamic festival "UC09" "Динамічна діаграма UC-09 «Запланувати сеанс показу»" {
    director -> web "Обирає фільм, зал, дату й час початку"
    web -> api "Передає параметри сеансу й токен"
    api -> db "Читає заявку та тривалість фільму"
    api -> db "Читає сеанси обраного залу (UC-10)"
    api -> db "Зберігає новий сеанс"
    api -> db "Змінює статус заявки на «В програмі»"
    api -> mail "Передає лист про зміну статусу (UC-11)"
}

        deployment festival prod "Deployment" "Діаграма розгортання, середовище Production" {
            include *
            exclude relationship==webInst->apiInst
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
            element "Component" {
                background #b7d6f4
                color #000000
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

                        element "Infrastructure Node" {
                background #e5e5e5
                color #000000
            }

        }
    }
}
