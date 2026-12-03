FROM nginx:1.28-alpine
COPY --chmod=755 site/ /usr/share/nginx/html/
