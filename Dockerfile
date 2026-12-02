FROM python:3.9-alpine

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1

WORKDIR /app

# Install Nginx and required C libraries
RUN apk add --no-cache nginx gcc musl-dev libffi-dev linux-headers python3-dev mariadb-connector-c-dev

# Install Python dependencies
COPY src/requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt gunicorn

# Copy Django project code
COPY src/ .

# Configure Nginx (Alpine's nginx package reads from /etc/nginx/http.d/)
RUN mkdir -p /etc/nginx/http.d && \
    printf 'server {\n\
    listen 80;\n\
    location /static/ { alias /app/staticfiles/; }\n\
    location / {\n\
        proxy_pass http://127.0.0.1:8000;\n\
        proxy_set_header Host $host;\n\
        proxy_set_header X-Real-IP $remote_addr;\n\
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;\n\
    }\n\
}\n' > /etc/nginx/http.d/default.conf

EXPOSE 80

CMD ["sh", "-c", "python manage.py migrate --noinput && python manage.py collectstatic --noinput && gunicorn todobackend.wsgi:application --bind 127.0.0.1:8000 --workers 3 --daemon && nginx -g 'daemon off;'"]
