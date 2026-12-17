FROM nginx:alpine

COPY index.html /usr/share/nginx/html/index.html
COPY compare.html /usr/share/nginx/html/compare.html

EXPOSE 80