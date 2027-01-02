![logo](https://raw.githubusercontent.com/dzh0ni/WiFi-Profile-Manager/refs/heads/main/Imagenes/WiFi-Profile-Manager.png)

# 📡 Network Profile Tool

Herramienta de línea de comandos en **PowerShell** para **gestionar, auditar y recuperar la configuración de redes Wi-Fi** guardadas en Windows, incluyendo la extracción de contraseñas de perfiles propios. Diseñada para administradores y auditorías de seguridad en equipos autorizados.

> ⚠️ **Nota:** Todos los SSID y contraseñas mostrados en este README son **ficticios** y solo sirven como ejemplo de formato.

---

## ✨ Características

- 🔐 **Extracción de contraseñas**: obtiene las claves de todos los perfiles Wi-Fi guardados.
- 📶 **Detección de red activa**: marca el perfil conectado actualmente con `[CONECTADO]`.
- 📤 **Exportación multi-formato**: genera reportes en TXT, JSON, CSV y HTML.
- 🎨 **Interfaz ANSI**: salida en consola con colores y banner ASCII.
- 🧭 **Modo interactivo**: permite consultar perfiles individuales desde un menú.
- 🔍 **Filtros por SSID**: procesa solo los perfiles que coincidan con un patrón.
- 🧱 **Detección de duplicados**: evita re-registrar perfiles ya guardados.
- 📝 **Registro de auditoría**: mantiene un log con marcas de tiempo.
- ⚙️ **Automatización**: ejecuta todo sin intervención adicional.
- 🪟 **Nativo de Windows**: usa `netsh`, sin dependencias externas.

---

## 🖼️ Vista previa

> Flujo de ejecución del script:
> - **Initialize-Environment** → crea directorio de salida y log
> - **Show-Banner** → banner ASCII e información del sistema
> - **Get-WiFiProfiles** → enumera perfiles con `netsh wlan show profiles`
> - **Get-ProfileDetails** → extrae detalles con `netsh wlan show profile key=clear`
> - **Export-AllFormats** → genera TXT / JSON / CSV / HTML
> - **Show-AllTable / Menu** → visualización en consola

---

## 🚀 Instalación y uso

1. **Descarga el repositorio en ZIP**:

   [📥 Descargar Network Profile Tool](https://github.com/dzh0ni/WiFi-Profile-Manager/archive/refs/heads/main.zip)

2. **Descomprime el archivo ZIP** en una carpeta de tu elección.

3. **Ejecuta el script** haciendo doble clic en:

   ```text
   RunNetworkProfileTool.cmd
   ```

4. **Listo.** No requiere instalación de módulos ni dependencias externas.

> 💡 Para recuperar contraseñas de perfiles de **todos los usuarios**, ejecuta PowerShell **como Administrador**.

---

## 🧭 Estructura del proyecto

```text
WiFi-Profile-Manager/
├── Imagenes/
│   └── WiFi-Profile-Manager.png   # Logo / banner del proyecto
├── NetworkProfileTool.ps1         # Script principal
├── RunNetworkProfileTool.cmd      # Lanzador para Windows
├── README.md                      # Documentación del proyecto
└── LICENSE                        # Licencia del proyecto
```

### 📂 Archivos generados en ejecución

| Archivo | Descripción |
|---------|-------------|
| `base_datos_passwords.txt` | Base de datos acumulativa de perfiles (append). |
| `base_datos_tabla.txt` | Tabla formateada con todos los resultados. |
| `auditoria.log` | Registro con marcas de tiempo de cada ejecución. |
| `auditoria_wifi_<timestamp>.json` | Exportación JSON (con `-ExportJson`). |
| `auditoria_wifi_<timestamp>.csv` | Exportación CSV (con `-ExportCsv`). |
| `auditoria_wifi_<timestamp>.html` | Reporte HTML (con `-ExportHtml`). |

---

## 🛠️ Tecnologías

| Tecnología | Uso |
|------------|-----|
| PowerShell 5.1+ | Lógica principal del script |
| `netsh` (nativo) | Extracción de perfiles Wi-Fi |
| ANSI / UTF-8 | Salida en consola con colores |
| JSON / CSV / HTML | Formatos de exportación |

---

## ⚙️ Parámetros disponibles

| Parámetro | Descripción |
|-----------|-------------|
| `-All` | Muestra la tabla completa de todos los perfiles. |
| `-Json` | Salida en formato JSON por consola. |
| `-Silent` | Modo silencioso (sin salida en pantalla). |
| `-ExportJson` | Exporta los resultados a un archivo `.json`. |
| `-ExportCsv` | Exporta los resultados a un archivo `.csv`. |
| `-ExportHtml` | Exporta los resultados a un reporte `.html`. |
| `-NoBanner` | Omite el banner ASCII. |
| `-DebugNetsh` | Guarda la salida cruda de `netsh` para depuración. |
| `-OutputDir` | Directorio de salida (por defecto: `Database_Passwords`). |
| `-FilterSSID` | Filtra perfiles por patrón de SSID (por defecto: `*`). |

### 💻 Ejemplos de uso

```powershell
# Ejecución básica (menú interactivo)
.\NetworkProfileTool.ps1

# Mostrar todos los perfiles en tabla
.\NetworkProfileTool.ps1 -All

# Exportar en todos los formatos
.\NetworkProfileTool.ps1 -All -ExportJson -ExportCsv -ExportHtml

# Filtrar por un SSID específico
.\NetworkProfileTool.ps1 -FilterSSID "MiRed-*"

# Modo silencioso (ideal para scripts)
.\NetworkProfileTool.ps1 -Silent -ExportJson -OutputDir "C:\Auditoria"
```

---

## 📋 Ejemplo de salida

**base_datos_passwords.txt**

```text
Perfil: MiRedEjemplo
SSID_real: MiRedEjemplo
Password: ********
Auth: WPA2-Personal
Estado: ok
-----------------------------------
```

**base_datos_tabla.txt**

```text
===================================================================================
#    | SSID                               | Password
===================================================================================
 1   | Red_Casa_Demo                      | ********
 2   | Oficina_WiFi                       | ********
 3   | Invitados_5G                       | ********
 4   | MiRedEjemplo                       | ********
 5   | Red_Oculta_Demo                    | No encontrada
 6   | MiRedEjemplo_5G                    | ********
===================================================================================
 Total: 6 perfil(es)
===================================================================================
```

**auditoria_wifi_<timestamp>.json**

```json
[
  {
    "Name": "MiRedEjemplo",
    "ActualSSID": "MiRedEjemplo",
    "Password": "********",
    "Security": "WPA2-Personal",
    "Status": "ok"
  }
]
```

---

## 🐛 Solución de problemas

### "No se encontraron perfiles Wi-Fi"
- Verifica que el servicio **WLAN AutoConfig** esté activo:

```powershell
Get-Service WlanSvc | Start-Service
```

- Ejecuta con `-DebugNetsh` para revisar la salida cruda:

```powershell
.\NetworkProfileTool.ps1 -DebugNetsh
```

### Las contraseñas muestran "No encontrada"
- Ejecuta PowerShell **como Administrador**.
- Algunos perfiles de otros usuarios requieren privilegios elevados.

### Error de ejecución de scripts

```powershell
Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass
```

### Columnas desalineadas con emojis
- Los SSID con caracteres Unicode pueden desalinear la tabla.
- Usa **Windows Terminal** con una fuente monoespaciada compatible.

### Acentos o caracteres corruptos
- El script usa encoding portable (`utf8BOM` en PS7, `utf8` en PS5.1).
- Guarda el `.ps1` como **UTF-8 con BOM**.

---

## 🔒 Seguridad y privacidad

- ⚠️ Los reportes generados (TXT, JSON, CSV, HTML) contienen las **contraseñas en texto plano**.
  Guárdalos en un lugar seguro y **no los compartas** ni los subas a la nube.
- 🗑️ Elimina los archivos generados cuando ya no los necesites.
- 🖥️ Ejecuta la herramienta **solo en equipos y redes propias o con autorización expresa**.
- 👤 Usa una cuenta con permisos adecuados; los perfiles de otros usuarios requieren
  PowerShell **como Administrador**.

---

## ⚠️ Advertencia de uso

Este proyecto está pensado con **fines educativos y de administración en redes propias**.
**No lo utilices en sistemas o redes sin autorización**, ya que hacerlo podría constituir una actividad ilegal.

---

## 🤝 Contribuciones

Las contribuciones son bienvenidas. Si tienes ideas para mejorar este repositorio o encuentras algún problema, siéntete libre de abrir un pull request o issue.
Al enviar una contribución aceptas que se publique bajo la licencia de este repositorio.

---

## 📄 Licencia

Este repositorio (el código, la estructura y los textos) se publica bajo la licencia incluida en el archivo `LICENSE`.

---

## 📧 Contacto

- 👥 **dZh0ni:** [Telegram](https://t.me/dZh0ni_Dev) — Mantenedor del repositorio

<p align="right">
  <img src="https://img.shields.io/badge/Developer%20by-dZh0ni-blue?style=flat-square" alt="dZh0ni">
</p>