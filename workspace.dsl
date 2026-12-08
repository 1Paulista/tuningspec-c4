workspace "TuningSpec & Build Hub" "Модель C4 системи TuningSpec & Build Hub (ЛР № 8)" {

    !identifiers flat
    !impliedRelationships false

    model {
        // Особи (актори ЛР № 6)
        visitor = person "Відвідувач" "Незареєстрований користувач: переглядає каталог опублікованих проєктів"
        member = person "Учасник проєкту авто" "Власник авто або майстер-тюнер з делегованим правом: веде конфігурації, перевіряє деталі, вносить заміри"
        admin = person "Адміністратор" "Веде довідники й каталог деталей, розглядає скарги на проєкти"

        // Зовнішні системи (ES-01…ES-03, ЛР № 1)
        mail = softwareSystem "Поштовий сервіс" "Доставляє листи підтвердження e-mail і відновлення доступу (ES-01)" "External"
        dragy = softwareSystem "Dragy" "GPS-вимірювач динаміки з мобільним застосунком; експортує заїзди у файл (ES-02)" "External"
        shops = softwareSystem "Сайти постачальників" "Інтернет-магазини партнерів, де купують деталі (ES-03)" "External"

        sys = softwareSystem "TuningSpec & Build Hub" "Платформа для кастом-проєктів, автотюнінгу та підбору сумісності модифікацій" {
            spa = container "Веб-застосунок" "Інтерфейс користувача: профіль авто, Build Sheet, перевірки, заміри, каталог проєктів, адміністрування" "TypeScript, React" "Browser"
            api = container "TuningSpec API" "Уся серверна логіка у вигляді модульного моноліту: REST API, перевірки сумісності, імпорт замірів, модерація" "Python 3.12, FastAPI" {
                group "Шар представлення" {
                    auth = component "Автентифікація й авторизація" "Перевіряє JWT, роль користувача і право редагування авто (QR-05, QR-06)" "FastAPI Depends, PyJWT"
                    checkRouter = component "Роутер перевірок" "REST-ресурс /checks: приймає запит на перевірку і повертає статус" "FastAPI APIRouter"
                    measRouter = component "Роутер замірів" "REST-ресурс /measurements: завантаження файлу, імпорт, ручне внесення, порівняння" "FastAPI APIRouter"
                    coreRouter = component "Роутер авто, конфігурацій і каталогу" "REST-ресурси /vehicles, /build-sheets, /parts, /projects, /complaints, /auth" "FastAPI APIRouter"
                }
                group "Шар застосунку" {
                    checkSvc = component "Перевірка сумісності" "Сценарій перевірки: завантаження авто й деталі, повнота параметрів, формування статусу" "Python-модуль"
                    rules = component "Правила сумісності" "Набір правил за видами перевірок за спільним інтерфейсом (патерн Strategy)" "Python-модуль"
                    measSvc = component "Заміри" "Імпорт замірів, відкидання дублікатів, прив'язка до Build Sheet, чинного на дату, ручне внесення, порівняння" "Python-модуль"
                    buildSvc = component "Авто й конфігурації" "Профіль авто, делегування права, Build Sheet, позиції, карти ECU/TCU" "Python-модуль"
                    communitySvc = component "Облікові записи й спільнота" "Реєстрація і вхід, публікація проєктів, скарги й модерація, довідники" "Python-модуль"
                }
                group "Шар інфраструктури (адаптери)" {
                    repos = component "Репозиторії MySQL" "Реалізують інтерфейси ІРепозиторій… для таблиць ЛР № 4 (патерн Repository)" "SQLAlchemy 2"
                    dragyAdapter = component "Адаптер Dragy" "Реалізує ІДжерелоЗамірів: розбирає файл експорту Dragy у заміри (патерн Adapter)" "Python, csv"
                    fileAdapter = component "Адаптер сховища файлів" "Реалізує ІСховищеФайлів: зберігає й читає файли в S3-сумісному сховищі (патерн Adapter)" "boto3"
                }
            }
            worker = container "Обробник листів" "Фоновий процес: вибирає листи з таблиці outbox і надсилає їх, повторює невдалі спроби" "Python 3.12, APScheduler"
            db = container "База даних tuningspec" "Користувачі, авто, каталог деталей, Build Sheet, перевірки, заміри, проєкти, скарги, outbox листів (схема ЛР № 4)" "MySQL 8" "Database"
            files = container "Сховище файлів" "Оригінали файлів експорту Dragy і фото авто та деталей" "MinIO (S3-сумісне)" "Database"
        }

        // Рівень 1 - системний контекст (без технологій)
        visitor -> sys "Переглядає каталог опублікованих проєктів"
        member -> sys "Веде авто й Build Sheet, перевіряє сумісність деталей, імпортує заміри"
        admin -> sys "Веде довідники й каталог деталей, розглядає скарги"
        sys -> mail "Надсилає листи підтвердження e-mail і відновлення доступу"
        mail -> member "Доставляє листи"
        member -> dragy "Записує заїзди й експортує їх у файл"
        member -> shops "Купує деталі за посиланнями з каталогу"

        // Рівень 2 - контейнери
        visitor -> spa "Переглядає каталог проєктів" "HTTPS"
        member -> spa "Веде конфігурації, перевіряє деталі, завантажує файли замірів" "HTTPS"
        admin -> spa "Веде каталог і модерує проєкти" "HTTPS"
        spa -> api "Викликає REST API з токеном доступу" "JSON/HTTPS"
        api -> db "Читає й записує дані, додає листи до outbox" "SQL/TCP"
        api -> files "Зберігає й читає файли" "S3 API/HTTPS"
        worker -> db "Вибирає неопрацьовані листи й позначає надісланими" "SQL/TCP"
        worker -> mail "Надсилає листи" "SMTP/TLS"

        // Рівень 3 - компоненти TuningSpec API
        spa -> auth "Надсилає запити з токеном доступу" "JSON/HTTPS"
        auth -> checkRouter "Передає автентифікований запит"
        auth -> measRouter "Передає автентифікований запит"
        auth -> coreRouter "Передає автентифікований запит"
        auth -> buildSvc "Перевіряє власника авто й делегування"
        checkRouter -> checkSvc "Запускає перевірку"
        measRouter -> measSvc "Передає файл і обрані заміри"
        coreRouter -> buildSvc "Викликає сценарії авто й конфігурацій"
        coreRouter -> communitySvc "Викликає сценарії реєстрації, публікації й модерації"
        checkSvc -> rules "Виконує правила за видами перевірок"
        checkSvc -> repos "Читає авто й деталь, зберігає перевірку"
        measSvc -> dragyAdapter "Розбирає файл експорту"
        measSvc -> fileAdapter "Зберігає оригінал файлу"
        measSvc -> repos "Читає заміри й чинний Build Sheet, зберігає заміри"
        buildSvc -> repos "Читає й зберігає авто, Build Sheet, делегування"
        communitySvc -> repos "Зберігає користувачів, проєкти, скарги й листи outbox"
        repos -> db "Читає й записує дані" "SQL/TCP"
        fileAdapter -> files "Записує й читає об'єкти" "S3 API/HTTPS"

        // Розгортання
        prod = deploymentEnvironment "Production" {
            deploymentNode "Пристрій користувача" "" "ПК або смартфон, сучасний браузер" {
                spaInst = containerInstance spa
            }
            deploymentNode "Хмарний провайдер" "" "Регіон ЄС, приватна мережа" {
                deploymentNode "ВМ застосунків" "" "Ubuntu Server 24.04 LTS, 4 vCPU, 8 ГБ" {
                    proxy = infrastructureNode "Зворотний проксі" "TLS, роздача статичних файлів SPA, балансування /api між екземплярами API" "nginx"
                    deploymentNode "Docker Engine" "" "Docker 27, restart: always" {
                        deploymentNode "api-1" "" "Контейнер Docker, uvicorn" {
                            apiInst1 = containerInstance api
                        }
                        deploymentNode "api-2" "" "Контейнер Docker, uvicorn" {
                            apiInst2 = containerInstance api
                        }
                        deploymentNode "worker" "" "Контейнер Docker" {
                            workerInst = containerInstance worker
                        }
                        deploymentNode "minio" "" "Контейнер Docker, том на SSD" {
                            filesInst = containerInstance files
                        }
                    }
                }
                deploymentNode "ВМ бази даних" "" "Ubuntu Server 24.04 LTS, 2 vCPU, 4 ГБ" {
                    deploymentNode "СКБД" "" "MySQL 8 Community Server" {
                        dbInst = containerInstance db
                    }
                    backup = infrastructureNode "Резервне копіювання" "Щоденний дамп БД, зберігання 30 днів (QR-08)" "cron, mysqldump"
                }
            }
            spaInst -> proxy "Завантажує SPA й надсилає запити до API" "HTTPS, порт 443"
            proxy -> apiInst1 "Передає запити до API" "HTTP, порт 8000"
            proxy -> apiInst2 "Передає запити до API" "HTTP, порт 8000"
            backup -> dbInst "Створює щоденний дамп" "mysqldump/TCP"
            backup -> filesInst "Вивантажує копії дампів" "S3 API"
        }
    }

    views {
        systemContext sys "Context" "Діаграма системного контексту TuningSpec & Build Hub" {
            title "Діаграма системного контексту TuningSpec & Build Hub"
            include *
            // зовнішні системи, з якими взаємодіє лише особа
            include dragy
            include shops
            autoLayout lr
        }

        container sys "Containers" "Діаграма контейнерів TuningSpec & Build Hub" {
            title "Діаграма контейнерів TuningSpec & Build Hub"
            include *
            // зв'язки особи із зовнішніми системами показано на діаграмі контексту
            exclude relationship==mail->member
            autoLayout tb
        }

        component api "Components" "Діаграма компонентів контейнера TuningSpec API" {
            title "Діаграма компонентів контейнера TuningSpec API"
            include *
            autoLayout tb
        }

        dynamic sys "UC14" "Динамічна діаграма UC-14 «Імпортувати заміри з Dragy»" {
            title "Динамічна діаграма UC-14 «Імпортувати заміри з Dragy»"
            member -> dragy "Експортує заїзди з застосунку Dragy у файл"
            member -> spa "Обирає авто й файл експорту"
            spa -> api "Надсилає файл на розпізнавання"
            api -> files "Зберігає оригінал файлу"
            api -> db "Читає наявні заміри авто для відкидання дублікатів"
            member -> spa "Підтверджує імпорт обраних замірів"
            spa -> api "Надсилає обрані заміри для імпорту"
            api -> db "Шукає Build Sheet, чинний на дату кожного заміру (UC-15)"
            api -> db "Зберігає прив'язані заміри"
            autoLayout lr
        }

        deployment sys prod "Deployment" "Діаграма розгортання, середовище Production" {
            title "Діаграма розгортання, середовище Production"
            include *
            // запити браузера проходять через зворотний проксі
            exclude relationship==spaInst->apiInst1
            exclude relationship==spaInst->apiInst2
            autoLayout lr
        }

        styles {
            element "Element" {
                color #ffffff
            }
            element "Person" {
                shape Person
                background #08427b
            }
            element "Software System" {
                background #1168bd
            }
            element "External" {
                background #8b8b8b
            }
            element "Container" {
                background #438dd5
            }
            element "Browser" {
                shape WebBrowser
            }
            element "Database" {
                shape Cylinder
            }
            element "Component" {
                background #85bbf0
                color #000000
            }
            element "Infrastructure Node" {
                background #e5e5e5
                color #000000
            }
            element "Deployment Node" {
                color #000000
            }
            relationship "Relationship" {
                style dashed
            }
        }
    }

}
