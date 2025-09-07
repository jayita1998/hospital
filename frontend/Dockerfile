# Build stage
FROM ghcr.io/cirruslabs/flutter:3.22.2 AS build
WORKDIR /app

COPY pubspec.yaml .
RUN flutter pub get

COPY . .
# Ensure web skeleton exists
RUN flutter create . --platforms=web
RUN flutter build web --release

# Serve stage
FROM nginx:alpine
WORKDIR /app

# Template nginx config, inject BACKEND_URL at runtime
COPY nginx.conf /etc/nginx/templates/default.conf.template
COPY --from=build /app/build/web /usr/share/nginx/html
RUN apk add --no-cache gettext

ENV PORT=10000
EXPOSE 10000

CMD /bin/sh -c '  : ${BACKEND_URL:=https://example.com};   envsubst '\${BACKEND_URL}' < /etc/nginx/templates/default.conf.template > /etc/nginx/conf.d/default.conf;   sed -i "s/listen 8080;/listen ${PORT};/g" /etc/nginx/conf.d/default.conf;   nginx -g "daemon off;"'
