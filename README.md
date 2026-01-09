# Visor Cubism Live2D para Windows

Este proyecto es un visor especializado en modelos **Live2D Cubism** desarrollado con **Flutter** para la plataforma Windows. Permite cargar modelos de forma dinámica desde carpetas locales y controlar sus animaciones y expresiones mediante un motor de renderizado basado en web integrado.

## 🚀 Características Principales

* **Carga Dinámica:** Selección de carpetas de avatares en tiempo real mediante un selector de archivos nativo.
* **Servidor Local Integrado:** Implementa un `HttpServer` interno para servir los archivos del modelo y el motor de renderizado de forma segura, evitando bloqueos de CORS.
* **Motor de Animación:** Control total sobre los grupos de *motions*, expresiones y seguimiento del ratón.
* **Ajuste de Encuadre:** Configuración avanzada de zoom, márgenes y alineación del modelo.
* **Modo Debug:** Sistema de logs integrado para rastrear la comunicación entre Dart y el motor de JavaScript.

## 🛠️ Requisitos Previos

Antes de compilar, asegúrate de tener instalado lo siguiente:

1.  **Flutter SDK:** (Versión estable más reciente).
2.  **Visual Studio 2022:** Con la carga de trabajo "Desarrollo para el escritorio con C++" instalada (necesario para compilar en Windows).
3.  **WebView2 Runtime:** Generalmente incluido en Windows 10/11, necesario para el widget de visualización.

## 🏗️ Estructura del Proyecto

* `/lib/core`: Motores de carga de archivos y comunicación con el servidor local.
* `/lib/models`: Definiciones de datos para configuraciones de avatar y encuadre.
* `/assets/live2d_viewer`: Contiene el motor de renderizado HTML/JS necesario para procesar los archivos `.model3.json`.

## 📦 Cómo Compilar el Ejecutable (.exe)

Para generar una versión de producción distribuible para Windows, sigue estos pasos:

### 1. Compilación
Ejecuta el comando de compilación
flutter clean
flutter pub get
flutter build windows

### 2. Localización del archivo
Una vez finalizado el proceso, el resultado estará en: build\windows\x64\runner\Release\

* Nota: Para que el programa funcione en otro ordenador, debes copiar toda la carpeta Release. El archivo .exe depende de las librerías .dll y de la carpeta data que se encuentran en ese mismo directorio.


### 3. Configuración de Desarrollo (Debug)
El proyecto incluye un sistema de logs que puedes activar o desactivar cambiando la variable static bool debug = true; en las siguientes clases:

* FileLoader
* LocalAssetServer
* MotionEngine
* AvatarConfig

Cuando está activado, la consola mostrará detalles críticos sobre la carga de archivos, rutas de red y mensajes enviados/recibidos desde el motor de Live2D.

### 4. Seleccion de la carpeta

La carpeta debe de contener:

**MODELO EJEMPLO (agaporni\runtime)** :<-- Seleccionamos runtime
    ├── agaponilive2dFinal3.1024/ <-- Texturas
    ├── motion/                   <-- Archivos de animación
    │   ├── cantar1.motion3.json
    │   ├── cantar2.motion3.json
    │   ├── centrado.motion3.json
    │   ├── chat.motion3.json
    │   ├── decepcionado.motion3.json
    │   ├── emocionado.motion3.json
    │   ├── idle1.motion3.json
    │   ├── idle2.motion3.json
    │   ├── picar.motion3.json
    │   ├── pipa_grande.motion3.json
    │   ├── pipa.motion3.json
    │   ├── plumas.motion3.json
    │   ├── que.motion3.json
    │   └── sorprendido.motion3.json
    ├── agaponilive2dFinal3.cdi3.json
    ├── agaponilive2dFinal3.moc3
    ├── agaponilive2dFinal3.physics3.json
    └── agaponilive2dFinal3.model3.json <-- **ARCHIVO PRINCIPAL** (Aqui definiremos el objeto Motions,        
                                                                    dentro de FileReferences que tendra la siguiente estructura).
 *   "Motions": {
			"Idle": [
				{
					"File": "motion/idle1.motion3.json"
					
				},
				{
					"File": "motion/idle2.motion3.json"
					
				}
			],
			"Sad": [
				{
					"File": "motion/decepcionado.motion3.json"
				}
			],
			"Happy": [
				{
					"File": "motion/emocionado.motion3.json"
				}
			],
			"Working": [
				{
					"File": "motion/centrado.motion3.json"
				}
			],
			"Tap": [
				{
					"File": "motion/cantar1.motion3.json"
				}
			]
		}