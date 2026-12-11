FROM eclipse-temurin:17-jre

WORKDIR /mailsender
ENV CONF_DIR=/mailsender/

COPY target/mailSender-1.0.war app.war

# В образ попадает шаблон конфигурации без секретов.
# Логин и пароль передаются переменными окружения MAIL_USERNAME / MAIL_PASSWORD.
COPY config/mail.properties.example config/mail.properties

EXPOSE 8080
ENTRYPOINT ["java", "-jar", "app.war", "--server.port=8080"]
