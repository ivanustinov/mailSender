# mailSender

Сервис массовой рассылки писем для приложения голосования: принимает результат
голосования по ресторанам и рассылает участникам письма с итоговым меню.

## Что делает

- Принимает `POST /sendMails` с результатом голосования и списком получателей.
- Формирует тело письма: ресторан-победитель, меню с ценами, число голосов.
- Отправляет письма параллельно — пул из 8 потоков, результаты собираются через
  `ExecutorCompletionService`.
- Возвращает сводку: сколько писем ушло, какие адреса не приняты.

## Стек

| Слой | Технологии |
|---|---|
| Язык | Java 17 |
| Фреймворк | Spring Boot 2.5 (Web, Mail) |
| Документация API | springfox 3 (OpenAPI 3, Swagger UI) |
| Сборка | Maven (`mvnw`) |
| Контейнеризация | Docker |

## Устройство

```
POST /sendMails
      │
      ▼
EmailController            валидация запроса, HTTP-ответ
      │
      ▼
MailServiseExecutor        пул потоков (8), bulk-отправка, сбор результатов
      │
      ▼
MailSender                 JavaMailSender, отправка одного письма
      │
      ▼
EmailBodyBilder            текст письма: ресторан, меню, цены
```

## API

`POST /sendMails`, `Content-Type: application/json`

```json
{
  "restaurantTo": {
    "name": "Чайхана",
    "dishes": [
      { "name": "Плов", "price": 350 },
      { "name": "Лагман", "price": 420 }
    ],
    "countVotes": 12
  },
  "users": [
    { "name": "Иван", "email": "ivan@example.com" },
    { "name": "Мария", "email": "maria@example.com" }
  ]
}
```

Ответ: `200 OK` с текстом `Begin to send emails` — отправка асинхронная,
итоговая статистика пишется в лог.

Swagger UI: `/swagger-ui/` (springfox).

## Конфигурация

Настройки SMTP читаются из файла `config/mail.properties`, путь к которому
задаётся переменной `CONF_DIR` (по умолчанию — текущий каталог).

```properties
mail.host=smtp.yandex.ru
mail.port=465
mail.username=${MAIL_USERNAME:}
mail.password=${MAIL_PASSWORD:}
mail.useSSL=true
mail.useTLS=false
mail.debug=false
mail.fromName=VotingApp
```

**Секреты в репозиторий не попадают.** Логин и пароль передаются через
переменные окружения `MAIL_USERNAME` и `MAIL_PASSWORD`. Для Яндекс.Почты
используется пароль приложения, а не основной пароль аккаунта.

### Подготовка

```bash
cp config/mail.properties.example config/mail.properties
export MAIL_USERNAME="you@yandex.ru"
export MAIL_PASSWORD="app-password"
```

## Запуск

```bash
./mvnw clean package
java -jar target/mailSender-1.0.war --server.port=8080
```

### Docker

```bash
docker build -t mailsender .
docker run -p 8080:8080 -e MAIL_USERNAME=you@yandex.ru -e MAIL_PASSWORD=app-password mailsender
```

Dockerfile собирает образ из готового WAR: приложение запускается на 8080,
конфигурация подставляется из `config/mail.properties.example`, секреты — из
переменных окружения.

## Особенности

- Письма уходят асинхронно: HTTP-ответ не ждёт окончания рассылки.
- Ошибки по конкретным адресам не прерывают рассылку — они собираются в отчёт.
- Если SMTP отклоняет соединение по TLS, проверьте цепочку сертификатов
  в используемом JRE.

## Возможные улучшения

- Вынести настройки в `@ConfigurationProperties` вместо `@Value`.
- Добавить ретраи с backoff для временных ошибок SMTP.
- Ограничить размер пачки и добавить rate limiting, чтобы не попасть в спам-фильтры.
- Покрыть `MailServiseExecutor` тестами с моком `MailSender`.
- Заменить springfox на springdoc-openapi (springfox не развивается).
