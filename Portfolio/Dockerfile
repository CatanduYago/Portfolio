# ---------- Build Angular ----------
FROM node:20-alpine AS build

WORKDIR /app

# Instala dependencias
COPY package*.json ./
RUN npm ci

# Copia el proyecto
COPY . .

# Compila Angular 14 en producción
RUN npm run build -- --configuration production

# ---------- Servidor web ----------
FROM nginx:stable-alpine

# Configuración SPA de Angular
COPY nginx.conf /etc/nginx/conf.d/default.conf

# Copia el resultado del build
COPY --from=build /app/dist/portfolio /usr/share/nginx/html

EXPOSE 80

CMD ["nginx", "-g", "daemon off;"]